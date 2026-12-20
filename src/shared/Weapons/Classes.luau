--!strict
-- Справочник классов оружия. Чистые данные без Roblox API: клиент, сервер и тесты
-- используют один список. Здесь только классификация, без характеристик стволов.
--
-- Решение по ближнему бою (слот и контракт) ещё не принято: у melee нет слотов,
-- и он не может быть описан через WeaponDefinition (контракт требует патроны,
-- rpm и т.п.). Это место для решения владельцев, а не для догадки.

export type WeaponKind = "firearm" | "melee"
export type WeaponSlot = "primary" | "secondary"

export type WeaponClass = {
	id: string,
	name: string,
	kind: WeaponKind,
	slots: { WeaponSlot },
}

local Classes: { WeaponClass } = {
	{ id = "ar", name = "Assault Rifle", kind = "firearm", slots = { "primary" } },
	{ id = "smg", name = "SMG", kind = "firearm", slots = { "primary" } },
	{ id = "shotgun", name = "Shotgun", kind = "firearm", slots = { "primary" } },
	{ id = "sniper", name = "Sniper Rifle", kind = "firearm", slots = { "primary" } },
	{ id = "lmg", name = "LMG", kind = "firearm", slots = { "primary" } },
	{ id = "infantry_rifle", name = "Infantry Rifle", kind = "firearm", slots = { "primary" } },
	{ id = "pistol", name = "Pistol", kind = "firearm", slots = { "secondary" } },
	{ id = "melee", name = "Melee", kind = "melee", slots = {} },
}

for _, weaponClass in Classes do
	table.freeze(weaponClass.slots)
	table.freeze(weaponClass)
end
table.freeze(Classes)

local byId: { [string]: WeaponClass } = {}
for _, weaponClass in Classes do
	assert(byId[weaponClass.id] == nil, string.format("duplicate weapon class '%s'", weaponClass.id))
	byId[weaponClass.id] = weaponClass
end
table.freeze(byId)

local Module: any = {}

-- Все классы в порядке отображения.
Module.list = Classes

-- nil, если класса нет в справочнике.
function Module.get(id: string): WeaponClass?
	return byId[id]
end

function Module.isKnown(id: string): boolean
	return byId[id] ~= nil
end

-- Классы, которым разрешён указанный слот лоадаута, в порядке справочника.
function Module.forSlot(slot: WeaponSlot): { WeaponClass }
	local result: { WeaponClass } = {}
	for _, weaponClass in Classes do
		if table.find(weaponClass.slots, slot) then
			table.insert(result, weaponClass)
		end
	end
	return table.freeze(result)
end

-- Проверяет, что definition.class есть в справочнике и допускает WeaponDefinition.
function Module.validateDefinition(definition: any): (boolean, string?)
	if type(definition) ~= "table" or type(definition.class) ~= "string" then
		return false, "WeaponDefinition.class must be a non-empty string"
	end
	local weaponClass = byId[definition.class]
	if weaponClass == nil then
		return false, string.format("unknown weapon class '%s'", definition.class)
	end
	if weaponClass.kind ~= "firearm" then
		return false, string.format("weapon class '%s' cannot use WeaponDefinition", definition.class)
	end
	return true, nil
end

return table.freeze(Module)
