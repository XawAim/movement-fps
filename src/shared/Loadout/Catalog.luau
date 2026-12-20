--!strict
-- Каталог того, что можно положить в лоадаут.
--
-- Сейчас здесь один ствол — Kilo 141, без аттачментов.
-- Аттачменты, перки, метательное/тактическое снаряжение и полевая модификация
-- намеренно пустые — это заготовки. Аттачменты появятся вместе с полноценным
-- оружием, у которого будут все аттачменты и точки крепления.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Weapons = require(Shared:WaitForChild("Weapons"):WaitForChild("Definitions"))
local TestGuns = require(Shared:WaitForChild("Weapons"):WaitForChild("TestGuns"))
local Loadouts = require(script.Parent:WaitForChild("Loadouts"))

local function displayName(id: string): string
	for _, gun in TestGuns do
		if gun.id == id then
			return gun.display
		end
	end
	return id
end

local function weaponOptions(ids: { string }): { Loadouts.WeaponOption }
	local list: { Loadouts.WeaponOption } = {}
	for _, id in ids do
		local definition = Weapons[id]
		assert(definition, string.format("[Loadout Catalog] unknown weapon '%s'", id))
		table.insert(list, { id = id, name = displayName(id), class = definition.class })
	end
	return table.freeze(list)
end

local Catalog: Loadouts.Catalog = {
	weapons = table.freeze({
		primary = weaponOptions({ "kilo_141" }),
		secondary = weaponOptions({ "kilo_141" }),
	}),
	-- [attachmentId] = { name, slot, fits = { weaponId, ... } } — заполнится позже.
	attachments = table.freeze({}),
	-- [perkId] = { name } — заготовка.
	perks = table.freeze({}),
	-- [itemId] = { name } — заготовки.
	lethal = table.freeze({}),
	tactical = table.freeze({}),
	fieldUpgrades = table.freeze({}),
}

return table.freeze(Catalog)
