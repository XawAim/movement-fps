--!strict
-- Данные оружия. Все числа — гипотезы сандбокса, не финальный баланс.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))

export type Definition = Contracts.WeaponDefinition

local Definitions: { [string]: Definition } = {
	honey_badger = {
		version = Contracts.VERSION,
		id = "honey_badger",
		class = "smg",
		damage = 37.5,
		headshotMultiplier = 1.5,
		rpm = 698,
		magazine = 20,
		reserve = 120,
		reloadTime = 3.067,
		reloadTimeEmpty = 3.067,
		adsTime = 0.29,
		sprintToFireTime = 0.268,
		bulletSpeed = 740,
		spreadDeg = 5.0,
		rangeStuds = 220,
		movementMultiplier = 1,
		pellets = 1,
	},
	beretta_arx = {
		version = Contracts.VERSION,
		id = "beretta_arx",
		class = "ar",
		damage = 37.5,
		headshotMultiplier = 1.5,
		rpm = 698,
		magazine = 20,
		reserve = 120,
		reloadTime = 3.067,
		reloadTimeEmpty = 3.067,
		adsTime = 0.29,
		sprintToFireTime = 0.268,
		bulletSpeed = 740,
		spreadDeg = 5.0,
		rangeStuds = 220,
		movementMultiplier = 1,
		pellets = 1,
	},
}

for id, definition in Definitions do
	local ok, reason = Contracts.WeaponDefinition.validate(definition)
	assert(ok, string.format("invalid weapon definition '%s': %s", id, tostring(reason)))
end

return Definitions
