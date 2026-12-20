--!strict
-- Настройки движения. Все числа здесь — стартовые гипотезы для тюнинга,
-- а не финальные значения. Меняются в одном месте, без правки логики.
--
-- Ориентир — BO6-lite: спринт/слайд/дайв в любую сторону, такспринт только
-- вперёд, slide-jump сохраняет моментум, мантл без ассистов.

local Tuning = {
	-- Скорости, студы/сек. 1 студ = 0.28 м.
	WalkSpeed = 15, -- 4.2 м/с
	SprintSpeed = 22, -- 6.16 м/с
	TacSprintSpeed = 27, -- 7.56 м/с
	CrouchSpeed = 6, -- 1.68 м/с
	ProneSpeed = 3, -- 0.84 м/с
	-- ADS режет мобильность, но не превращает бойца в статую.
	AdsWalkSpeed = 9.5,
	AdsCrouchSpeed = 4.5,

	-- Отклик, студы/сек^2. Земля резкая, как в COD.
	GroundAccel = 170,
	GroundFriction = 90,
	-- Стоимость резкой смены направления: скорость и разгон режутся.
	TurnSpeedLoss = 0.35,
	TurnAccelLoss = 0.6,
	TurnSlowDecay = 3.0,
	AirAccel = 70,
	-- Как быстро гасим скорость выше лимита (после слайда, прыжка со слайда).
	OverSpeedFriction = 32,

	-- Прыжок. Гравитация на подъёме ниже: высота та же, но набирается
	-- заметно медленнее, без мгновенного «подброса» камеры.
	JumpVelocity = 22,
	AirGravityScale = 0.34,
	-- На спуске падаем быстрее: прыжок короткий, без «парашюта».
	FallGravityScale = 0.74,
	JumpBufferTime = 0.1,
	CoyoteTime = 0.15,
	-- Серия прыжков слабеет в первую очередь по горизонтали: на дне фатиги
	-- высота почти обычная (~90%), но прыжок летит медленно и коротко.
	-- Сбрасывается только слайдом.
	JumpCooldown = 0.3,
	JumpCooldownStep = 0.07,
	MaxJumpCooldown = 0.66,
	JumpFalloff = 0.98,
	MinJumpVelocityScale = 0.95,
	-- Длина падает сильнее высоты: на дне фатиги скорость ~65% от старта.
	JumpHorizontalFalloff = 0.9,
	MinJumpHorizontalScale = 0.65,
	MaxStepDt = 1 / 30,
	GroundRayLength = 4,

	-- Тактический спринт: 4.5 секунды, только вперёд, перезаряжается на бегу.
	TacSprintDuration = 4.5,
	TacSprintRecharge = 0.2,
	TacSprintCancelSpeed = 18,

	-- Слайд. Из такспринта длиннее и быстрее, чем из обычного спринта.
	SlideSpeed = 30,
	SprintSlideSpeed = 24,
	SlideDuration = 0.45,
	TacSlideDuration = 0.7,
	SlideFriction = 10,
	SlideSteerAccel = 14,
	SlideSlopeAccel = 55,
	SlideMinSpeed = 16,
	SlideEndSpeed = 16,
	-- Слайд на уставших ногах: нужен, чтобы сбросить фатигу, не разгоняясь
	-- обратно до спринта. Стартует без буста и мягче заканчивается.
	SlideFatigueMinSpeed = 10,
	SlideFatigueEndSpeed = 9,
	SlideCooldown = 0.3,

	-- Дайв и лежание
	DiveSpeed = 26,
	DiveUpVelocity = 32,
	DiveGravityScale = 0.62,
	DiveMinSpeed = 16,
	DiveMinAirTime = 0.12,
	DiveCooldown = 1.0,
	DiveLandingKick = 1.8,
	DiveProneLock = 0.6,
	-- После дайва вставание и выход в любом направлении замедлены.
	DiveGetUpTime = 0.45,
	DiveGetUpSpeedMultiplier = 0.5,
	ProneTime = 0.3,
	ProneFriction = 140,

	-- Мантл: подъём на уступ без отдельной кнопки.
	MantleReach = 2.8,
	MantleMinHeight = 1.6,
	MantleMaxHeight = 5.5,
	MantleMinDuration = 0.2,
	MantleMaxDuration = 0.38,
	MantleCooldown = 0.25,
	MantleForwardBoost = 0.85,
	MantleClearance = 4,

	-- Камера и ощущение
	DefaultThirdPerson = true,
	-- V переключает первый/третий вид.
	AllowThirdPerson = true,
	ThirdPersonShoulderOffset = 0,
	ThirdPersonMinZoom = 10,
	ThirdPersonMaxZoom = 16,
	FirstPersonZoom = 0.5,
	-- В первом лице персонаж скрывается локально (прозрачность), а не
	-- смещением камеры: смещение по Z дёргает вид при развороте тела.
	CrouchCameraDrop = 1.2,
	LandingKickScale = 0.012,
	LandingKickMax = 2.8,
	ViewmodelLandingDipScale = 0.0018,
	ViewmodelLandingDipMax = 0.022,
	ViewmodelJumpKick = 0.03,
	ViewmodelJumpKickRecovery = 10,
	ViewmodelJumpKickSmoothing = 12,
	CameraImpulseDecay = 11,
	BaseFov = 82,
	SprintFovAdd = 5,
	TacSprintFovAdd = 9,
	SlideFovAdd = 12,
	DiveFovAdd = 10,
	MantleFovAdd = 4,
	AirFovAdd = 2,
	SlideCameraDrop = 1.4,
	ProneCameraDrop = 1.8,
	DiveCameraDrop = 1.1,
	SlideRoll = math.rad(9),
	StrafeRoll = math.rad(4),
	StrafeCameraShift = 0.15,
	-- Сглаживание наклона viewmodel при стрейфе.
	ViewmodelStrafeLerp = 5.5,
	ViewmodelStrafeRoll = 0.06,
	ViewmodelStrafePosition = 0.012,
	ViewmodelWalkSwayRoll = 0.018,
	ViewmodelWalkSwayPosition = 0.007,
	-- Пружина look-свея: мягче вход, но без резинового лага.
	ViewmodelSwayStiffness = 140,
	ViewmodelSwayDamping = 18,
	AimFov = 55,
	-- 95% вскидки за ~0.29 с (ARX ADS).
	AimLerp = 10.34,
	DefaultAdsTime = 0.29,
	-- Жёсткое приземление временно замедляет вскидку.
	HardLandingSpeed = 22,
	HardLandingAdsTimeMultiplier = 1.8,
	HardLandingPenaltyTime = 1.0,
	HardLandingSlowTime = 0.25,
	HardLandingSlowMultiplier = 0.65,
	FovLerp = 12,
	RollLerp = 8,
	DropLerp = 10,

	-- === Третье лицо: процедурные анимации визуала ===
	AnimPoseRate = 10,
	AnimTiltRate = 16,
	AnimAirRate = 10,
	AnimLandDecay = 9,
	AnimPhasePerStud = 0.5,
	AnimBobPerSpeed = 0.0065,
	AnimSwayRoll = math.rad(3.2),
	AnimYawSway = math.rad(4),
	AnimLeanPerSpeed = 0.007,
	AnimSprintLean = math.rad(5),
	AnimAirPitchPerVy = 0.0065,
	AnimAirPitchMax = math.rad(11),
	AnimStrafeRoll = math.rad(9),
	AnimCrouchDrop = 0.65,
	AnimCrouchLean = math.rad(8),
	AnimSlideDrop = 0.8,
	AnimSlideLean = math.rad(30),
	AnimDiveDrop = 0.9,
	AnimDivePitch = math.rad(58),
	AnimProneDrop = 2.2,
	AnimPronePitch = math.rad(80),
	AnimMantleDrop = 0.2,
	AnimMantlePitch = math.rad(14),
	AnimLandDrop = 0.38,
	AnimLandPitch = math.rad(8),
	AnimIdleBreath = 0.025,
	AnimIdleBreathSpeed = 1.8,
	AnimIdleTilt = math.rad(0.8),
}

return table.freeze(Tuning)
