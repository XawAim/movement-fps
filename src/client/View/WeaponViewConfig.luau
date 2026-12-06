--!strict
-- Живые настройки viewmodel. Меняются в Play через GunTuner.
local WeaponViewConfig = {
	Offset = Vector3.new(0.49, -0.8, -1.25),
	Rotation = Vector3.new(math.rad(-0.5), math.rad(-190), 0),
	Scale = 1.4,
	AimOffset = Vector3.new(-0.41, 0.11, 0.1),
	AimRotation = Vector3.new(0, math.rad(-179.5), 0),
	AimPointBack = 0.2,
	AimPointFine = Vector3.new(0, -0.045, 0),
	CamoDefault = true,
	-- Руки. ArmBack — сдвиг плеч к прикладу, ArmOffset — точная подстройка.
	ArmBack = 0.7,
	ArmOffset = Vector3.new(0, 0, 0),
	ArmRotation = Vector3.new(0, 0, 0),
	ArmThickness = 0.12,
	ArmLengthScale = 0.8,
}

return WeaponViewConfig
