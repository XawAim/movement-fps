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
	adsBlend: number,
	landingPenalty: number,
	airborne: boolean,
	crouching: boolean,
	prone: boolean,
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
	sourcePosition: Vec3,
	remainingHealth: number,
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
	reloadTimeEmpty: number,
	adsTime: number,
	sprintToFireTime: number,
	bulletSpeed: number,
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

-- Лоадаут: сборка игрока (оружие + аттачменты, перки, снаряжение, полевая модификация).
-- Максимальные количества (10 сборок, 5 аттачментов, 3 перка) проверяет
-- семантическая валидация Loadouts, здесь только форма данных.
export type LoadoutWeapon = {
	weaponId: string,
	attachments: { string },
}

export type Loadout = {
	version: string,
	name: string,
	primary: LoadoutWeapon,
	secondary: LoadoutWeapon,
	perks: { string },
	lethal: string?,
	tactical: string?,
	fieldUpgrade: string?,
}

-- LoadoutSet (client -> server): запрос состояния, выбор активной сборки, правка сборки.
export type LoadoutAction = {
	version: string,
	action: string,
	index: number?,
	loadout: Loadout?,
}

-- LoadoutState (server -> client): все сборки игрока и номер активной.
export type LoadoutState = {
	version: string,
	activeIndex: number,
	maxLoadouts: number,
	maxAttachments: number,
	maxPerks: number,
	loadouts: { Loadout },
}

-- Патроны и перезарядка: сервер — источник истины.
-- AmmoState (server -> client): текущий запас и состояние перезарядки.
export type AmmoState = {
	version: string,
	weaponId: string,
	magazine: number,
	reserve: number,
	reloading: boolean,
	reloadDuration: number,
}

-- ReloadRequest (client -> server): запрос начала перезарядки.
export type ReloadRequest = {
	version: string,
	weaponId: string,
}

-- SwitchWeapon (client -> server): смена ствола (сервер сбрасывает патроны на полные).
export type SwitchWeapon = {
	version: string,
	weaponId: string,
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
Contracts.ShotResult = {}
Contracts.DamageEvent = {}
Contracts.WeaponDefinition = {}
Contracts.MapMetadata = {}
Contracts.MatchState = {}
Contracts.Loadout = {}
Contracts.LoadoutAction = {}
Contracts.LoadoutState = {}
Contracts.AmmoState = {}
Contracts.ReloadRequest = {}
Contracts.SwitchWeapon = {}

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
	if not isFiniteNumber(payload.adsBlend) or payload.adsBlend < 0 or payload.adsBlend > 1 then
		return fail("FireRequest.adsBlend must be within 0..1")
	end
	if not isFiniteNumber(payload.landingPenalty) or payload.landingPenalty < 0 or payload.landingPenalty > 1 then
		return fail("FireRequest.landingPenalty must be within 0..1")
	end
	if type(payload.airborne) ~= "boolean" then
		return fail("FireRequest.airborne must be boolean")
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
	if not isVec3(payload.sourcePosition) then
		return fail("DamageEvent.sourcePosition must be Vec3")
	end
	if not isFiniteNumber(payload.remainingHealth) or payload.remainingHealth < 0 then
		return fail("DamageEvent.remainingHealth must be non-negative")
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
			"reloadTimeEmpty",
			"adsTime",
			"sprintToFireTime",
			"bulletSpeed",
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

-- Список строк: плотный массив уникальных непустых строк, не длиннее maxCount.
local function validateStringList(list: any, label: string, maxCount: number): (boolean, string?)
	if type(list) ~= "table" then
		return fail(label .. " must be a list")
	end
	local count = 0
	local seen: { [string]: boolean } = {}
	for key, value in list do
		if not isInteger(key) or key < 1 then
			return fail(label .. " must be an array")
		end
		count += 1
		if count > maxCount then
			return fail(string.format("%s allows at most %d entries", label, maxCount))
		end
		if not isString(value) or #value > 64 then
			return fail(label .. " entries must be non-empty strings up to 64 chars")
		end
		if seen[value] then
			return fail(label .. " entries must be unique")
		end
		seen[value] = true
	end
	for index = 1, count do
		if list[index] == nil then
			return fail(label .. " must be a dense array")
		end
	end
	return ok()
end

function Contracts.Loadout.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("Loadout must be a table")
	end
	if not isVersion(payload.version) then
		return fail("Loadout.version mismatch")
	end
	if not isString(payload.name) or #payload.name > 64 then
		return fail("Loadout.name must be a non-empty string up to 64 chars")
	end
	for _, key in { "primary", "secondary" } do
		local weapon = payload[key]
		if type(weapon) ~= "table" then
			return fail("Loadout." .. key .. " must be a table")
		end
		if not isString(weapon.weaponId) then
			return fail("Loadout." .. key .. ".weaponId must be a non-empty string")
		end
		local okList, reason = validateStringList(weapon.attachments, "Loadout." .. key .. ".attachments", 8)
		if not okList then
			return false, reason
		end
	end
	local okPerks, perksReason = validateStringList(payload.perks, "Loadout.perks", 8)
	if not okPerks then
		return false, perksReason
	end
	for _, key in { "lethal", "tactical", "fieldUpgrade" } do
		local value = payload[key]
		if value ~= nil and not isString(value) then
			return fail("Loadout." .. key .. " must be a non-empty string when set")
		end
	end
	return ok()
end

function Contracts.LoadoutAction.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("LoadoutAction must be a table")
	end
	if not isVersion(payload.version) then
		return fail("LoadoutAction.version mismatch")
	end
	local action = payload.action
	if action == "request" then
		return ok()
	end
	if action == "select" or action == "update" then
		if not isInteger(payload.index) or payload.index < 1 then
			return fail("LoadoutAction.index must be a positive integer")
		end
		if action == "update" then
			local okLoadout, reason = Contracts.Loadout.validate(payload.loadout)
			if not okLoadout then
				return fail("LoadoutAction.loadout: " .. tostring(reason))
			end
		end
		return ok()
	end
	return fail("LoadoutAction.action must be request, select or update")
end

function Contracts.LoadoutState.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("LoadoutState must be a table")
	end
	if not isVersion(payload.version) then
		return fail("LoadoutState.version mismatch")
	end
	for _, key in { "activeIndex", "maxLoadouts", "maxAttachments", "maxPerks" } do
		if not isInteger(payload[key]) or payload[key] < 1 then
			return fail("LoadoutState." .. key .. " must be a positive integer")
		end
	end
	if type(payload.loadouts) ~= "table" then
		return fail("LoadoutState.loadouts must be a list")
	end
	local count = 0
	for key, loadout in payload.loadouts do
		if not isInteger(key) or key < 1 or key > payload.maxLoadouts then
			return fail("LoadoutState.loadouts keys must be within 1..maxLoadouts")
		end
		count += 1
		local okLoadout, reason = Contracts.Loadout.validate(loadout)
		if not okLoadout then
			return fail("LoadoutState.loadouts[" .. tostring(key) .. "]: " .. tostring(reason))
		end
	end
	if count ~= payload.maxLoadouts then
		return fail("LoadoutState.loadouts must contain exactly maxLoadouts entries")
	end
	if payload.activeIndex > payload.maxLoadouts then
		return fail("LoadoutState.activeIndex must be within 1..maxLoadouts")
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
	for _, key in { "magazine", "reserve" } do
		if not isInteger(payload[key]) or payload[key] < 0 then
			return fail("AmmoState." .. key .. " must be a non-negative integer")
		end
	end
	if type(payload.reloading) ~= "boolean" then
		return fail("AmmoState.reloading must be boolean")
	end
	if not isFiniteNumber(payload.reloadDuration) or payload.reloadDuration < 0 then
		return fail("AmmoState.reloadDuration must be a non-negative number")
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

function Contracts.SwitchWeapon.validate(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return fail("SwitchWeapon must be a table")
	end
	if not isVersion(payload.version) then
		return fail("SwitchWeapon.version mismatch")
	end
	if not isString(payload.weaponId) then
		return fail("SwitchWeapon.weaponId must be a non-empty string")
	end
	return ok()
end

return Contracts
