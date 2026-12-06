--!strict
-- Живые настройки viewmodel. Меняются в Play через GunTuner.
local WeaponViewConfig = {
	Offset = Vector3.new(0.4, -0.34, -1.25),
	Rotation = Vector3.new(0, math.rad(4), 0),
	Scale = 0.5,
	AimOffset = Vector3.new(-0.4, 0.3, 0.1),
	AimRotation = Vector3.new(0, -math.rad(4), 0),
}

return WeaponViewConfig
