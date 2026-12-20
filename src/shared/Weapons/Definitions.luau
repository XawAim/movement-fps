--!strict
-- Данные оружия. Все числа — гипотезы сандбокса, не финальный баланс.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Classes = require(Shared:WaitForChild("Weapons"):WaitForChild("Classes"))

export type Definition = Contracts.WeaponDefinition

local Definitions: { [string]: Definition } = {
	kilo_141 = {
		version = Contracts.VERSION,
		id = "kilo_141",
		class = "ar",
		-- Kilo 141 — 5.56 АР: под 100 HP 6 попаданий в верхний торс (108), ~0.49 с.
		-- В голову 24.3 → 5 попаданий (121.5), ~0.41 с.
		damage = 18,
		headshotMultiplier = 1.35,
		rpm = 650,
		magazine = 30,
		reserve = 120,
		reloadTime = 2.4,
		reloadTimeEmpty = 2.9,
		adsTime = 0.25,
		sprintToFireTime = 0.22,
		bulletSpeed = 740,
		spreadDeg = 4.0,
		rangeStuds = 220,
		movementMultiplier = 1,
		pellets = 1,
	},
}

for id, definition in Definitions do
	local ok, reason = Contracts.WeaponDefinition.validate(definition)
	assert(ok, string.format("invalid weapon definition '%s': %s", id, tostring(reason)))
	ok, reason = Classes.validateDefinition(definition)
	assert(ok, string.format("invalid weapon definition '%s': %s", id, tostring(reason)))
end

return Definitions
