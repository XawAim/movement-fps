--!strict
-- Пробитие стен: сколько студов материала пуля проходит и как теряет урон.
export type Settings = {
	maxDepth: number,
	maxWalls: number,
	damageMultiplier: number,
}

local Penetration: { [string]: Settings } = {
	kilo_141 = {
		maxDepth = 2.2,
		maxWalls = 2,
		damageMultiplier = 0.5,
	},
}

return Penetration
