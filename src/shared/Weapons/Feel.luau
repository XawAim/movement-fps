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
	hipScreenShake: number,
	adsScreenShake: number,
	hipScreenShakeRoll: number,
	adsScreenShakeRoll: number,
	viewmodelKick: number,
	limbMultiplier: number,
	crouchSpreadMultiplier: number,
	proneSpreadMultiplier: number,
	hipMovingSpreadMultiplier: number,
	adsMovingSpreadMultiplier: number,
	adsIncompleteSpreadMultiplier: number,
	landingSpreadMultiplier: number,
	crouchRecoilMultiplier: number,
	proneRecoilMultiplier: number,
	bloomPerShot: number,
	maxBloom: number,
	bloomReset: number,
	shotSoundId: string,
	hitSoundId: string,
	reloadSoundId: string,
	reloadFinishSoundId: string,
}

local Feel: { [string]: Feel } = {
	honey_badger = {
		-- Читаемый паттерн: вертикальный подъём с небольшим маятником.
		recoilPattern = {
			{ pitchDeg = 0.5, yawDeg = 0 },
			{ pitchDeg = 0.45, yawDeg = 0.02 },
			{ pitchDeg = 0.42, yawDeg = 0.03 },
			{ pitchDeg = 0.4, yawDeg = 0.02 },
			{ pitchDeg = 0.38, yawDeg = 0.01 },
			{ pitchDeg = 0.35, yawDeg = 0 },
			{ pitchDeg = 0.33, yawDeg = -0.02 },
			{ pitchDeg = 0.31, yawDeg = -0.03 },
			{ pitchDeg = 0.29, yawDeg = -0.02 },
			{ pitchDeg = 0.27, yawDeg = 0 },
			{ pitchDeg = 0.25, yawDeg = 0.02 },
			{ pitchDeg = 0.23, yawDeg = 0.03 },
			{ pitchDeg = 0.21, yawDeg = 0.02 },
			{ pitchDeg = 0.19, yawDeg = 0 },
			{ pitchDeg = 0.17, yawDeg = -0.02 },
		},
		adsRecoilMultiplier = 0.3,
		recoilReset = 0.35,
		recoilRecovery = 12,
		hipShakePitchDeg = 0.55,
		hipShakeYawDeg = 0.75,
		adsShakePitchDeg = 0.2,
		adsShakeYawDeg = 0.3,
		shakeRecovery = 26,
		shakeBack = 0.03,
		hipScreenShake = 0.15,
		adsScreenShake = 0.04,
		hipScreenShakeRoll = 0.7,
		adsScreenShakeRoll = 0.18,
		viewmodelKick = 0.03,
		limbMultiplier = 0.8,
		crouchSpreadMultiplier = 0.7,
		proneSpreadMultiplier = 0.6,
		hipMovingSpreadMultiplier = 1.45,
		adsMovingSpreadMultiplier = 0.18,
		adsIncompleteSpreadMultiplier = 0.9,
		landingSpreadMultiplier = 1.25,
		crouchRecoilMultiplier = 0.7,
		proneRecoilMultiplier = 0.6,
		bloomPerShot = math.rad(0.7),
		maxBloom = math.rad(6),
		bloomReset = 0.3,
		-- Пока пусто: нужен загруженный в Roblox звук, а не случайный чужой ID.
		shotSoundId = "",
		hitSoundId = "",
		reloadSoundId = "",
		reloadFinishSoundId = "",
	},
}

Feel.beretta_arx = Feel.honey_badger

return Feel
