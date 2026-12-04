--!strict
-- Чистая математика движения. Никакого Roblox API, кроме типа Vector3.
-- Именно поэтому мотор можно менять на своё тело без переписывания.

local Tuning = require(script.Parent.Tuning)

export type State = {
	velocity: Vector3,
	jumpBuffer: number,
}

export type Input = {
	direction: Vector3, -- мировое направление, уже относительно камеры
	sprint: boolean,
	jump: boolean, -- нажатие в этом кадре (не «зажато»)
}

export type Ground = {
	grounded: boolean,
}

export type Result = {
	velocity: Vector3,
	jump: boolean,
	jumpBuffer: number,
}

local Motor = {}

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
	local clampedDt = math.min(dt, Tuning.MaxStepDt)

	local flatVelocity = flatten(state.velocity)
	local direction = flatten(input.direction)

	if direction.Magnitude > 1 then
		direction = direction.Unit
	end

	local maxSpeed = if input.sprint then Tuning.SprintSpeed else Tuning.WalkSpeed
	local targetVelocity = direction * maxSpeed

	local acceleration: number
	if ground.grounded then
		if direction.Magnitude > 0.01 then
			acceleration = Tuning.GroundAccel
		else
			acceleration = Tuning.GroundFriction
		end
	else
		acceleration = Tuning.AirAccel
	end

	local newFlat = moveTowards(flatVelocity, targetVelocity, acceleration * clampedDt)

	-- Потолок скорости: не даём разогнаться выше текущего лимита.
	if newFlat.Magnitude > maxSpeed then
		newFlat = newFlat.Unit * maxSpeed
	end

	-- Буфер прыжка: если нажали чуть раньше приземления, прыжок не теряется.
	local jumpBuffer = math.max(state.jumpBuffer - clampedDt, 0)
	if input.jump then
		jumpBuffer = Tuning.JumpBufferTime
	end

	local jump = false
	if jumpBuffer > 0 and ground.grounded then
		jump = true
		jumpBuffer = 0
	end

	return {
		velocity = Vector3.new(newFlat.X, state.velocity.Y, newFlat.Z),
		jump = jump,
		jumpBuffer = jumpBuffer,
	}
end

return Motor
