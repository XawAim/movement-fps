--!strict
-- Точка входа сервера.
-- Пока только проверяет, что сборка жива и общие модули доступны.
-- Реестр сервисов появится, когда будет второй сервис (PLT-03, шаг 2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))

Logger.info("Server", string.format("boot v%s (%s)", Config.Version, Config.Environment))
Logger.info("Server", "ready")
