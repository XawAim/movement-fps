--!strict
-- Чистая математика движения. Никакого Roblox API, кроме типа Vector3.
-- Модель ближе к COD, чем к Quake: земля резкая, моментум живёт в слайде,
-- дайве и воздухе. BO6-lite: направление любое, такспринт только вперёд.

local Tuning = require(script.Parent.Tuning)

local StateModule = require(script.Parent.State)

export type State = StateModule.State

export type Input = {
	direction: Vector3, -- мировое направление, уже относительно камеры
	localMove: Vector3, -- сырые оси WASD, не зависят от камеры
	sprint: boolean, -- удержание
	sprintForward: boolean, -- движение вперёд (для такспринта)
	tacSprint: boolean, -- запрос двойным Shift
	autoTacSprint: boolean, -- включать такспринт автоматически при разгоне
	crouch: boolean, -- удержание
	prone: boolean, -- переключение лёжа
	slide: boolean, -- нажатие
	dive: boolean, -- нажатие
	jump: boolean, -- нажатие
	ads: boolean, -- прицеливание
	speedScale: number?, -- временный множитель скорости
}

export type Ground = {
	grounded: boolean,
	normal: Vector3?,
	blocked: boolean?,
}

export type Result = {
	state: State,
	jump: boolean,
	verticalImpulse: number,
}

local Motor = {}

function Motor.newState(): State
	return StateModule.new()
end

local function flatten(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Двигает вектор к цели не быстрее, чем maxDelta.
local function moveTowards(current: Vector3, target: Vector3, maxDelta: number): Vector3
	local delta = target - current
	local distance = delta.Magnitude

	if distance <= maxDelta or distance < 1e-6 then
		return target
	end

	return current + delta.Unit * maxDelta
end

local function horizontalDirection(flat: Vector3, direction: Vector3): Vector3
	if flat.Magnitude > 0.1 then
		return flat.Unit
	end
	if direction.Magnitude > 0.01 then
		return direction.Unit
	end
	return Vector3.zero
end

-- Направление вниз по склону. Нормаль наклонена в сторону уклона.
local function downhillDirection(normal: Vector3): Vector3
	local horizontal = Vector3.new(normal.X, 0, normal.Z)
	if horizontal.Magnitude < 0.01 then
		return Vector3.zero
	end
	return horizontal.Unit
end

function Motor.step(state: State, input: Input, ground: Ground, dt: number): Result
	local clampedDt = math.clamp(dt, 0, Tuning.MaxStepDt)

	local flat = flatten(state.velocity)
	local direction = flatten(input.direction)
	local normal = ground.normal or Vector3.yAxis

	if direction.Magnitude > 1 then
		direction = direction.Unit
	end

	local grounded = ground.grounded
	local blocked = ground.blocked == true

	-- Таймеры.
	local coyote = if grounded then Tuning.CoyoteTime else math.max(state.coyote - clampedDt, 0)
	local jumpBuffer = math.max(state.jumpBuffer - clampedDt, 0)
	local jumpCooldown = math.max(state.jumpCooldown - clampedDt, 0)
	local slideCooldown = math.max(state.slideCooldown - clampedDt, 0)
	local proneTime = math.max(state.proneTime - clampedDt, 0)
	local proneLock = math.max(state.proneLock - clampedDt, 0)
	local diveRecovery = math.max((state.diveRecovery or 0) - clampedDt, 0)
	local diveTime = state.diveTime
	-- Больше 1 — временный буст (стимулятор), меньше 1 — штраф (жёсткое приземление).
	local speedScale = math.clamp(input.speedScale or 1, 0.1, 2)
	local diveCooldown = math.max(state.diveCooldown - clampedDt, 0)
	local tacSprintCooldown = state.tacSprintCooldown
	local tacSprintTime = state.tacSprintTime
	local jumpChain = state.jumpChain
	local wasAirborne = state.airTime > 0.05
	local airTime = if grounded then 0 else state.airTime + clampedDt
	local airSpeedCap = if grounded then 0 else state.airSpeedCap
	local speed = flat.Magnitude

	-- Приземлился после прыжка и не держит направление — не едем по инерции.
	if
		grounded
		and wasAirborne
		and direction.Magnitude < 0.01
		and not state.sliding
		and not state.diving
		and not state.prone
	then
		flat = Vector3.zero
		speed = 0
	end

	-- Вес включается только когда меняются клавиши WASD.
	-- Поворот камеры не меняет локальный ввод и не даёт веса.
	local localMove = flatten(input.localMove)
	if localMove.Magnitude > 1 then
		localMove = localMove.Unit
	end
	local lastLocalMove = state.lastLocalMove
	local turnSlow = math.max(state.turnSlow - Tuning.TurnSlowDecay * clampedDt, 0)
	if grounded and localMove.Magnitude > 0.1 and lastLocalMove.Magnitude > 0.1 and speed > Tuning.WalkSpeed * 0.5 then
		local dot = math.clamp(localMove.Unit:Dot(lastLocalMove.Unit), -1, 1)
		local keyTurn = math.clamp((1 - dot) * 0.5, 0, 1)
		if keyTurn > 0.02 then
			turnSlow = math.max(turnSlow, keyTurn)
		end
	end

	if grounded then
		airSpeedCap = 0
	end

	if input.jump then
		jumpBuffer = Tuning.JumpBufferTime
	end

	-- Тактический спринт: вручную или автоматически на разгоне.
	local tacRequested = input.tacSprint or input.autoTacSprint

	if
		tacRequested
		and input.sprint
		and input.sprintForward
		and grounded
		and tacSprintCooldown <= 0
		and tacSprintTime <= 0
		and not input.crouch
		and not state.sliding
		and not state.diving
		and not state.prone
	then
		tacSprintTime = Tuning.TacSprintDuration
	end

	if tacSprintTime > 0 then
		tacSprintTime = math.max(tacSprintTime - clampedDt, 0)
		if
			tacSprintTime <= 0
			or not input.sprint
			or not input.sprintForward
			or (speed < Tuning.TacSprintCancelSpeed and tacSprintTime <= Tuning.TacSprintDuration - 0.3)
			or input.crouch
			or state.sliding
			or state.diving
			or state.prone
		then
			tacSprintTime = 0
			tacSprintCooldown = Tuning.TacSprintRecharge
		end
	end

	-- Перезарядка такспринта идёт только пока игрок реально бежит.
	if
		tacSprintTime <= 0
		and tacSprintCooldown > 0
		and input.sprint
		and grounded
		and not state.sliding
		and not state.diving
		and not state.prone
	then
		tacSprintCooldown = math.max(tacSprintCooldown - clampedDt, 0)
	end

	local sliding = state.sliding
	local slideTime = state.slideTime
	local slideDuration = state.slideDuration
	local slidingDirection = state.slidingDirection
	local slideRecovery = state.slideRecovery
	-- Нажатие, которым слайд начался, не должно сразу его отменять.
	local slideStarted = false
	local diving = state.diving
	local prone = state.prone
	local crouching = false
	local jump = false
	local verticalImpulse = 0

	-- Лежание: переключатель. Спринт из лежания поднимает игрока.
	if input.prone and grounded and not sliding and not diving and proneLock <= 0 then
		prone = not prone
		proneTime = Tuning.ProneTime
		if prone and tacSprintTime > 0 then
			tacSprintTime = 0
			tacSprintCooldown = Tuning.TacSprintRecharge
		end
	end
	if prone and input.sprint and direction.Magnitude > 0.01 and proneLock <= 0 then
		prone = false
		proneTime = Tuning.ProneTime
	end

	-- Дайв: рывок в направлении движения с подскоком.
	if
		input.dive
		and grounded
		and not diving
		and not sliding
		and not prone
		and diveCooldown <= 0
		and speed >= Tuning.DiveMinSpeed
	then
		-- Дайв идёт туда, куда нажат ввод, а не туда, куда несло скорость.
		local diveDirection = if direction.Magnitude > 0.01
			then direction.Unit
			else horizontalDirection(flat, direction)
		diving = true
		diveTime = 0
		flat = diveDirection * math.max(speed, Tuning.DiveSpeed)
		verticalImpulse = Tuning.DiveUpVelocity
		if tacSprintTime > 0 then
			tacSprintCooldown = Tuning.TacSprintRecharge
		end
		tacSprintTime = 0
	end

	-- Слайд: из такспринта длиннее и быстрее, из спринта — почти вдвое короче.
	-- С уставших ног слайд разрешён ниже обычного порога: он нужен, чтобы
	-- сбросить фатигу, не разгоняясь обратно до спринта.
	local recoverySlide = jumpChain > 0 and speed < Tuning.SlideMinSpeed
	local slideMinSpeed = if recoverySlide then Tuning.SlideFatigueMinSpeed else Tuning.SlideMinSpeed
	if
		input.slide
		and grounded
		and not sliding
		and not diving
		and not prone
		and slideCooldown <= 0
		and speed >= slideMinSpeed
	then
		local fromTacSprint = tacSprintTime > 0 and not recoverySlide
		local startSpeed = if recoverySlide
			then speed
			elseif fromTacSprint then Tuning.SlideSpeed
			else Tuning.SprintSlideSpeed
		sliding = true
		slideStarted = true
		slideRecovery = recoverySlide
		slideTime = 0
		slideDuration = if fromTacSprint then Tuning.TacSlideDuration else Tuning.SlideDuration
		slidingDirection = horizontalDirection(flat, direction)
		flat = slidingDirection * math.max(speed, startSpeed)
		-- Слайд — единственный способ сбросить джамп-фатигу.
		-- Заодно снимаем КД, чтобы slide-jump всегда был доступен.
		jumpChain = 0
		jumpCooldown = 0
		if fromTacSprint then
			tacSprintCooldown = Tuning.TacSprintRecharge
		end
		tacSprintTime = 0
	end

	-- Жизнь слайда: управление, склон, трение, отмена.
	if sliding then
		slideTime += clampedDt
		local slideEndSpeed = if slideRecovery then Tuning.SlideFatigueEndSpeed else Tuning.SlideEndSpeed

		-- Повторное C отменяет слайд, даже если нажали сразу после старта.
		if input.slide and not slideStarted then
			sliding = false
			slideRecovery = false
			slideCooldown = Tuning.SlideCooldown
		else
			-- Кадр старта — пик рывка, трение начинается со следующего.
			if slideTime > clampedDt + 1e-6 then
				if direction.Magnitude > 0.01 then
					flat += direction * (Tuning.SlideSteerAccel * clampedDt)
				end

				-- Вниз по склону слайд разгоняется, вверх — тормозит.
				local downhill = downhillDirection(normal)
				if downhill.Magnitude > 0.01 then
					flat += downhill * (Tuning.SlideSlopeAccel * clampedDt)
				end

				local magnitude = flat.Magnitude
				if magnitude > 0 then
					flat = flat.Unit * math.max(magnitude - Tuning.SlideFriction * clampedDt, 0)
				end
			end

			local exited = slideTime >= slideDuration or not grounded or flat.Magnitude < slideEndSpeed or blocked

			if exited then
				sliding = false
				slideRecovery = false
				slideCooldown = Tuning.SlideCooldown

				-- Выход из слайда возвращает скорость спринта, а не тормозит.
				if not blocked and grounded and direction.Magnitude > 0.01 then
					if flat.Magnitude < Tuning.SprintSpeed then
						flat = direction.Unit * Tuning.SprintSpeed
					end
				end
			end
		end
	end

	-- Жизнь дайва: управление отключено, приземление переводит в лежание.
	diveTime += clampedDt
	if diving and grounded and diveTime > Tuning.DiveMinAirTime then
		diving = false
		prone = true
		proneTime = Tuning.ProneTime
		proneLock = Tuning.DiveProneLock
		diveRecovery = Tuning.DiveGetUpTime
		diveCooldown = Tuning.DiveCooldown
		flat = flat * 0.35
		slideCooldown = math.max(slideCooldown, Tuning.SlideCooldown)
	end

	-- Прыжок. Дайв не даёт прыгать; слайд и лежание — дают.
	local canJump = jumpBuffer > 0 and (grounded or coyote > 0) and not diving and proneLock <= 0 and jumpCooldown <= 0

	if canJump then
		local wasSliding = sliding
		local wasProne = prone

		jump = true
		jumpBuffer = 0
		coyote = 0
		jumpChain += 1
		jumpCooldown = math.min(Tuning.MaxJumpCooldown, Tuning.JumpCooldown + (jumpChain - 1) * Tuning.JumpCooldownStep)
		local chainDepth = math.max(0, jumpChain - 1)
		local velocityScale = math.max(Tuning.MinJumpVelocityScale, Tuning.JumpFalloff ^ chainDepth)
		verticalImpulse = Tuning.JumpVelocity * velocityScale

		-- Фатига режет и длину: гасим горизонтальную скорость на отрыве.
		-- Ниже порога обычного слайда не держим — уставший слайд разрешён
		-- отдельно и стартует без буста.
		local horizontalScale = math.max(Tuning.MinJumpHorizontalScale, Tuning.JumpHorizontalFalloff ^ chainDepth)
		if flat.Magnitude > 1e-3 then
			flat = flat.Unit * (flat.Magnitude * horizontalScale)
		end

		if wasSliding then
			-- Slide-jump сохраняет моментум слайда. Это основной трюк.
			sliding = false
			slideRecovery = false
			slideTime = 0
			slideCooldown = Tuning.SlideCooldown
			if flat.Magnitude > Tuning.SlideSpeed and flat.Magnitude > 1e-3 then
				flat = flat.Unit * Tuning.SlideSpeed
			end
			airSpeedCap = flat.Magnitude
		else
			-- Держим именно скорость отрыва, а не минимум WalkSpeed:
			-- иначе фатига режет длину только до первого кадра воздуха.
			airSpeedCap = if flat.Magnitude > 1e-3 then flat.Magnitude else Tuning.WalkSpeed
		end

		if wasProne then
			prone = false
			proneTime = Tuning.ProneTime
		end
	end

	-- Управление скоростью по состоянию.
	crouching = grounded and input.crouch and not sliding and not diving and not prone and not jump

	if not diving and not jump then
		if prone then
			local proneSpeed = Tuning.ProneSpeed
				* (if diveRecovery > 0 then Tuning.DiveGetUpSpeedMultiplier else 1)
				* speedScale
			local target = if direction.Magnitude > 0.01 then direction.Unit * proneSpeed else Vector3.zero
			flat = moveTowards(flat, target, Tuning.ProneFriction * clampedDt)
		elseif not sliding then
			if grounded then
				local targetSpeed: number
				if input.ads then
					targetSpeed = if crouching then Tuning.AdsCrouchSpeed else Tuning.AdsWalkSpeed
				elseif crouching then
					targetSpeed = Tuning.CrouchSpeed
				elseif input.sprint then
					targetSpeed = if tacSprintTime > 0 then Tuning.TacSprintSpeed else Tuning.SprintSpeed
				else
					targetSpeed = Tuning.WalkSpeed
				end

				if diveRecovery > 0 then
					targetSpeed *= Tuning.DiveGetUpSpeedMultiplier
				end
				targetSpeed *= speedScale

				-- Направление всегда подхватывается сразу: никакого
				-- запаздывающего доворота и мунволка. Вес — только скорость.
				if direction.Magnitude < 0.01 then
					flat = moveTowards(flat, Vector3.zero, Tuning.GroundFriction * clampedDt)
				else
					local turning = turnSlow > 0.03
					if turning then
						targetSpeed *= 1 - Tuning.TurnSpeedLoss * turnSlow
					end

					local speedNow = flat.Magnitude
					local newSpeed
					if speedNow > targetSpeed then
						newSpeed = math.max(targetSpeed, speedNow - Tuning.OverSpeedFriction * clampedDt)
					else
						local accel = if turning
							then Tuning.GroundAccel * (1 - Tuning.TurnAccelLoss * turnSlow)
							else Tuning.GroundAccel
						newSpeed = math.min(targetSpeed, speedNow + accel * clampedDt)
					end

					flat = direction.Unit * newSpeed
				end
			elseif direction.Magnitude > 0.01 then
				-- В воздухе без ввода не тормозим: моментум сохраняется.
				local cruise: number
				if input.sprint then
					cruise = if tacSprintTime > 0 then Tuning.TacSprintSpeed else Tuning.SprintSpeed
				else
					cruise = Tuning.WalkSpeed
				end

				local cap = if airSpeedCap > 0 then airSpeedCap else math.max(flat.Magnitude, Tuning.WalkSpeed)
				local targetSpeed = math.min(cap, math.max(cruise, flat.Magnitude))
				flat = moveTowards(flat, direction * targetSpeed, Tuning.AirAccel * clampedDt)
			end
		end
	end

	return {
		state = {
			velocity = Vector3.new(flat.X, state.velocity.Y, flat.Z),
			jumpBuffer = jumpBuffer,
			jumpCooldown = jumpCooldown,
			coyote = coyote,
			airTime = airTime,
			lastLocalMove = localMove,
			turnSlow = turnSlow,
			sliding = sliding,
			slideTime = slideTime,
			slideDuration = slideDuration,
			slideCooldown = slideCooldown,
			slideRecovery = slideRecovery,
			slidingDirection = slidingDirection,
			diving = diving,
			diveTime = diveTime,
			diveCooldown = diveCooldown,
			prone = prone,
			proneTime = proneTime,
			proneLock = proneLock,
			diveRecovery = diveRecovery,
			crouching = crouching,
			tacSprintTime = tacSprintTime,
			tacSprintCooldown = tacSprintCooldown,
			jumpChain = jumpChain,
			airSpeedCap = airSpeedCap,
		},
		jump = jump,
		verticalImpulse = verticalImpulse,
	}
end

return Motor
