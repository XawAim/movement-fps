--!strict
-- Единая точка конфигурации проекта.
-- Игровые числа движения/оружия живут в своих конфиг-модулях;
-- здесь только версия, окружение и межсистемные допущения.

local Config = {
	Version = "0.2.0",
	Environment = "dev" :: "dev" | "prod",

	-- Dev-инструменты: панельки, FPS, тюнеры, кнопки оружия, dev-полигон.
	-- Поставь false, чтобы убрать их перед показом игры кому-то ещё.
	-- (Environment на них больше не влияет — это отдельный переключатель.)
	ShowDevTools = true,

	-- [P] Гипотезы для G0. Меняются только решением обоих владельцев.
	Network = {
		SnapshotHz = 20,
		DesignRttMs = 120,
		MaxRttMs = 250,
		MovementRatePerSecond = 20,
		ShotRatePerSecond = 20,
		RemoteBurst = 30,
		MaxPositionErrorStuds = 3,
		CorrectionSmoothSeconds = 0.2,
		MovementKickViolations = 12,
		MovementViolationWindowSeconds = 10,
	},

	Match = {
		TeamSize = 4,
		ScoreLimit = 50,
		DurationSeconds = 600,
		RespawnSeconds = 3,
		PlayerHealth = 100,
		-- Средний TTK, от которого считаются статы оружия.
		TargetTtkSeconds = 0.5,
		-- Базовый реген: 10 HP/с (10% от 100 HP) после 5 секунд без урона.
		HealthRegenPerSecond = 10,
		HealthRegenDelaySeconds = 5,
		-- Стимулятор: применение за 1.8 с, затем разово восстанавливает 60% HP,
		-- обновляет запас такспринта и даёт +15% скорости на 4 секунды.
		StimUseSeconds = 1.8,
		StimHealFraction = 0.6,
		StimSpeedMultiplier = 1.15,
		StimSpeedSeconds = 4,
		-- TDM: матч стартует, когда есть хотя бы по одному игроку в командах.
		MinPlayersToStart = 2,
		LobbySeconds = 5,
		EndDelaySeconds = 8,
		SpawnProtectionSeconds = 2.5,
		ForfeitSeconds = 8,
		-- Карта TDM: "arena" (основная) или "test_grounds" (COMBAT-секция полигона).
		MapId = "arena",
	},

	-- [P] PC + gamepad; mobile выключен для MVP.
	Input = {
		Gamepad = true,
		Mobile = false,
	},
}

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Config.validate(): (boolean, string?)
	if type(Config.Version) ~= "string" or Config.Version == "" then
		return false, "Config.Version must be a non-empty string"
	end
	if Config.Environment ~= "dev" and Config.Environment ~= "prod" then
		return false, "Config.Environment must be 'dev' or 'prod'"
	end
	if type(Config.ShowDevTools) ~= "boolean" then
		return false, "Config.ShowDevTools must be boolean"
	end
	if not Config.Network then
		return false, "Config.Network is missing"
	end

	local network = Config.Network
	for _, key in
		{
			"SnapshotHz",
			"DesignRttMs",
			"MaxRttMs",
			"MovementRatePerSecond",
			"ShotRatePerSecond",
			"MaxPositionErrorStuds",
			"CorrectionSmoothSeconds",
			"MovementKickViolations",
			"MovementViolationWindowSeconds",
		}
	do
		if not isNumber(network[key]) or network[key] <= 0 then
			return false, string.format("Config.Network.%s must be a positive number", key)
		end
	end
	if network.DesignRttMs > network.MaxRttMs then
		return false, "Config.Network.DesignRttMs must be <= MaxRttMs"
	end

	local match = Config.Match
	if not match then
		return false, "Config.Match is missing"
	end
	for _, key in
		{
			"TeamSize",
			"ScoreLimit",
			"DurationSeconds",
			"RespawnSeconds",
			"PlayerHealth",
			"TargetTtkSeconds",
			"HealthRegenPerSecond",
			"HealthRegenDelaySeconds",
			"StimUseSeconds",
			"StimHealFraction",
			"StimSpeedMultiplier",
			"StimSpeedSeconds",
			"MinPlayersToStart",
			"LobbySeconds",
			"EndDelaySeconds",
			"SpawnProtectionSeconds",
			"ForfeitSeconds",
		}
	do
		if not isNumber(match[key]) or match[key] <= 0 then
			return false, string.format("Config.Match.%s must be a positive number", key)
		end
	end
	if type(match.MapId) ~= "string" or match.MapId == "" then
		return false, "Config.Match.MapId must be a non-empty string"
	end

	if type(Config.Input.Gamepad) ~= "boolean" or type(Config.Input.Mobile) ~= "boolean" then
		return false, "Config.Input flags must be boolean"
	end

	return true, nil
end

function Config.freeze()
	table.freeze(Config.Network)
	table.freeze(Config.Match)
	table.freeze(Config.Input)
	table.freeze(Config)
end

Config.freeze()

return Config
