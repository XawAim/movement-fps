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
	upperTorsoMultiplier: number,
	lowerTorsoMultiplier: number,
	armMultiplier: number,
	legMultiplier: number,
	crouchSpreadMultiplier: number,
	proneSpreadMultiplier: number,
	hipMovingSpreadMultiplier: number,
	adsMovingSpreadMultiplier: number,
	adsIncompleteSpreadMultiplier: number,
	landingSpreadMultiplier: number,
	airSpreadMultiplier: number,
	-- Минимальный конус в ADS: чтобы на дистанции это не был лазерган.
	-- Действует всегда, даже в полном прицеле стоя.
	adsBaseSpreadMultiplier: number,
	-- Разброс первого выстрела от бедра: дальше к нему добавляется bloom,
	-- поэтому первые пару выстрелов точнее последующих.
	hipBaseSpreadMultiplier: number,
	-- ADS в воздухе: свой небольшой конус, чтобы прыжок не был лазером,
	-- но и не расползался как стрельба от бедра.
	adsAirSpreadMultiplier: number,
	-- Потолок разброса в ADS: каким бы ни был штраф (прыжок, приземление,
	-- недоприцел, ходьба), конус не выходит за ширину мушки.
	adsMaxSpreadMultiplier: number,
	crouchRecoilMultiplier: number,
	proneRecoilMultiplier: number,
	-- Панель DETAILS: проценты относительно базовой отдачи и флинча.
	-- 100% = ×1.0; эти же поля реально масштабируют отдачу и флинч.
	verticalRecoilPercent: number,
	horizontalRecoilPercent: number,
	hitFlinchPercent: number,
	bloomPerShot: number,
	maxBloom: number,
	bloomReset: number,
	shotSoundId: string,
	hitSoundId: string,
	reloadSoundId: string,
	reloadFinishSoundId: string,
}

local Feel: { [string]: Feel } = {
	kilo_141 = {
		-- Читаемый паттерн: подъём с еле заметной змейкой.
		-- 20 шагов = магазин: половину уводит чуть вправо, половину чуть влево,
		-- поэтому очередь сама возвращается к центру.
		-- В ADS: ~0.08° вбок на выстрел (горизонталь урезана ещё на 25%)
		-- и ~0.1° вверх (вертикаль урезана на 35%). Мушка почти не гуляет.
		-- Для масштаба: 2.4 в yaw давали 0.7° тряски на выстрел — контрить было нельзя.
		recoilPattern = {
			{ pitchDeg = 0.33, yawDeg = 0 },
			{ pitchDeg = 0.31, yawDeg = 0.08 },
			{ pitchDeg = 0.29, yawDeg = 0.15 },
			{ pitchDeg = 0.28, yawDeg = 0.21 },
			{ pitchDeg = 0.27, yawDeg = 0.25 },
			{ pitchDeg = 0.25, yawDeg = 0.26 },
			{ pitchDeg = 0.24, yawDeg = 0.25 },
			{ pitchDeg = 0.23, yawDeg = 0.21 },
			{ pitchDeg = 0.22, yawDeg = 0.15 },
			{ pitchDeg = 0.21, yawDeg = 0.08 },
			{ pitchDeg = 0.2, yawDeg = 0 },
			{ pitchDeg = 0.2, yawDeg = -0.08 },
			{ pitchDeg = 0.19, yawDeg = -0.15 },
			{ pitchDeg = 0.18, yawDeg = -0.21 },
			{ pitchDeg = 0.17, yawDeg = -0.25 },
			{ pitchDeg = 0.16, yawDeg = -0.26 },
			{ pitchDeg = 0.16, yawDeg = -0.25 },
			{ pitchDeg = 0.14, yawDeg = -0.21 },
			{ pitchDeg = 0.14, yawDeg = -0.15 },
			{ pitchDeg = 0.13, yawDeg = -0.08 },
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
		-- Зоны тела: база (damage) — верхний торс. Голова задаётся
		-- headshotMultiplier в Definitions у каждого ствола.
		-- Базовая метрика: всё 1, кроме ног 0.85 и головы 1.35
		-- (голова задаётся headshotMultiplier в Definitions). Крутить
		-- под конкретное оружие нужно отдельными Feel, а не здесь.
		upperTorsoMultiplier = 1.0,
		lowerTorsoMultiplier = 1.0,
		armMultiplier = 1.0,
		legMultiplier = 0.85,
		crouchSpreadMultiplier = 0.7,
		proneSpreadMultiplier = 0.6,
		hipMovingSpreadMultiplier = 1.45,
		adsMovingSpreadMultiplier = 0.18,
		adsIncompleteSpreadMultiplier = 0.9,
		-- 0.25 от базового разброса = 1.25° для первого выстрела от бедра.
		hipBaseSpreadMultiplier = 0.25,
		landingSpreadMultiplier = 1.25,
		airSpreadMultiplier = 1.6,
		-- 0.03 от базового разброса = 0.15°: на 100 студах это ~0.26 студа,
		-- то есть почти точка, но уже не идеальный лазер.
		adsBaseSpreadMultiplier = 0.03,
		-- 0.06 = 0.3°: в прыжке в ADS — совсем чуть-чуть шире, в ширину мушки.
		adsAirSpreadMultiplier = 0.06,
		-- 0.25 = 1.25° максимум: мушка на экране ~1.8–3.6°, конус не шире неё.
		adsMaxSpreadMultiplier = 0.25,
		crouchRecoilMultiplier = 0.7,
		proneRecoilMultiplier = 0.6,
		verticalRecoilPercent = 100,
		horizontalRecoilPercent = 100,
		hitFlinchPercent = 100,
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

return Feel
