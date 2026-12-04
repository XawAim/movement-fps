--!strict
-- Чистая математика движения. Никакого Roblox API, кроме типа Vector3.
-- Именно поэтому мотор можно менять на своё тело без переписывания.

local Tuning = require(script.Parent.Tuning)

export type State = {
	velocity: Vector3,
	jumpBuffer: number,
	coyote: number,
	sliding: boolean,
	slideTime: number,
	slideCooldown: number,
	slideDirection: Vector3,
}

export type Input = {
	direction: Vector3, -- мировое направление, уже относительно камеры
	sprint: boolean,
	jump: boolean, -- нажатие в этом кадре (не «зажато»)
	slide: boolean, -- нажатие в этом кадре
}

export type Ground = {
	grounded: boolean,
}

export type Result = {
	state: State,
	jump: boolean,
}

local Motor = {}

function Motor.newState(): State
	return {
		velocity = Vector3.zero,
		jumpBuffer = 0,
		coyote = 0,
		sliding = false,
		slideTime = 0,
		slideCooldown = 0,
		slideDirection = Vector3.zero,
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
	local slideCooldown = math.max(state.slideCooldown - clampedDt, 0)
	local jumpBuffer = math.max(state.jumpBuffer - clampedDt, 0)

	if input.jump then
		jumpBuffer = Tuning.JumpBufferTime
	end

	local sliding = state.sliding
	local slideTime = state.slideTime
	local slideDirection = state.slideDirection

	-- Начало слайда: нужна земля, скорость и отсутствие кулдауна.
	local speed = flat.Magnitude
	if input.slide and not sliding and grounded and slideCooldown <= 0 and speed >= Tuning.SlideMinSpeed then
		sliding = true
		slideTime = 0

		if speed > 0.1 then
			slideDirection = flat.Unit
		elseif direction.Magnitude > 0.01 then
			slideDirection = direction.Unit
		else
			slideDirection = Vector3.zero
		end

		flat = slideDirection * math.max(speed, Tuning.SlideSpeed)
	end

	-- Жизнь слайда: лёгкое управление, слабое трение, конец по времени или скорости.
	if sliding then
		slideTime += clampedDt

		if direction.Magnitude > 0.01 then
			flat += direction * (Tuning.SlideSteerAccel * clampedDt)
		end

		local magnitude = flat.Magnitude
		if magnitude > 0 then
			flat = flat.Unit * math.max(magnitude - Tuning.SlideFriction * clampedDt, 0)
		end

		if slideTime >= Tuning.SlideDuration or not grounded or flat.Magnitude < Tuning.SlideEndSpeed then
			sliding = false
			slideCooldown = Tuning.SlideCooldown
		end
	end

	-- Прыжок: буфер + coyote time. Прыжок со слайда сохраняет горизонтальную скорость.
	local jump = false
	if jumpBuffer > 0 and (grounded or coyote > 0) then
		jump = true
		jumpBuffer = 0
		coyote = 0

		if sliding then
			sliding = false
			slideCooldown = Tuning.SlideCooldown
		end
	end

	-- Горизонтальная скорость по состоянию.
	if not sliding then
		if grounded then
			local maxSpeed = if input.sprint then Tuning.SprintSpeed else Tuning.WalkSpeed

			if flat.Magnitude > maxSpeed + 0.01 then
				-- Выше лимита не режем мгновенно: даём инерции погаснуть.
				flat = moveTowards(flat, flat.Unit * maxSpeed, Tuning.OverSpeedFriction * clampedDt)
			else
				local target = direction * maxSpeed
				local acceleration = if direction.Magnitude > 0.01 then Tuning.GroundAccel else Tuning.GroundFriction
				flat = moveTowards(flat, target, acceleration * clampedDt)
			end
		else
			-- В воздухе без ввода не тормозим: моментум сохраняется.
			if direction.Magnitude > 0.01 then
				local cruise = if input.sprint then Tuning.SprintSpeed else Tuning.WalkSpeed
				local targetSpeed = math.max(cruise, flat.Magnitude)
				flat = moveTowards(flat, direction * targetSpeed, Tuning.AirAccel * clampedDt)
			end
		end
	end

	return {
		state = {
			velocity = Vector3.new(flat.X, state.velocity.Y, flat.Z),
			jumpBuffer = jumpBuffer,
			coyote = coyote,
			sliding = sliding,
			slideTime = slideTime,
			slideCooldown = slideCooldown,
			slideDirection = slideDirection,
		},
		jump = jump,
	}
end

return Motor
