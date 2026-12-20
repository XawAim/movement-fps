--!strict
-- Форма состояния мотора. Отдельно от Motor, чтобы её можно было
-- проверять в Lune без Roblox API.

export type State = {
	velocity: Vector3,
	jumpBuffer: number,
	jumpCooldown: number,
	coyote: number,
	airTime: number,
	lastLocalMove: Vector3,
	turnSlow: number,
	sliding: boolean,
	slideTime: number,
	slideDuration: number,
	slideCooldown: number,
	-- Слайд запущен с уставших ног: без буста, с мягким порогом выхода.
	slideRecovery: boolean,
	slidingDirection: Vector3,
	diving: boolean,
	diveTime: number,
	diveCooldown: number,
	prone: boolean,
	proneTime: number,
	proneLock: number,
	diveRecovery: number,
	crouching: boolean,
	tacSprintTime: number,
	tacSprintCooldown: number,
	-- Серия прыжков: чем длиннее, тем ниже и короче следующий прыжок.
	-- Сбрасывается слайдом.
	jumpChain: number,
	airSpeedCap: number,
}

local State = {}
local zero = if Vector3 ~= nil then Vector3.zero else { X = 0, Y = 0, Z = 0 }

function State.new(): State
	return {
		velocity = zero,
		jumpBuffer = 0,
		jumpCooldown = 0,
		coyote = 0,
		airTime = 0,
		lastLocalMove = zero,
		turnSlow = 0,
		sliding = false,
		slideTime = 0,
		slideDuration = 0,
		slideCooldown = 0,
		slideRecovery = false,
		slidingDirection = zero,
		diving = false,
		diveTime = 0,
		diveCooldown = 0,
		prone = false,
		proneTime = 0,
		proneLock = 0,
		diveRecovery = 0,
		crouching = false,
		tacSprintTime = 0,
		tacSprintCooldown = 0,
		jumpChain = 0,
		airSpeedCap = 0,
	}
end

return State
