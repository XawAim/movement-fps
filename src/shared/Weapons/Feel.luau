--!strict
-- Ощущение оружия: отдача, разброс, вспышка. Числа — гипотезы сандбокса.

export type Feel = {
	recoilPitch: number,
	recoilYaw: number,
	recoilRecovery: number,
	viewmodelKick: number,
	limbMultiplier: number,
	adsSpreadMultiplier: number,
	adsBloomMultiplier: number,
	bloomPerShot: number,
	maxBloom: number,
	bloomReset: number,
	shotSoundId: string,
	hitSoundId: string,
}

local Feel: { [string]: Feel } = {
	honey_badger = {
		recoilPitch = math.rad(0.35),
		recoilYaw = math.rad(0.1),
		recoilRecovery = 12,
		viewmodelKick = 0.03,
		limbMultiplier = 0.8,
		adsSpreadMultiplier = 0.35,
		adsBloomMultiplier = 0.4,
		bloomPerShot = math.rad(0.28),
		maxBloom = math.rad(2),
		bloomReset = 0.3,
		-- Пока пусто: нужен загруженный в Roblox звук, а не случайный чужой ID.
		shotSoundId = "",
		hitSoundId = "",
	},
}

return Feel
