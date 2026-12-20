--!strict
-- Зоны попадания и их множители урона.
-- Чистая логика без Roblox API: серверный бой и тесты используют один модуль.
--
-- Голова берёт множитель из WeaponDefinition.headshotMultiplier (у каждого
-- ствола свой), остальные зоны — из Feel оружия.
-- Поддержаны имена частей R15 (UpperTorso/LowerTorso/LeftUpperArm/...)
-- и R6 (Torso/Left Arm/Left Leg/Head).

export type ZoneName = "head" | "upperTorso" | "lowerTorso" | "arms" | "legs"

export type ZoneMultipliers = {
	upperTorsoMultiplier: number,
	lowerTorsoMultiplier: number,
	armMultiplier: number,
	legMultiplier: number,
}

export type WeaponLike = {
	headshotMultiplier: number,
}

local HitZones = {}

HitZones.ZONES = { "head", "upperTorso", "lowerTorso", "arms", "legs" } :: { ZoneName }

-- Зона по имени части R15/R6; nil — имя не похоже на часть тела
-- (например, кастомный меш игрока: Cap, Body, Headset).
function HitZones.namedZone(partName: string): ZoneName?
	local lower = string.lower(partName)

	if lower == "head" then
		return "head"
	end
	if string.find(lower, "lowertorso", 1, true) then
		return "lowerTorso"
	end
	if string.find(lower, "uppertorso", 1, true) or lower == "torso" or lower == "humanoidrootpart" then
		return "upperTorso"
	end
	if string.find(lower, "arm", 1, true) or string.find(lower, "hand", 1, true) then
		return "arms"
	end
	if string.find(lower, "leg", 1, true) or string.find(lower, "foot", 1, true) then
		return "legs"
	end
	return nil
end

-- Определяет зону по имени части. Неизвестные части считаются верхним
-- торсом (базовый урон), чтобы не давать случайных бонусов или штрафов.
function HitZones.zoneOfPart(partName: string): ZoneName
	return HitZones.namedZone(partName) or "upperTorso"
end

-- Множитель урона по готовой зоне.
function HitZones.multiplierFor(zone: ZoneName, weapon: WeaponLike, feel: ZoneMultipliers): number
	if zone == "head" then
		return weapon.headshotMultiplier
	elseif zone == "upperTorso" then
		return feel.upperTorsoMultiplier
	elseif zone == "lowerTorso" then
		return feel.lowerTorsoMultiplier
	elseif zone == "arms" then
		return feel.armMultiplier
	end
	return feel.legMultiplier
end

-- Возвращает зону и итоговый множитель урона для части тела.
function HitZones.resolve(partName: string, weapon: WeaponLike, feel: ZoneMultipliers): (ZoneName, number)
	local zone = HitZones.zoneOfPart(partName)
	return zone, HitZones.multiplierFor(zone, weapon, feel)
end

return HitZones
