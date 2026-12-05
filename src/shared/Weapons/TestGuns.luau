--!strict
-- Реестр тестовых стволов. Модели могут лежать в ReplicatedStorage.Assets
-- или в Workspace: HeldWeapon ищет по имени и алиасам.

export type TestGun = {
	id: string,
	display: string,
	asset: string,
	aliases: { string },
}

local TestGuns: { TestGun } = {
	{ id = "honey_badger", display = "Honey Badger", asset = "HoneyBadger", aliases = { "HoneyBadger" } },
	{ id = "m4", display = "M4", asset = "colt-m4", aliases = { "M4", "colt-m4", "Colt M4" } },
	{
		id = "mp5",
		display = "MP5",
		asset = "heckler-koch-mp5",
		aliases = { "MP5", "heckler-koch-mp5", "Lachmann Sub" },
	},
	{
		id = "mp7",
		display = "MP7",
		asset = "heckler-koch-mp7",
		aliases = { "MP7", "heckler-koch-mp7", "VEL 46" },
	},
	{ id = "p90", display = "P90", asset = "fn-p90", aliases = { "P90", "fn-p90", "PDSW 528" } },
	{
		id = "aug",
		display = "AUG",
		asset = "steyr-aug-armee-universal-gewehr",
		aliases = { "AUG", "STB 556", "steyr-aug-armee-universal-gewehr" },
	},
	{ id = "m14", display = "M14", asset = "m14", aliases = { "M14", "SO-14", "m14" } },
	{
		id = "minimi",
		display = "Minimi",
		asset = "fn-minimi",
		aliases = { "Minimi", "Bruen Mk9", "fn-minimi" },
	},
	{
		id = "bizon",
		display = "Bizon",
		asset = "pp-19-bizon",
		aliases = { "Bizon", "PP-19 Bizon", "pp-19-bizon" },
	},
	{
		id = "rm277",
		display = "RM277",
		asset = "rm277",
		aliases = { "RM277", "Cronen Squall", "rm277" },
	},
	{
		id = "arx160",
		display = "ARX160",
		asset = "beretta-arx160",
		aliases = { "ARX160", "SOA Subverter", "beretta-arx160" },
	},
}

return TestGuns
