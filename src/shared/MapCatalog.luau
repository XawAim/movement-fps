--!strict
-- Каталог TDM-карт. Только данные: id, границы, спавны и бюджет укрытий.
-- Геометрию строят серверные скрипты (TestArena / TdmArena), а MatchService
-- берёт отсюда точки спавна и центр карты.

-- Версия контракта MapMetadata. Тест сверяет её с Contracts.VERSION.
local MAP_VERSION = "1.0.0"

local MapCatalog = {}

-- Арена стоит отдельно от тестового полигона, чтобы карты не пересекались.
MapCatalog.arenaOrigin = { x = 2048, y = 0, z = 0 }

local maps: { [string]: any } = {}

maps.arena = {
	version = MAP_VERSION,
	id = "arena",
	displayName = "Arena",
	description = "Зеркальная TDM-арена: центр, боковые платформы и рампы.",
	-- Зеркальная арена: два одинаковых спавна напротив друг друга,
	-- центральное укрытие и высокие платформы с рампами по бокам.
	bounds = {
		min = { x = 1968, y = 0, z = -130 },
		max = { x = 2128, y = 20, z = 130 },
	},
	spawns = {
		{ team = "A", point = { x = 2048, y = 0.7, z = -108 } },
		{ team = "B", point = { x = 2048, y = 0.7, z = 108 } },
	},
	objectives = {},
	minTeamSize = 1,
	maxTeamSize = 4,
	coverCount = 21,
}

maps.test_grounds = {
	version = MAP_VERSION,
	id = "test_grounds",
	displayName = "Test Grounds",
	description = "COMBAT-секция полигона: укрытия, мишени и тест TDM.",
	-- COMBAT-секция тестового полигона: используется, когда MapId = "test_grounds".
	bounds = {
		min = { x = -64, y = 0, z = 46 },
		max = { x = 64, y = 20, z = 300 },
	},
	spawns = {
		{ team = "A", point = { x = 0, y = 0.7, z = 90 } },
		{ team = "B", point = { x = 0, y = 0.7, z = 250 } },
	},
	objectives = {},
	minTeamSize = 1,
	maxTeamSize = 4,
	coverCount = 3,
}

function MapCatalog.get(id: string): any
	return maps[id]
end

function MapCatalog.all(): { [string]: any }
	return maps
end

return MapCatalog
