--!strict
-- Настройки движения. Все числа здесь — стартовые гипотезы для тюнинга,
-- а не финальные значения. Меняются в одном месте, без правки логики.

local Tuning = {
	-- Скорости, студы/сек
	WalkSpeed = 13,
	SprintSpeed = 18,
	TacSprintSpeed = 22,
	CrouchSpeed = 5,

	-- Горизонтальная сила, которая держит скорость на склонах и не даёт
	-- гравитации утаскивать персонажа вниз. Вертикаль остаётся физике.
	GroundVelocityForce = 100000,

	-- Отклик, студы/сек^2
	GroundAccel = 120,
	GroundFriction = 100,
	AirAccel = 38,
	-- Как быстро гасим скорость выше лимита (после слайда, прыжка со слайда)
	OverSpeedFriction = 30,

	-- Прыжок. 34 — гипотеза: ниже нынешних 46, без «лунного» баунса.
	JumpVelocity = 34,
	JumpBufferTime = 0.15,
	CoyoteTime = 0.12,
	-- Короткая пауза; анти-бхоп держится на свежем нажатии Space, а не на длинном КД.
	JumpCooldown = 0.3,
	-- Серия прыжков: режем только высоту, как в BO6. Горизонталь
	-- сохраняется; длина падает из-за меньшего airtime.
	JumpFalloff = 0.95,
	MinJumpVelocityScale = 0.75,
	JumpHorizontalFalloff = 0.95,
	MinJumpHorizontalScale = 0.75,
	JumpChainResetTime = 1.2,
	-- Слайд-прыжок: совсем небольшой занос, чуть выше обычного спринта.
	SlideJumpSpeedBonus = 1.5,
	MaxStepDt = 1 / 20,
	GroundRayLength = 3.5,

	-- Тактический спринт: BO6-подобно, 4 секунды, только вперёд.
	TacSprintDuration = 4,
	TacSprintCooldown = 0.5,
	TacSprintCancelSpeed = 14,

	-- Слайд
	SlideSpeed = 25,
	SlideDuration = 0.55,
	SlideFriction = 14,
	SlideSteerAccel = 12,
	SlideMinSpeed = 15,
	SlideEndSpeed = 11,
	SlideCooldown = 0.25,

	-- Дайв и лежание
	DiveSpeed = 22,
	DiveUpVelocity = 9,
	DiveMinSpeed = 15,
	DiveMinAirTime = 0.12,
	ProneTime = 0.55,
	ProneFriction = 90,

	-- Камера и ощущение
	DefaultThirdPerson = false,
	-- MVP: только первый вид. Третий остаётся dev-инструментом.
	AllowThirdPerson = false,
	ThirdPersonShoulderOffset = 0,
	ThirdPersonMinZoom = 10,
	ThirdPersonMaxZoom = 16,
	FirstPersonZoom = 0.5,
	CrouchCameraDrop = 1.1,
	LandingKickScale = 0,
	LandingKickMax = 0,
	ViewmodelLandingDipScale = 0,
	ViewmodelLandingDipMax = 0,
	CameraImpulseDecay = 9,
	BaseFov = 80,
	SprintFovAdd = 3,
	TacSprintFovAdd = 6,
	SlideFovAdd = 8,
	DiveFovAdd = 5,
	SlideCameraDrop = 1.1,
	ProneCameraDrop = 1.5,
	DiveCameraDrop = 0.6,
	SlideRoll = math.rad(7),
	StrafeRoll = math.rad(2),
	AimFov = 55,
	AimLerp = 12,
	FovLerp = 8,
	RollLerp = 7,
	DropLerp = 9,
}

return table.freeze(Tuning)
