--!strict
-- v1 контракты между движением, боем, картами и UI.
-- Это форма данных, не логика. Поля не меняются молча: см. docs/contracts/*.md.

export type Vec3 = { x: number, y: number, z: number }

export type MovementSnapshot = {
	version: string,
	sequence: number,
	tick: number,
	position: Vec3,
	velocity: Vec3,
	yaw: number,
	state: string,
	grounded: boolean,
	sliding: boolean,
	diving: boolean,
	prone: boolean,
	crouching: boolean,
}

export type MovementCorrection = {
	version: string,
	sequence: number,
	position: Vec3,
	hard: boolean,
	reason: string?,
}

export type FireRequest = {
	version: string,
	sequence: number,
	clientTime: number,
	weaponId: string,
	origin: Vec3,
	direction: Vec3,
	ads: boolean,
	crouching: boolean,
	prone: boolean,
}

export type AmmoState = {
	version: string,
	weaponId: string,
	magazine: number,
	reserve: number,
	reloading: boolean,
}

export type ReloadRequest = {
	version: string,
	weaponId: string,
}

export type ShotResult = {
	version: string,
	sequence: number,
	hit: boolean,
	damage: number,
	hitPart: string?,
	point: Vec3?,
	distance: number?,
	headshot: boolean,
}

export type DamageEvent = {
	version: string,
	eventId: string,
	serverTime: number,
	attackerUserId: number,
	victimUserId: number,
	weaponId: string,
	amount: number,
	hitPart: string,
	headshot: boolean,
	point: Vec3,
}

export type WeaponDefinition = {
	version: string,
	id: string,
	class: string,
	damage: number,
	headshotMultiplier: number,
	rpm: number,
	magazine: number,
	reserve: number,
	reloadTime: number,
	spreadDeg: number,
	rangeStuds: number,
	movementMultiplier: number,
	pellets: number,
}

export type MapMetadata = {
	version: string,
	id: string,
	bounds: { min: Vec3, max: Vec3 },
	spawns: { { team: string, point: Vec3 } },
	objectives: { { id: string, point: Vec3, radius: number } },
	minTeamSize: number,
	maxTeamSize: number,
	coverCount: number,
}

export type MatchState = {
	version: string,
	matchId: string,
	phase: string,
	timeRemaining: number,
	scoreA: number,
	scoreB: number,
	scoreLimit: number,
}

local Contracts: any = {}

Contracts.VERSION = "1.0.0"

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isInteger(value: any): boolean
	return isFiniteNumber(value) and value % 1 == 0
end

local function isString(value: any): boolean
	return type(value) == "string" and value ~= ""
end

local function isVec3(value: any): boolean
	return type(value) == "table" and isFiniteNumber(value.x) and isFiniteNumber(value.y) and isFiniteNumber(value.z)
end

local function isVersion(value: any): boolean
	return value == Contracts.VERSION
end

local function fail(message: string): (boolean, string?)
	return false, message
end

local function ok(): (boolean, string?)
	return true, nil
end

Contracts.MovementSnapshot = {}
Contracts.MovementCorrection = {}
Contracts.FireRequest = {}
Contracts.AmmoState = {}
Contracts.ReloadRequest = {}
Contracts.ShotResult = {}
Contracts.DamageEvent = {}
Contracts.WeaponDefinition = {}
Contracts.MapMetadata = {}
Contracts.MatchState = {}

function Contracts.MovementSnapshot.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("MovementSnapshot must be a table")
	end
	if not isVersion(payload.version) then
		return fail("MovementSnapshot.version mismatch")
	end
	if not isInteger(payload.sequence) or payload.sequence < 0 then
		return fail("MovementSnapshot.sequence must be a non-negative integer")
	end
	if not isInteger(payload.tick) or payload.tick < 0 then
		return fail("MovementSnapshot.tick must be a non-negative integer")
	end
	if not isVec3(payload.position) then
		return fail("MovementSnapshot.position must be Vec3")
	end
	if not isVec3(payload.velocity) then
		return fail("MovementSnapshot.velocity must be Vec3")
	end
	if not isFiniteNumber(payload.yaw) then
		return fail("MovementSnapshot.yaw must be a number")
	end
	if not isString(payload.state) then
		return fail("MovementSnapshot.state must be a non-empty string")
	end
	for _, key in { "grounded", "sliding", "diving", "prone", "crouching" } do
		if type(payload[key]) ~= "boolean" then
			return fail("MovementSnapshot." .. key .. " must be boolean")
		end
	end
	return ok()
end

function Contracts.MovementCorrection.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("MovementCorrection must be a table")
	end
	if not isVersion(payload.version) then
		return fail("MovementCorrection.version mismatch")
	end
	if not isInteger(payload.sequence) or payload.sequence < 0 then
		return fail("MovementCorrection.sequence must be a non-negative integer")
	end
	if not isVec3(payload.position) then
		return fail("MovementCorrection.position must be Vec3")
	end
	if type(payload.hard) ~= "boolean" then
		return fail("MovementCorrection.hard must be boolean")
	end
	if payload.reason ~= nil and not isString(payload.reason) then
		return fail("MovementCorrection.reason must be a non-empty string when present")
	end
	return ok()
end

function Contracts.FireRequest.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("FireRequest must be a table")
	end
	if not isVersion(payload.version) then
		return fail("FireRequest.version mismatch")
	end
	if not isInteger(payload.sequence) or payload.sequence < 0 then
		return fail("FireRequest.sequence must be a non-negative integer")
	end
	if not isFiniteNumber(payload.clientTime) then
		return fail("FireRequest.clientTime must be a number")
	end
	if not isString(payload.weaponId) then
		return fail("FireRequest.weaponId must be a non-empty string")
	end
	if not isVec3(payload.origin) then
		return fail("FireRequest.origin must be Vec3")
	end
	if not isVec3(payload.direction) then
		return fail("FireRequest.direction must be Vec3")
	end
	if type(payload.ads) ~= "boolean" then
		return fail("FireRequest.ads must be boolean")
	end
	if type(payload.crouching) ~= "boolean" then
		return fail("FireRequest.crouching must be boolean")
	end
	if type(payload.prone) ~= "boolean" then
		return fail("FireRequest.prone must be boolean")
	end
	local length = math.sqrt(
		payload.direction.x * payload.direction.x
			+ payload.direction.y * payload.direction.y
			+ payload.direction.z * payload.direction.z
	)
	if math.abs(length - 1) > 0.05 then
		return fail("FireRequest.direction must be a unit vector")
	end
	return ok()
end

function Contracts.AmmoState.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("AmmoState must be a table")
	end
	if not isVersion(payload.version) then
		return fail("AmmoState.version mismatch")
	end
	if not isString(payload.weaponId) then
		return fail("AmmoState.weaponId must be a non-empty string")
	end
	if not isInteger(payload.magazine) or payload.magazine < 0 then
		return fail("AmmoState.magazine must be a non-negative integer")
	end
	if not isInteger(payload.reserve) or payload.reserve < 0 then
		return fail("AmmoState.reserve must be a non-negative integer")
	end
	if type(payload.reloading) ~= "boolean" then
		return fail("AmmoState.reloading must be boolean")
	end
	return ok()
end

function Contracts.ReloadRequest.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("ReloadRequest must be a table")
	end
	if not isVersion(payload.version) then
		return fail("ReloadRequest.version mismatch")
	end
	if not isString(payload.weaponId) then
		return fail("ReloadRequest.weaponId must be a non-empty string")
	end
	return ok()
end

function Contracts.ShotResult.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("ShotResult must be a table")
	end
	if not isVersion(payload.version) then
		return fail("ShotResult.version mismatch")
	end
	if not isInteger(payload.sequence) or payload.sequence < 0 then
		return fail("ShotResult.sequence must be a non-negative integer")
	end
	if type(payload.hit) ~= "boolean" then
		return fail("ShotResult.hit must be boolean")
	end
	if not isFiniteNumber(payload.damage) or payload.damage < 0 then
		return fail("ShotResult.damage must be a non-negative number")
	end
	if payload.hit then
		if not isString(payload.hitPart) then
			return fail("ShotResult.hitPart is required when hit=true")
		end
		if not isVec3(payload.point) then
			return fail("ShotResult.point is required when hit=true")
		end
		if not isFiniteNumber(payload.distance) or payload.distance < 0 then
			return fail("ShotResult.distance is required when hit=true")
		end
	end
	if type(payload.headshot) ~= "boolean" then
		return fail("ShotResult.headshot must be boolean")
	end
	return ok()
end

function Contracts.DamageEvent.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("DamageEvent must be a table")
	end
	if not isVersion(payload.version) then
		return fail("DamageEvent.version mismatch")
	end
	if not isString(payload.eventId) then
		return fail("DamageEvent.eventId must be a non-empty string")
	end
	if not isFiniteNumber(payload.serverTime) then
		return fail("DamageEvent.serverTime must be a number")
	end
	if not isInteger(payload.attackerUserId) or not isInteger(payload.victimUserId) then
		return fail("DamageEvent user ids must be integers")
	end
	if not isString(payload.weaponId) or not isString(payload.hitPart) then
		return fail("DamageEvent.weaponId/hitPart must be non-empty strings")
	end
	if not isFiniteNumber(payload.amount) or payload.amount <= 0 then
		return fail("DamageEvent.amount must be positive")
	end
	if type(payload.headshot) ~= "boolean" then
		return fail("DamageEvent.headshot must be boolean")
	end
	if not isVec3(payload.point) then
		return fail("DamageEvent.point must be Vec3")
	end
	return ok()
end

function Contracts.WeaponDefinition.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("WeaponDefinition must be a table")
	end
	if not isVersion(payload.version) then
		return fail("WeaponDefinition.version mismatch")
	end
	if not isString(payload.id) or not isString(payload.class) then
		return fail("WeaponDefinition id/class must be non-empty strings")
	end
	for _, key in
		{
			"damage",
			"headshotMultiplier",
			"rpm",
			"magazine",
			"reserve",
			"reloadTime",
			"spreadDeg",
			"rangeStuds",
			"movementMultiplier",
			"pellets",
		}
	do
		if not isFiniteNumber(payload[key]) or payload[key] <= 0 then
			return fail("WeaponDefinition." .. key .. " must be positive")
		end
	end
	return ok()
end

function Contracts.MapMetadata.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("MapMetadata must be a table")
	end
	if not isVersion(payload.version) then
		return fail("MapMetadata.version mismatch")
	end
	if not isString(payload.id) then
		return fail("MapMetadata.id must be a non-empty string")
	end
	if type(payload.bounds) ~= "table" or not isVec3(payload.bounds.min) or not isVec3(payload.bounds.max) then
		return fail("MapMetadata.bounds must contain min/max Vec3")
	end
	if type(payload.spawns) ~= "table" or #payload.spawns == 0 then
		return fail("MapMetadata.spawns must be non-empty")
	end
	for _, spawn in payload.spawns do
		if type(spawn) ~= "table" or not isString(spawn.team) or not isVec3(spawn.point) then
			return fail("MapMetadata.spawns[] entries are invalid")
		end
	end
	if type(payload.objectives) ~= "table" then
		return fail("MapMetadata.objectives must be a table")
	end
	if not isInteger(payload.minTeamSize) or not isInteger(payload.maxTeamSize) then
		return fail("MapMetadata team sizes must be integers")
	end
	if payload.minTeamSize < 1 or payload.maxTeamSize < payload.minTeamSize then
		return fail("MapMetadata team sizes are out of range")
	end
	if not isInteger(payload.coverCount) or payload.coverCount < 0 then
		return fail("MapMetadata.coverCount must be a non-negative integer")
	end
	return ok()
end

function Contracts.MatchState.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("MatchState must be a table")
	end
	if not isVersion(payload.version) then
		return fail("MatchState.version mismatch")
	end
	if not isString(payload.matchId) then
		return fail("MatchState.matchId must be a non-empty string")
	end
	if not isString(payload.phase) then
		return fail("MatchState.phase must be a non-empty string")
	end
	for _, key in { "timeRemaining", "scoreA", "scoreB", "scoreLimit" } do
		if not isFiniteNumber(payload[key]) then
			return fail("MatchState." .. key .. " must be a number")
		end
	end
	if payload.scoreLimit <= 0 then
		return fail("MatchState.scoreLimit must be positive")
	end
	return ok()
end

return Contracts
