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
		damage = 20,
		headshotMultiplier = 1.5,
		rpm = 600,
		magazine = 30,
		reserve = 120,
		reloadTime = 2.1,
		reloadTimeEmpty = 2.5,
		spreadDeg = 5.0,
		rangeStuds = 220,
		movementMultiplier = 1,
		pellets = 1,
	},
	beretta_arx = {
		version = Contracts.VERSION,
		id = "beretta_arx",
		class = "ar",
		damage = 20,
		headshotMultiplier = 1.5,
		rpm = 600,
		magazine = 30,
		reserve = 120,
		reloadTime = 2.1,
		reloadTimeEmpty = 2.5,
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
