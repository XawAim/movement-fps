--!strict
-- Чистая логика лоадаутов в духе COD: 10 сборок, два ствола, до 5 аттачментов
-- на ствол, перки, метательное/тактическое снаряжение и полевая модификация.
-- Никакого Roblox API: сервер, клиент и тесты используют один и тот же модуль.
--
-- Что можно выбрать, задаёт каталог (Catalog.luau) — он передаётся снаружи.
-- Пока в каталоге только тестовые стволы без аттачментов; перки, снаряжение
-- и полевая модификация — пустые заготовки.

export type WeaponOption = {
	id: string,
	name: string,
	class: string,
}

export type AttachmentDef = {
	name: string,
	slot: string,
	fits: { string },
}

export type NamedDef = {
	name: string,
}

export type Catalog = {
	weapons: { primary: { WeaponOption }, secondary: { WeaponOption } },
	attachments: { [string]: AttachmentDef },
	perks: { [string]: NamedDef },
	lethal: { [string]: NamedDef },
	tactical: { [string]: NamedDef },
	fieldUpgrades: { [string]: NamedDef },
}

export type WeaponSlot = {
	weaponId: string,
	attachments: { string },
}

export type Loadout = {
	version: string,
	name: string,
	primary: WeaponSlot,
	secondary: WeaponSlot,
	perks: { string },
	lethal: string?,
	tactical: string?,
	fieldUpgrade: string?,
}

export type WeaponSlotName = "primary" | "secondary"
export type EquipmentKind = "lethal" | "tactical" | "fieldUpgrade"

local Loadouts = {}

Loadouts.MAX_LOADOUTS = 10
Loadouts.MAX_ATTACHMENTS = 5
Loadouts.MAX_PERKS = 3
Loadouts.MAX_NAME_LENGTH = 24

Loadouts.WEAPON_SLOTS = { "primary", "secondary" } :: { WeaponSlotName }
Loadouts.EQUIPMENT_KINDS = { "lethal", "tactical", "fieldUpgrade" } :: { EquipmentKind }

local function copyList(list: { string }): { string }
	return table.clone(list)
end

function Loadouts.clone(loadout: Loadout): Loadout
	return {
		version = loadout.version,
		name = loadout.name,
		primary = { weaponId = loadout.primary.weaponId, attachments = copyList(loadout.primary.attachments) },
		secondary = { weaponId = loadout.secondary.weaponId, attachments = copyList(loadout.secondary.attachments) },
		perks = copyList(loadout.perks),
		lethal = loadout.lethal,
		tactical = loadout.tactical,
		fieldUpgrade = loadout.fieldUpgrade,
	}
end

function Loadouts.new(name: string, primaryId: string, secondaryId: string, version: string): Loadout
	return {
		version = version,
		name = name,
		primary = { weaponId = primaryId, attachments = {} },
		secondary = { weaponId = secondaryId, attachments = {} },
		perks = {},
	}
end

local function findWeapon(options: { WeaponOption }, weaponId: string): WeaponOption?
	for _, option in options do
		if option.id == weaponId then
			return option
		end
	end
	return nil
end

local function weaponOptions(catalog: Catalog, slot: WeaponSlotName): { WeaponOption }
	return if slot == "primary" then catalog.weapons.primary else catalog.weapons.secondary
end

function Loadouts.weaponName(catalog: Catalog, weaponId: string): string
	local option = findWeapon(catalog.weapons.primary, weaponId) or findWeapon(catalog.weapons.secondary, weaponId)
	return if option then option.name else weaponId
end

function Loadouts.isWeaponAllowed(loadout: Loadout, weaponId: string): boolean
	return loadout.primary.weaponId == weaponId or loadout.secondary.weaponId == weaponId
end

function Loadouts.weaponsOf(loadout: Loadout): { string }
	return { loadout.primary.weaponId, loadout.secondary.weaponId }
end

-- 10 стартовых сборок: основа чередуется между доступными primary, вторичка — первая.
function Loadouts.defaults(catalog: Catalog, count: number, version: string): { Loadout }
	local primaries = catalog.weapons.primary
	local secondaries = catalog.weapons.secondary
	local loadouts: { Loadout } = {}

	if #primaries == 0 or #secondaries == 0 then
		return loadouts
	end

	for index = 1, math.min(count, Loadouts.MAX_LOADOUTS) do
		local primary = primaries[((index - 1) % #primaries) + 1].id
		local secondary = secondaries[((index - 1) % #secondaries) + 1].id
		loadouts[index] = Loadouts.new("Loadout " .. index, primary, secondary, version)
	end

	return loadouts
end

local function isDenseList(list: { [any]: any }, count: number): boolean
	for index = 1, count do
		if list[index] == nil then
			return false
		end
	end
	return true
end

local function validateWeaponSlot(slotName: WeaponSlotName, weaponSlot: any, catalog: Catalog): (boolean, string?)
	if type(weaponSlot) ~= "table" then
		return false, slotName .. " must be a table"
	end

	local weaponId = weaponSlot.weaponId
	if type(weaponId) ~= "string" or weaponId == "" then
		return false, slotName .. ".weaponId must be a non-empty string"
	end

	if not findWeapon(weaponOptions(catalog, slotName), weaponId) then
		return false, string.format("%s weapon '%s' is not available", slotName, weaponId)
	end

	local attachments = weaponSlot.attachments
	if type(attachments) ~= "table" then
		return false, slotName .. ".attachments must be a list"
	end

	local count = 0
	local seenIds: { [string]: boolean } = {}
	local seenSlots: { [string]: boolean } = {}

	for key, attachmentId in attachments do
		if type(key) ~= "number" or key % 1 ~= 0 or key < 1 then
			return false, slotName .. ".attachments must be an array"
		end
		count += 1
		if count > Loadouts.MAX_ATTACHMENTS then
			return false, string.format("%s: no more than %d attachments", slotName, Loadouts.MAX_ATTACHMENTS)
		end
		if type(attachmentId) ~= "string" or attachmentId == "" then
			return false, slotName .. ".attachments entries must be non-empty strings"
		end
		if seenIds[attachmentId] then
			return false, string.format("%s: attachment '%s' is already equipped", slotName, attachmentId)
		end
		seenIds[attachmentId] = true

		local definition = catalog.attachments[attachmentId]
		if not definition then
			return false, string.format("%s: unknown attachment '%s'", slotName, attachmentId)
		end
		if not table.find(definition.fits, weaponId) then
			return false, string.format("attachment '%s' does not fit '%s'", attachmentId, weaponId)
		end
		if seenSlots[definition.slot] then
			return false, string.format("%s: slot '%s' is already used", slotName, definition.slot)
		end
		seenSlots[definition.slot] = true
	end

	if not isDenseList(attachments, count) then
		return false, slotName .. ".attachments must be a dense array"
	end

	return true, nil
end

local function validatePerks(perks: any, catalog: Catalog): (boolean, string?)
	if type(perks) ~= "table" then
		return false, "perks must be a list"
	end

	local count = 0
	local seen: { [string]: boolean } = {}

	for key, perkId in perks do
		if type(key) ~= "number" or key % 1 ~= 0 or key < 1 then
			return false, "perks must be an array"
		end
		count += 1
		if count > Loadouts.MAX_PERKS then
			return false, string.format("no more than %d perks", Loadouts.MAX_PERKS)
		end
		if type(perkId) ~= "string" or catalog.perks[perkId] == nil then
			return false, string.format("unknown perk '%s'", tostring(perkId))
		end
		if seen[perkId] then
			return false, string.format("perk '%s' is already equipped", perkId)
		end
		seen[perkId] = true
	end

	if not isDenseList(perks, count) then
		return false, "perks must be a dense array"
	end

	return true, nil
end

local function equipmentPool(catalog: Catalog, kind: EquipmentKind): { [string]: NamedDef }
	if kind == "lethal" then
		return catalog.lethal
	elseif kind == "tactical" then
		return catalog.tactical
	end
	return catalog.fieldUpgrades
end

function Loadouts.validate(loadout: any, catalog: Catalog): (boolean, string?)
	if type(loadout) ~= "table" then
		return false, "loadout must be a table"
	end
	if type(loadout.version) ~= "string" or loadout.version == "" then
		return false, "loadout.version must be a non-empty string"
	end

	local name = loadout.name
	if type(name) ~= "string" or name == "" or #name > Loadouts.MAX_NAME_LENGTH then
		return false, string.format("loadout.name must be 1..%d characters", Loadouts.MAX_NAME_LENGTH)
	end

	local ok, reason = validateWeaponSlot("primary", loadout.primary, catalog)
	if not ok then
		return false, reason
	end
	ok, reason = validateWeaponSlot("secondary", loadout.secondary, catalog)
	if not ok then
		return false, reason
	end
	ok, reason = validatePerks(loadout.perks, catalog)
	if not ok then
		return false, reason
	end

	for _, kind in Loadouts.EQUIPMENT_KINDS do
		local value = (loadout :: any)[kind]
		if value ~= nil then
			if type(value) ~= "string" or value == "" then
				return false, kind .. " must be a non-empty string"
			end
			if equipmentPool(catalog, kind)[value] == nil then
				return false, string.format("unknown %s '%s'", kind, value)
			end
		end
	end

	return true, nil
end

-- Меняет ствол в слоте. Аттачменты старого ствола сбрасываются: они могли не подходить.
function Loadouts.setWeapon(
	loadout: Loadout,
	slot: WeaponSlotName,
	weaponId: string,
	catalog: Catalog
): (Loadout?, string?)
	local nextLoadout = Loadouts.clone(loadout)
	local target = if slot == "primary" then nextLoadout.primary else nextLoadout.secondary
	target.weaponId = weaponId
	target.attachments = {}

	local ok, reason = Loadouts.validate(nextLoadout, catalog)
	if not ok then
		return nil, reason
	end
	return nextLoadout, nil
end

-- Ставит аттачмент. Другой аттачмент той же категории (slot) заменяется.
function Loadouts.equipAttachment(
	loadout: Loadout,
	slot: WeaponSlotName,
	attachmentId: string,
	catalog: Catalog
): (Loadout?, string?)
	local definition = catalog.attachments[attachmentId]
	if not definition then
		return nil, string.format("unknown attachment '%s'", attachmentId)
	end

	local nextLoadout = Loadouts.clone(loadout)
	local target = if slot == "primary" then nextLoadout.primary else nextLoadout.secondary
	local kept: { string } = {}
	for _, id in target.attachments do
		local existing = catalog.attachments[id]
		if id ~= attachmentId and not (existing and existing.slot == definition.slot) then
			table.insert(kept, id)
		end
	end
	table.insert(kept, attachmentId)
	target.attachments = kept

	local ok, reason = Loadouts.validate(nextLoadout, catalog)
	if not ok then
		return nil, reason
	end
	return nextLoadout, nil
end

function Loadouts.unequipAttachment(
	loadout: Loadout,
	slot: WeaponSlotName,
	attachmentId: string,
	catalog: Catalog
): (Loadout?, string?)
	local nextLoadout = Loadouts.clone(loadout)
	local target = if slot == "primary" then nextLoadout.primary else nextLoadout.secondary
	local kept: { string } = {}
	for _, id in target.attachments do
		if id ~= attachmentId then
			table.insert(kept, id)
		end
	end
	target.attachments = kept

	local ok, reason = Loadouts.validate(nextLoadout, catalog)
	if not ok then
		return nil, reason
	end
	return nextLoadout, nil
end

-- Ставит перк в позицию 1..MAX_PERKS; nil убирает перк с этой позиции.
function Loadouts.setPerk(loadout: Loadout, index: number, perkId: string?, catalog: Catalog): (Loadout?, string?)
	if index % 1 ~= 0 or index < 1 or index > Loadouts.MAX_PERKS then
		return nil, string.format("perk index must be 1..%d", Loadouts.MAX_PERKS)
	end

	local nextLoadout = Loadouts.clone(loadout)
	local perks: { string } = {}
	for position, id in nextLoadout.perks do
		if position ~= index and id ~= perkId then
			table.insert(perks, id)
		end
	end
	if perkId ~= nil then
		table.insert(perks, math.min(index, #perks + 1), perkId)
	end
	nextLoadout.perks = perks

	local ok, reason = Loadouts.validate(nextLoadout, catalog)
	if not ok then
		return nil, reason
	end
	return nextLoadout, nil
end

-- nil очищает ячейку снаряжения.
function Loadouts.setEquipment(
	loadout: Loadout,
	kind: EquipmentKind,
	itemId: string?,
	catalog: Catalog
): (Loadout?, string?)
	local nextLoadout = Loadouts.clone(loadout)
	if kind == "lethal" then
		nextLoadout.lethal = itemId
	elseif kind == "tactical" then
		nextLoadout.tactical = itemId
	else
		nextLoadout.fieldUpgrade = itemId
	end

	local ok, reason = Loadouts.validate(nextLoadout, catalog)
	if not ok then
		return nil, reason
	end
	return nextLoadout, nil
end

return Loadouts
