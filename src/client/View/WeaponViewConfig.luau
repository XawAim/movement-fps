--!strict
-- Живые настройки viewmodel. Меняются в Play через GunTuner.
local WeaponViewConfig = {
	Offset = Vector3.new(0.4, -0.34, -1.25),
	Rotation = Vector3.new(0, math.rad(4), 0),
	Scale = 0.55,
	AimOffset = Vector3.new(-0.41, 0.11, 0.1),
	AimRotation = Vector3.new(0, math.rad(-4), 0),
	AimPointBack = 0.2,
	AimPointFine = Vector3.new(0, 0, 0),
	CamoDefault = true,
}

return WeaponViewConfig
