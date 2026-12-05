--!strict
-- Точка входа клиента.
-- Пока проверяет сборку и запускает движение.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))

local Controller = require(script.Parent.Movement.Controller)

local configOk, configError = Config.validate()
assert(configOk, "[Config] " .. tostring(configError))

Logger.info("Client", string.format("boot v%s (%s)", Config.Version, Config.Environment))

Controller.start()

Logger.info("Client", "ready")
