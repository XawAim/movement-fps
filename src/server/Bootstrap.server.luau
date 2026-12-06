--!strict
-- Точка входа сервера: валидируем конфиг, поднимаем сервисы в порядке приоритета,
-- создаём remote-слой. Игровые сервисы регистрируются здесь, а не запускаются сами.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ServiceRegistry = require(Shared:WaitForChild("ServiceRegistry"))
local TestGuns = require(Shared:WaitForChild("Weapons"):WaitForChild("TestGuns"))
local MovementGuard = require(script.Parent:WaitForChild("MovementGuard"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))

local Workspace = game:GetService("Workspace")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local gunsFolder = Assets:FindFirstChild("Guns")
if not gunsFolder then
	gunsFolder = Instance.new("Folder")
	gunsFolder.Name = "Guns"
	gunsFolder.Parent = Assets
end

local gunNames: { string } = {}
for _, gun in TestGuns do
	table.insert(gunNames, gun.asset)
	for _, alias in gun.aliases do
		table.insert(gunNames, alias)
	end
end

local movedGuns = 0
for _, candidate in Workspace:GetDescendants() do
	if candidate:IsA("Model") then
		for _, name in gunNames do
			if string.lower(candidate.Name) == string.lower(name) then
				candidate.Parent = gunsFolder
				movedGuns += 1
				print("[GunRegistry] moved " .. candidate.Name)
				break
			end
		end
	end
end
print(string.format("[GunRegistry] ready, %d guns", movedGuns))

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

ServiceRegistry.register({
	name = "MovementGuard",
	priority = 20,
	start = function()
		MovementGuard.start()
	end,
})

ServiceRegistry.register({
	name = "CombatService",
	priority = 30,
	start = function()
		CombatService.start()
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
