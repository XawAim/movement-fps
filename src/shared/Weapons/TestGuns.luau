--!strict
-- Реестр тестовых стволов. Модели могут лежать в ReplicatedStorage.Assets
-- или в Workspace: HeldWeapon ищет по имени и алиасам.
-- В сборке остаётся только Honey Badger.

export type TestGun = {
	id: string,
	display: string,
	asset: string,
	aliases: { string },
}

local TestGuns: { TestGun } = {
	{ id = "honey_badger", display = "Honey Badger", asset = "HoneyBadger", aliases = { "HoneyBadger" } },
	{
		id = "beretta_arx",
		display = "Beretta ARX",
		asset = "BerettaARX_UV2",
		aliases = { "ARX", "BerettaARX", "BerettaARX_UV", "BerettaARX_UV2" },
	},
}

return TestGuns
