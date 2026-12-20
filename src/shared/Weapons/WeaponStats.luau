--!strict
-- Список параметров оружия для экрана DETAILS (как в COD).
-- Чистая логика: получает Definition, Feel и Tuning и возвращает готовые строки.
-- Новые стволы обязаны иметь все поля, иначе строка будет "--".

export type Row = {
	key: string,
	label: string,
	value: string,
}

local WeaponStats = {}

local function formatNumber(value: number, decimals: number): string
	local text = string.format("%." .. tostring(decimals) .. "f", value)
	return text
end

local function percent(value: number): string
	return string.format("%d%%", math.floor(value + 0.5))
end

-- Все 18 строк в порядке экрана: левая колонка (1–9), затем правая (10–18).
function WeaponStats.rows(weapon: any, feel: any, tuning: any): { Row }
	local movement = tonumber(weapon.movementMultiplier) or 1
	local studsToMeters = 0.28

	local fireIntervalMs = math.floor(60000 / (tonumber(weapon.rpm) or 1) + 0.5)
	local adsTimeMs = math.floor((tonumber(weapon.adsTime) or 0) * 1000 + 0.5)
	local sprintToFireMs = math.floor((tonumber(weapon.sprintToFireTime) or 0) * 1000 + 0.5)

	local baseSpread = tonumber(weapon.spreadDeg) or 0
	local hipBase = tonumber(feel.hipBaseSpreadMultiplier) or 0
	local crouchScale = tonumber(feel.crouchSpreadMultiplier) or 1
	local maxBloom = math.deg(tonumber(feel.maxBloom) or 0)

	local hipMin = baseSpread * hipBase
	local hipMax = hipMin + maxBloom
	local crouchMin = baseSpread * crouchScale * hipBase
	local crouchMax = crouchMin + maxBloom * crouchScale
	local adsSpread = baseSpread * (tonumber(feel.adsBaseSpreadMultiplier) or 0)

	local function speed(studsPerSecond: number): string
		return formatNumber((tonumber(studsPerSecond) or 0) * studsToMeters * movement, 2) .. " m/s"
	end

	return {
		{ key = "fireInterval", label = "Fire Interval", value = tostring(fireIntervalMs) .. " ms" },
		{
			key = "bulletSpeed",
			label = "Bullet Speed",
			value = tostring(math.floor((tonumber(weapon.bulletSpeed) or 0) + 0.5)) .. " m/s",
		},
		{ key = "capacity", label = "Capacity", value = tostring(tonumber(weapon.magazine) or 0) },
		{
			key = "reloadTime",
			label = "Reload Time",
			value = formatNumber(tonumber(weapon.reloadTime) or 0, 2) .. " s",
		},
		{
			key = "emptyReload",
			label = "Empty Reload",
			value = formatNumber(tonumber(weapon.reloadTimeEmpty) or 0, 2) .. " s",
		},
		{ key = "adsTime", label = "ADS Time", value = tostring(adsTimeMs) .. " ms" },
		{ key = "sprintToFire", label = "Sprint to Fire", value = tostring(sprintToFireMs) .. " ms" },
		{ key = "moveSpeed", label = "Move Speed", value = speed(tuning.WalkSpeed) },
		{ key = "adsMoveSpeed", label = "ADS Move Speed", value = speed(tuning.AdsWalkSpeed) },
		{ key = "crouchSpeed", label = "Crouch Speed", value = speed(tuning.CrouchSpeed) },
		{ key = "sprintSpeed", label = "Sprint Speed", value = speed(tuning.SprintSpeed) },
		{ key = "tacSprint", label = "Tac Sprint", value = speed(tuning.TacSprintSpeed) },
		{
			key = "hipSpread",
			label = "Hip Spread",
			value = string.format("%s–%s°", formatNumber(hipMin, 2), formatNumber(hipMax, 2)),
		},
		{
			key = "crouchSpread",
			label = "Crouch Spread",
			value = string.format("%s–%s°", formatNumber(crouchMin, 2), formatNumber(crouchMax, 2)),
		},
		{ key = "adsSpread", label = "ADS Spread", value = formatNumber(adsSpread, 2) .. "°" },
		{
			key = "verticalRecoil",
			label = "Vertical Recoil",
			value = percent(tonumber(feel.verticalRecoilPercent) or 100),
		},
		{
			key = "horizontalRecoil",
			label = "Horiz. Recoil",
			value = percent(tonumber(feel.horizontalRecoilPercent) or 100),
		},
		{
			key = "hitFlinch",
			label = "Hit Flinch",
			value = percent(tonumber(feel.hitFlinchPercent) or 100),
		},
	}
end

return WeaponStats
