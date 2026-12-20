--!strict
-- Точка входа клиента.
-- Пока проверяет сборку и запускает движение.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))

local Controller = require(script.Parent.Movement.Controller)
local MovementReplication = require(script.Parent.Movement.MovementReplication)
local ThirdPersonAnimator = require(script.Parent.Character.ThirdPersonAnimator)
local FpsCounter = require(script.Parent.Debug.FpsCounter)
local FovChanger = require(script.Parent.Debug.FovChanger)
local MapCatalogUi = require(script.Parent.Debug.MapCatalogUi)
local LoadoutClient = require(script.Parent.Loadout.LoadoutClient)
local WeaponController = require(script.Parent.Combat.WeaponController)
local StimController = require(script.Parent.Combat.StimController)
local ThrowingKnifeController = require(script.Parent.Combat.ThrowingKnifeController)
local DamageFeedback = require(script.Parent.Combat.DamageFeedback)
local TracerFx = require(script.Parent.Combat.TracerFx)
local MatchHud = require(script.Parent.UI.MatchHud)
local MatchEndScreen = require(script.Parent.UI.MatchEndScreen)
local Lobby = require(script.Parent.UI.Lobby)
local LoadoutMenu = require(script.Parent.UI.LoadoutMenu)
local Scoreboard = require(script.Parent.UI.Scoreboard)
local KillFeed = require(script.Parent.UI.KillFeed)

local configOk, configError = Config.validate()
assert(configOk, "[Config] " .. tostring(configError))

Logger.info("Client", string.format("boot v%s (%s)", Config.Version, Config.Environment))

Controller.start()
MovementReplication.start()
ThirdPersonAnimator.start()
-- Dev-панели (FPS, FOV, каталог карт) — показываем, пока включены dev-инструменты.
if Config.ShowDevTools then
	FpsCounter.start()
	FovChanger.start()
	MapCatalogUi.start()
end
LoadoutClient.start()
WeaponController.start()
LoadoutMenu.start()
StimController.start()
ThrowingKnifeController.start()
DamageFeedback.start()
TracerFx.start()
MatchHud.start()
MatchEndScreen.start()
Lobby.start()
Scoreboard.start()
KillFeed.start()

Logger.info("Client", "ready")
