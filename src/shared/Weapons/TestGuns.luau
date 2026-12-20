--!strict
-- Реестр тестовых стволов. Модели могут лежать в ReplicatedStorage.Assets
-- или в Workspace: HeldWeapon ищет по имени и алиасам.
-- Основной ствол сейчас — Kilo 141.

export type TestGun = {
	id: string,
	display: string,
	asset: string,
	aliases: { string },
}

local TestGuns: { TestGun } = {
	{ id = "kilo_141", display = "Kilo 141", asset = "Kilo141", aliases = { "Kilo", "Kilo141" } },
}

return TestGuns
