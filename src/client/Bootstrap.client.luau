--!strict
-- Точка входа клиента.
-- Пока проверяет сборку и запускает движение.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))

local Controller = require(script.Parent.Movement.Controller)
local MovementReplication = require(script.Parent.Movement.MovementReplication)
local FpsCounter = require(script.Parent.Debug.FpsCounter)
local FovChanger = require(script.Parent.Debug.FovChanger)
local WeaponController = require(script.Parent.Combat.WeaponController)
local DamageFeedback = require(script.Parent.Combat.DamageFeedback)
local TracerFx = require(script.Parent.Combat.TracerFx)

local configOk, configError = Config.validate()
assert(configOk, "[Config] " .. tostring(configError))

Logger.info("Client", string.format("boot v%s (%s)", Config.Version, Config.Environment))

Controller.start()
MovementReplication.start()
FpsCounter.start()
FovChanger.start()
WeaponController.start()
DamageFeedback.start()
TracerFx.start()

Logger.info("Client", "ready")
