--!strict
-- Настройки движения. Все числа здесь — стартовые гипотезы для тюнинга,
-- а не финальные значения. Меняются в одном месте, без правки логики.

local Tuning = {
	-- Скорости, студы/сек
	WalkSpeed = 16,
	SprintSpeed = 23,
	TacSprintSpeed = 28,
	CrouchSpeed = 6,

	-- Отклик, студы/сек^2
	GroundAccel = 150,
	GroundFriction = 120,
	AirAccel = 45,
	-- Как быстро гасим скорость выше лимита (после слайда, прыжка со слайда)
	OverSpeedFriction = 30,

	-- Прыжок. 34 — гипотеза: ниже нынешних 46, без «лунного» баунса.
	JumpVelocity = 34,
	JumpBufferTime = 0.15,
	CoyoteTime = 0.12,
	-- Короткая пауза; анти-бхоп держится на свежем нажатии Space, а не на длинном КД.
	JumpCooldown = 0.5,
	-- Серия прыжков: каждый следующий ниже и короче, пока не станет
	-- почти прыжком на месте. Сбрасывается после паузы на земле.
	JumpFalloff = 0.8,
	JumpHorizontalFalloff = 0.75,
	MinJumpVelocityScale = 0.3,
	MinJumpHorizontalScale = 0.12,
	JumpChainResetTime = 1.2,
	MaxStepDt = 1 / 20,
	GroundRayLength = 3.5,

	-- Тактический спринт: после спринта второе нажатие Shift включает его
	-- и держит до остановки/просадки скорости, а не 2.5 секунды.
	TacSprintCooldown = 0.5,
	TacSprintCancelSpeed = 18,

	-- Слайд
	SlideSpeed = 31,
	SlideDuration = 0.55,
	SlideFriction = 14,
	SlideSteerAccel = 12,
	SlideMinSpeed = 18,
	SlideEndSpeed = 14,
	SlideCooldown = 0.25,

	-- Дайв и лежание
	DiveSpeed = 27,
	DiveUpVelocity = 9,
	DiveMinSpeed = 18,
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
