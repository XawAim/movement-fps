--!strict
-- Позы viewmodel по оружию. У каждого ствола свой живой конфиг-модуль:
-- GunTuner правит ровно тот, что сейчас в руках, и сохраняет его же.
-- Сейчас в проекте один ствол — Kilo 141.

local WeaponViewConfig = require(script.Parent:WaitForChild("WeaponViewConfig"))

export type ViewConfig = {
	Asset: string,
	DisplayName: string,
	Length: number,
	Scale: number,
	AimScale: number,
	Offset: Vector3,
	Rotation: Vector3,
	AimOffset: Vector3,
	AimRotation: Vector3,
	AimPointBack: number,
	AimPointFine: Vector3,
	CamoDefault: boolean,
	CamoDefaultName: string?,
	Grip: Vector3?,
	GripRotation: Vector3?,
}

local Configs: { [string]: ViewConfig } = {
	kilo_141 = WeaponViewConfig :: any,
}

return Configs
