--!strict
-- Ощущение оружия: отдача, разброс, вспышка. Числа — гипотезы сандбокса.

export type Feel = {
	recoilPitch: number,
	recoilYaw: number,
	recoilRecovery: number,
	viewmodelKick: number,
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
		bloomPerShot = math.rad(0.28),
		maxBloom = math.rad(2),
		bloomReset = 0.3,
		-- Пока пусто: нужен загруженный в Roblox звук, а не случайный чужой ID.
		shotSoundId = "",
		hitSoundId = "",
	},
}

return Feel
