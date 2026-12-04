--!strict
-- Настройки движения. Все числа здесь — стартовые гипотезы для тюнинга,
-- а не финальные значения. Меняются в одном месте, без правки логики.

local Tuning = {
	-- Горизонтальные скорости, студы/сек
	WalkSpeed = 16,
	SprintSpeed = 23,

	-- Разгон и торможение, студы/сек^2
	GroundAccel = 80,
	GroundFriction = 55,
	AirAccel = 32,
	-- Как быстро гасим скорость выше лимита (после слайда, прыжка со слайда)
	OverSpeedFriction = 22,

	-- Прыжок: начальная скорость вверх, студы/сек
	JumpVelocity = 52,
	-- Сколько времени помним нажатие прыжка до приземления
	JumpBufferTime = 0.15,
	-- Можно прыгнуть чуть после того, как сошёл с края
	CoyoteTime = 0.12,

	-- Защита от гигантского шага при лаге
	MaxStepDt = 1 / 20,
	-- Дальность проверки земли вниз от корня персонажа
	GroundRayLength = 3.5,

	-- Слайд
	SlideSpeed = 32,
	SlideDuration = 0.8,
	SlideFriction = 5,
	SlideSteerAccel = 18,
	SlideMinSpeed = 10,
	SlideEndSpeed = 16,
	SlideCooldown = 0.3,

	-- Камера и ощущение
	ForceFirstPerson = true,
	BaseFov = 70,
	SprintFovAdd = 5,
	SlideFovAdd = 12,
	SlideCameraDrop = 1.2,
	SlideRoll = math.rad(8),
	FovLerp = 8,
	RollLerp = 7,
	DropLerp = 9,
}

return table.freeze(Tuning)
