--!strict
-- Пробитие стен: сколько студов материала пуля проходит и как теряет урон.
export type Settings = {
	maxDepth: number,
	maxWalls: number,
	damageMultiplier: number,
}

local Penetration: { [string]: Settings } = {
	honey_badger = {
		maxDepth = 1.6,
		maxWalls = 2,
		damageMultiplier = 0.45,
	},
	beretta_arx = {
		maxDepth = 2.2,
		maxWalls = 2,
		damageMultiplier = 0.5,
	},
}

return Penetration
