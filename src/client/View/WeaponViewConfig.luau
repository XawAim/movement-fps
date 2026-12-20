--!strict
-- Живые настройки viewmodel для Kilo 141. Меняются в Play через GunTuner.
-- Панель сама печатает GUNTUNER-строку, а tools/tuner/tuner_save.py ловит её
-- в логе Studio и записывает сюда же — значения больше не теряются между Play.
--
-- Исходные значения взяты из конфига ARX (та же посадка АР): это стартовая
-- точка. Точную позу/прицел для Kilo подгони в Play через GunTuner.
--
-- ADS в режиме LINE (мушка и целик нашлись в модели) считается по линии
-- целик → мушка, поэтому работают только:
--   AimPointBack — глубина, на которой стоит целик;
--   AimPointFine — сдвиг всей линии прицела; x+ двигает мушку вправо, y+ вверх.
-- AimOffset/AimRotation действуют в режимах PIVOT и BLOCK.
local WeaponViewConfig = {
	Asset = "Kilo141",
	DisplayName = "KILO 141",
	Length = 1.9,
	-- Идеальная посадка под запечённые руки: рукоять в точке WeaponSocket из Blender-превью
	Offset = Vector3.new(-0.2588, -0.4046, -1.5882),
	Rotation = Vector3.new(math.rad(3), 0, 0),
	Scale = 0.85,
	-- Отдельный масштаб оружия в ADS. При переходе HIP <-> ADS модель плавно
	-- интерполируется между Scale и AimScale.
	AimScale = 1.05,
	AimOffset = Vector3.new(0.487, 0.215, 0.1),
	AimRotation = Vector3.new(math.rad(-7), math.rad(-346.899), math.rad(5)),
	AimPointBack = 0.2,
	-- x+ двигает мушку вправо; подгоняется в Play и сохраняется автоматически.
	AimPointFine = Vector3.new(0, -0.045, 0),
	CamoDefault = true,
	-- Какой камо включён на старте. Остальные — по B.
	CamoDefaultName = "GoldBlack",
	-- Руки из Assets.FPArms: правая кисть держит ствол в точке Grip.
	Grip = Vector3.new(0.26, -0.5, -0.7),
	GripRotation = Vector3.new(0, 0, 0),
}

return WeaponViewConfig
