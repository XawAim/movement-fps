--!strict
-- Ручные анимации viewmodel: перезарядка и осмотр.
-- Ключ: время, смещение, поворот (радианы).

export type Key = { [number]: number | Vector3 }
export type Clip = { duration: number, keys: { Key } }

local WeaponAnimations: { [string]: Clip } = {
	reload = {
		duration = 3.067,
		keys = {
			{ 0.000, Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.000, 0.000) },
			{ 0.180, Vector3.new(0.080, -0.120, 0.080), Vector3.new(-0.120, 0.180, 0.300) },
			{ 0.520, Vector3.new(0.140, -0.300, 0.160), Vector3.new(0.260, -0.120, 0.480) },
			{ 0.900, Vector3.new(0.150, -0.340, 0.180), Vector3.new(0.300, -0.180, 0.520) },
			{ 1.350, Vector3.new(0.120, -0.220, 0.120), Vector3.new(0.180, -0.060, 0.360) },
			{ 1.750, Vector3.new(0.100, -0.160, 0.100), Vector3.new(0.100, 0.000, 0.260) },
			{ 2.250, Vector3.new(0.040, -0.080, 0.040), Vector3.new(-0.040, 0.120, 0.100) },
			{ 2.650, Vector3.new(0.010, -0.020, 0.010), Vector3.new(-0.020, 0.040, 0.030) },
			{ 3.067, Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.000, 0.000) },
		},
	},
	inspect = {
		duration = 2.400,
		keys = {
			{ 0.000, Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.000, 0.000) },
			{ 0.220, Vector3.new(-0.060, -0.100, 0.100), Vector3.new(0.120, 0.350, 0.220) },
			{ 0.620, Vector3.new(-0.120, -0.160, 0.180), Vector3.new(0.180, 0.900, 0.380) },
			{ 1.250, Vector3.new(-0.140, -0.180, 0.200), Vector3.new(0.200, 1.050, 0.420) },
			{ 1.700, Vector3.new(-0.100, -0.120, 0.140), Vector3.new(0.140, 0.700, 0.300) },
			{ 2.050, Vector3.new(-0.030, -0.040, 0.050), Vector3.new(0.030, 0.250, 0.080) },
			{ 2.400, Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.000, 0.000) },
		},
	},
}

return WeaponAnimations
