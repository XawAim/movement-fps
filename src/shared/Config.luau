--!strict
-- Единая точка конфигурации проекта.
-- Игровые числа движения/оружия живут в своих конфиг-модулях;
-- здесь только версия, окружение и межсистемные допущения.

local Config = {
	Version = "0.2.0",
	Environment = "dev" :: "dev" | "prod",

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
		PlayerHealth = 300,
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
	for _, key in { "TeamSize", "ScoreLimit", "DurationSeconds", "RespawnSeconds", "PlayerHealth" } do
		if not isNumber(match[key]) or match[key] <= 0 then
			return false, string.format("Config.Match.%s must be a positive number", key)
		end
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
