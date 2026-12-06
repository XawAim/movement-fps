--!strict
-- BO6-подобный гибрид: до hitscanRange попадание мгновенное,
-- дальше работает снаряд с конечной скоростью и гравитацией.
local Ballistics = {
	Gravity = 20,
	MaxLifetime = 2,
	Step = 1 / 180,
	-- В WeaponDefinition скорость записана в м/с, в Roblox — студы/с.
	StudsPerMeter = 0.28,
	HitscanRange = {
		honey_badger = 60,
		beretta_arx = 90,
	},
}

function Ballistics.bulletSpeedStuds(weapon: any): number
	return (tonumber(weapon.bulletSpeed) or 0) / Ballistics.StudsPerMeter
end

return Ballistics
