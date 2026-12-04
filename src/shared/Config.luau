--!strict
-- Единая точка конфигурации проекта.
-- Игровые числа (урон, скорости, кулдауны) сюда НЕ добавляются:
-- для них будут отдельные модули в Config/.

local Config = {
	Version = "0.1.0",
	Environment = "dev" :: "dev" | "prod",
}

return table.freeze(Config)
