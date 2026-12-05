--!strict
-- Чистая математика движения. Никакого Roblox API, кроме типа Vector3.
-- Модель ближе к COD, чем к Quake: земля резкая, моментум живёт в слайде,
-- дайве и воздухе.

local Tuning = require(script.Parent.Tuning)

export type State = {
	velocity: Vector3,
	jumpBuffer: number,
	jumpCooldown: number,
	coyote: number,
	sliding: boolean,
	slideTime: number,
	slideCooldown: number,
	slidingDirection: Vector3,
	diving: boolean,
	diveTime: number,
	proneTime: number,
	crouching: boolean,
	tacSprintTime: number,
	tacSprintCooldown: number,
	jumpChain: number,
	jumpChainReset: number,
	airSpeedCap: number,
}

export type Input = {
	direction: Vector3, -- мировое направление, уже относительно камеры
	sprint: boolean, -- удержание
	tacSprint: boolean, -- запрос двойным Shift
	crouch: boolean, -- удержание
	slide: boolean, -- нажатие
	dive: boolean, -- нажатие
	jump: boolean, -- нажатие
}

export type Ground = {
	grounded: boolean,
}

export type Result = {
	state: State,
	jump: boolean,
	verticalImpulse: number,
}

local Motor = {}

function Motor.newState(): State
	return {
		velocity = Vector3.zero,
		jumpBuffer = 0,
		jumpCooldown = 0,
		coyote = 0,
		sliding = false,
		slideTime = 0,
		slideCooldown = 0,
		slidingDirection = Vector3.zero,
		diving = false,
		diveTime = 0,
		proneTime = 0,
		crouching = false,
		tacSprintTime = 0,
		tacSprintCooldown = 0,
		jumpChain = 0,
		jumpChainReset = 0,
		airSpeedCap = 0,
	}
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

function Motor.step(state: State, input: Input, ground: Ground, dt: number): Result
	local clampedDt = math.clamp(dt, 0, Tuning.MaxStepDt)

	local flat = flatten(state.velocity)
	local direction = flatten(input.direction)

	if direction.Magnitude > 1 then
		direction = direction.Unit
	end

	local grounded = ground.grounded

	-- Таймеры.
	local coyote = if grounded then Tuning.CoyoteTime else math.max(state.coyote - clampedDt, 0)
	local jumpBuffer = math.max(state.jumpBuffer - clampedDt, 0)
	local jumpCooldown = math.max(state.jumpCooldown - clampedDt, 0)
	local slideCooldown = math.max(state.slideCooldown - clampedDt, 0)
	local proneTime = math.max(state.proneTime - clampedDt, 0)
	local diveTime = state.diveTime
	local tacSprintCooldown = math.max(state.tacSprintCooldown - clampedDt, 0)
	local tacSprintTime = state.tacSprintTime
	local jumpChain = state.jumpChain
	local jumpChainReset = state.jumpChainReset
	local airSpeedCap = state.airSpeedCap
	local speed = flat.Magnitude

	if grounded then
		jumpChainReset += clampedDt
		airSpeedCap = 0
		if jumpChainReset >= Tuning.JumpChainResetTime then
			jumpChain = 0
		end
	end

	if input.jump then
		jumpBuffer = Tuning.JumpBufferTime
	end

	-- Тактический спринт: второе нажатие Shift во время спринта.
	-- Держится до остановки/просадки скорости/слайда/приседа, без таймера.
	if input.tacSprint and input.sprint and grounded and tacSprintCooldown <= 0 and tacSprintTime <= 0 then
		tacSprintTime = 1
	end

	if tacSprintTime > 0 then
		if
			not input.sprint
			or speed < Tuning.TacSprintCancelSpeed
			or input.crouch
			or state.sliding
			or state.diving
			or state.proneTime > 0
		then
			tacSprintTime = 0
			tacSprintCooldown = Tuning.TacSprintCooldown
		end
	end

	local sliding = state.sliding
	local slideTime = state.slideTime
	local slidingDirection = state.slidingDirection
	local diving = state.diving
	local crouching = false
	local jump = false
	local verticalImpulse = 0

	-- Дайв: рывок в направлении движения с небольшим подскоком.
	if input.dive and grounded and not diving and not sliding and proneTime <= 0 and speed >= Tuning.DiveMinSpeed then
		local diveDirection = horizontalDirection(flat, direction)
		diving = true
		diveTime = 0
		flat = diveDirection * math.max(speed, Tuning.DiveSpeed)
		verticalImpulse = Tuning.DiveUpVelocity
	end

	-- Слайд: только с земли, с разгона.
	if
		input.slide
		and grounded
		and not sliding
		and not diving
		and proneTime <= 0
		and slideCooldown <= 0
		and speed >= Tuning.SlideMinSpeed
	then
		sliding = true
		slideTime = 0
		slidingDirection = horizontalDirection(flat, direction)
		flat = slidingDirection * math.max(speed, Tuning.SlideSpeed)
	end

	-- Жизнь слайда: слабое управление, быстрое трение, отмена повторным нажатием.
	if sliding then
		slideTime += clampedDt

		if input.slide and slideTime > 0.05 then
			sliding = false
			slideCooldown = Tuning.SlideCooldown
		else
			-- Кадр старта — пик рывка, трение начинается со следующего.
			if slideTime > clampedDt + 1e-6 then
				if direction.Magnitude > 0.01 then
					flat += direction * (Tuning.SlideSteerAccel * clampedDt)
				end

				local magnitude = flat.Magnitude
				if magnitude > 0 then
					flat = flat.Unit * math.max(magnitude - Tuning.SlideFriction * clampedDt, 0)
				end
			end

			if slideTime >= Tuning.SlideDuration or not grounded or flat.Magnitude < Tuning.SlideEndSpeed then
				sliding = false
				slideCooldown = Tuning.SlideCooldown
			end
		end
	end

	-- Жизнь дайва: управление отключено, приземление переводит в лежание.
	diveTime += clampedDt
	if diving and grounded and diveTime > Tuning.DiveMinAirTime then
		diving = false
		proneTime = Tuning.ProneTime
		slideCooldown = math.max(slideCooldown, Tuning.SlideCooldown)
	end

	-- Прыжок. Дайв и лежание прыгать не дают, слайд — даёт.
	local canJump = jumpBuffer > 0 and (grounded or coyote > 0) and not diving and proneTime <= 0 and jumpCooldown <= 0

	if canJump then
		jump = true
		jumpBuffer = 0
		jumpCooldown = Tuning.JumpCooldown
		coyote = 0
		jumpChain += 1
		jumpChainReset = 0

		local velocityScale = math.max(Tuning.MinJumpVelocityScale, Tuning.JumpFalloff ^ math.max(0, jumpChain - 1))
		local horizontalScale =
			math.max(Tuning.MinJumpHorizontalScale, Tuning.JumpHorizontalFalloff ^ math.max(0, jumpChain - 1))
		verticalImpulse = Tuning.JumpVelocity * velocityScale

		local wasSlideJump = sliding
		if sliding then
			sliding = false
			slideTime = 0
			slideCooldown = Tuning.SlideCooldown
		end

		-- Слайд-прыжок не тащит инерцию слайда: режем скорость до спринта.
		-- Серийные прыжки — короче, вплоть до почти прыжка на месте.
		if wasSlideJump or jumpChain > 1 then
			local maxHorizontal = Tuning.SprintSpeed * horizontalScale
			if flat.Magnitude > maxHorizontal and flat.Magnitude > 1e-3 then
				flat = flat.Unit * maxHorizontal
			end
			airSpeedCap = maxHorizontal
		else
			airSpeedCap = 0
		end
	end

	-- Управление скоростью по состоянию.
	crouching = grounded and input.crouch and not sliding and not diving

	if proneTime > 0 then
		flat = moveTowards(flat, Vector3.zero, Tuning.ProneFriction * clampedDt)
	elseif not diving and not sliding then
		-- Дайв не рулит, у слайда своё управление через SlideSteerAccel.
		if grounded then
			local targetSpeed: number

			if input.crouch then
				targetSpeed = Tuning.CrouchSpeed
			elseif input.sprint then
				targetSpeed = if tacSprintTime > 0 then Tuning.TacSprintSpeed else Tuning.SprintSpeed
			else
				targetSpeed = Tuning.WalkSpeed
			end

			if flat.Magnitude > targetSpeed + 0.01 then
				flat = moveTowards(flat, flat.Unit * targetSpeed, Tuning.OverSpeedFriction * clampedDt)
			else
				local target = direction * targetSpeed
				local acceleration = if direction.Magnitude > 0.01 then Tuning.GroundAccel else Tuning.GroundFriction
				flat = moveTowards(flat, target, acceleration * clampedDt)
			end
		else
			-- В воздухе без ввода не тормозим: моментум сохраняется.
			if direction.Magnitude > 0.01 then
				local cruise: number
				if input.sprint then
					cruise = if tacSprintTime > 0 then Tuning.TacSprintSpeed else Tuning.SprintSpeed
				else
					cruise = Tuning.WalkSpeed
				end

				local cap = if airSpeedCap > 0 then airSpeedCap else math.huge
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
			sliding = sliding,
			slideTime = slideTime,
			slideCooldown = slideCooldown,
			slidingDirection = slidingDirection,
			diving = diving,
			diveTime = diveTime,
			proneTime = proneTime,
			crouching = crouching,
			tacSprintTime = tacSprintTime,
			tacSprintCooldown = tacSprintCooldown,
			jumpChain = jumpChain,
			jumpChainReset = jumpChainReset,
			airSpeedCap = airSpeedCap,
		},
		jump = jump,
		verticalImpulse = verticalImpulse,
	}
end

return Motor
