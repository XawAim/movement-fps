--!strict
-- Ощущение оружия: отдача, разброс, вспышка. Числа — гипотезы сандбокса.

export type RecoilStep = {
	pitchDeg: number,
	yawDeg: number,
}

export type Feel = {
	recoilPattern: { RecoilStep },
	adsRecoilMultiplier: number,
	recoilReset: number,
	recoilRecovery: number,
	hipShakePitchDeg: number,
	hipShakeYawDeg: number,
	adsShakePitchDeg: number,
	adsShakeYawDeg: number,
	shakeRecovery: number,
	shakeBack: number,
	viewmodelKick: number,
	limbMultiplier: number,
	adsSpreadMultiplier: number,
	crouchSpreadMultiplier: number,
	adsBloomMultiplier: number,
	bloomPerShot: number,
	maxBloom: number,
	bloomReset: number,
	shotSoundId: string,
	hitSoundId: string,
}

local Feel: { [string]: Feel } = {
	honey_badger = {
		-- Читаемый паттерн: вертикальный подъём с небольшим маятником.
		recoilPattern = {
			{ pitchDeg = 0.55, yawDeg = 0 },
			{ pitchDeg = 0.5, yawDeg = 0.08 },
			{ pitchDeg = 0.48, yawDeg = 0.14 },
			{ pitchDeg = 0.42, yawDeg = 0.05 },
			{ pitchDeg = 0.4, yawDeg = -0.08 },
			{ pitchDeg = 0.38, yawDeg = -0.16 },
			{ pitchDeg = 0.35, yawDeg = -0.1 },
			{ pitchDeg = 0.33, yawDeg = 0.02 },
			{ pitchDeg = 0.3, yawDeg = 0.12 },
			{ pitchDeg = 0.28, yawDeg = 0.18 },
			{ pitchDeg = 0.26, yawDeg = 0.1 },
			{ pitchDeg = 0.24, yawDeg = -0.02 },
			{ pitchDeg = 0.22, yawDeg = -0.12 },
			{ pitchDeg = 0.2, yawDeg = -0.18 },
			{ pitchDeg = 0.18, yawDeg = -0.08 },
			{ pitchDeg = 0.16, yawDeg = 0.04 },
			{ pitchDeg = 0.14, yawDeg = 0.12 },
			{ pitchDeg = 0.12, yawDeg = 0.18 },
			{ pitchDeg = 0.1, yawDeg = 0.08 },
			{ pitchDeg = 0.08, yawDeg = -0.04 },
		},
		adsRecoilMultiplier = 0.35,
		recoilReset = 0.35,
		recoilRecovery = 12,
		hipShakePitchDeg = 0.28,
		hipShakeYawDeg = 0.36,
		adsShakePitchDeg = 0.12,
		adsShakeYawDeg = 0.16,
		shakeRecovery = 30,
		shakeBack = 0.012,
		viewmodelKick = 0.03,
		limbMultiplier = 0.8,
		adsSpreadMultiplier = 0.35,
		crouchSpreadMultiplier = 0.7,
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
