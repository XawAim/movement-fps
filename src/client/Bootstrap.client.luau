--!strict
-- Точка входа клиента.
-- Пока только проверяет, что клиент получает общие модули.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))

Logger.info("Client", string.format("boot v%s (%s)", Config.Version, Config.Environment))
Logger.info("Client", "ready")
