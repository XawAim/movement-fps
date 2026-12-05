--!strict
-- Точка входа сервера: валидируем конфиг, поднимаем сервисы в порядке приоритета,
-- создаём remote-слой. Игровые сервисы регистрируются здесь, а не запускаются сами.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ServiceRegistry = require(Shared:WaitForChild("ServiceRegistry"))

local configOk, configError = Config.validate()
assert(configOk, "[Config] " .. tostring(configError))

Logger.info("Server", string.format("boot v%s (%s)", Config.Version, Config.Environment))

ServiceRegistry.register({
	name = "Remotes",
	priority = 10,
	start = function()
		Remotes.startServer()
	end,
})

local context = {
	Config = Config,
	Logger = Logger,
	Remotes = Remotes,
}

ServiceRegistry.initAll(context)
ServiceRegistry.startAll(context)

Logger.info("Server", "ready")
