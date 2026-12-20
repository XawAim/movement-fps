--!strict
-- Метательный нож: статы из Modern Warfare 2019 (первый Warzone).
-- Сервер — источник истины по зарядам, полёту и урону.

local ThrowingKnifeConfig = {
	Id = "throwing_knife",
	DisplayName = "Throwing Knife",
	AssetName = "ThrowingKnife",
	Charges = 1,
	Cooldown = 0.5,
	-- Дальность MW2019: 40 м (в студах — через StudsPerMeter 0.28).
	Range = 40 / 0.28,
	-- Скорость броска, студы/с; фиксированная, без зарядки.
	Speed = 90,
	Gravity = 18,
	MaxLifetime = 6,
	Step = 1 / 120,
	-- Урон MW2019: 135 (ваншот по 100 HP). Множители зон — как у остального оружия.
	Damage = 135,
	HeadshotMultiplier = 1.5,
	LegMultiplier = 0.85,
	VisualLength = 1.2,
	-- Нож остаётся в цели/поверхности и его можно поднять, подойдя к нему.
	PickupSeconds = 12,
	PickupRadius = 6,
	PickupArmDelay = 0,
	OriginTolerance = 10,
	-- Анимация замаха/броска в руках (секунды).
	ThrowSeconds = 0.18,
	RecoverSeconds = 0.12,
}

table.freeze(ThrowingKnifeConfig)

return ThrowingKnifeConfig
