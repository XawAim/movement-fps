--!strict
-- Тестовые боты-болванчики для TDM: noob-ассет, команда напротив игрока,
-- просто ходят по арене случайными точками. Стрелять не умеют.
-- Урон им наносит CombatService через атрибуты TargetHealth/TargetDown.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BotConfig = require(Shared:WaitForChild("BotConfig"))
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))
local MapCatalog = require(Shared:WaitForChild("MapCatalog"))
local MatchService = require(script.Parent:WaitForChild("MatchService"))

local NOOB_ASSET_ID = 4446576906

type Side = "A" | "B"

type Bot = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	side: Side,
	target: Vector3?,
	nextChooseAt: number,
	lastPos: Vector3,
	lastCheckAt: number,
}

local BotService = {}
local started = false
local bots: { Bot } = {}
local botSide: Side = "B"
local botsFolder: Folder
local template: Model?
local rng = Random.new()

local function teamForSide(side: Side): Team?
	local name = if side == "A" then "ALPHA" else "BRAVO"
	local team = Teams:FindFirstChild(name)
	return if team and team:IsA("Team") then team else nil
end

local function sideOfPlayer(player: Player): Side?
	if player.Team == teamForSide("A") then
		return "A"
	end
	if player.Team == teamForSide("B") then
		return "B"
	end
	return nil
end

local function desiredSide(): Side
	for _, player in Players:GetPlayers() do
		local side = sideOfPlayer(player)
		if side then
			return if side == "A" then "B" else "A"
		end
	end
	return "B"
end

-- ------------------------------------------------------------
-- Noob-ассет: точный NPC из InsertService, иначе R6-нуб через
-- HumanoidDescription. Клон модели отдаём в арену.
-- ------------------------------------------------------------
local function loadNoobTemplate(): Model?
	local ok, loaded = pcall(function()
		return game:GetService("InsertService"):LoadAsset(NOOB_ASSET_ID)
	end)
	if ok and loaded then
		local found: Model? = nil
		for _, descendant in loaded:GetDescendants() do
			if descendant:IsA("Model") and descendant:FindFirstChildOfClass("Humanoid") then
				found = descendant
				break
			end
		end
		if not found and loaded:FindFirstChildOfClass("Humanoid") then
			found = loaded
		end
		if found then
			for _, descendant in found:GetDescendants() do
				if descendant:IsA("Script") or descendant:IsA("LocalScript") then
					descendant:Destroy()
				end
			end
			Logger.info("BotService", "noob asset loaded")
			return found
		end
		loaded:Destroy()
	end

	local description = Instance.new("HumanoidDescription")
	description.HeadColor = Color3.fromRGB(255, 216, 0)
	description.TorsoColor = Color3.fromRGB(0, 85, 255)
	description.LeftArmColor = Color3.fromRGB(255, 216, 0)
	description.RightArmColor = Color3.fromRGB(255, 216, 0)
	description.LeftLegColor = Color3.fromRGB(0, 170, 90)
	description.RightLegColor = Color3.fromRGB(0, 170, 90)
	description.Shirt = 0
	description.Pants = 0

	local fallbackOk, avatar = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	end)
	if fallbackOk and avatar then
		Logger.warn("BotService", "using generated R6 noob fallback")
		return avatar
	end

	Logger.warn("BotService", "could not create noob template: " .. tostring(avatar))
	return nil
end

local function currentMap(): any
	local mapId = Workspace:GetAttribute("TdmMapId")
	if type(mapId) ~= "string" or mapId == "" then
		mapId = Config.Match.MapId
	end
	return MapCatalog.get(mapId) or MapCatalog.get("arena")
end

local function spawnCFrame(side: Side): CFrame
	local map = currentMap()
	local point = { x = 2048, y = 0.7, z = 0 }
	if map then
		for _, entry in map.spawns do
			if entry.team == side then
				point = entry.point
				break
			end
		end
	end
	local x = point.x + rng:NextNumber(-8, 8)
	local z = point.z + rng:NextNumber(-8, 8)
	return CFrame.new(x, point.y + 3.5, z)
end

local function updateHighlight(bot: Bot)
	local model = bot.model
	local highlight = model:FindFirstChild("TDMTeamHighlight")
	if not highlight or not highlight:IsA("Highlight") then
		highlight = Instance.new("Highlight")
		highlight.Name = "TDMTeamHighlight"
		highlight.FillTransparency = 0.72
		highlight.OutlineTransparency = 0.25
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
	end
	local team = teamForSide(bot.side)
	local color = if team then team.TeamColor.Color else Color3.new(1, 1, 1)
	local marker = highlight :: Highlight
	marker.FillColor = color
	marker.OutlineColor = color
end

local function placeBot(bot: Bot)
	local cf = spawnCFrame(bot.side)
	bot.model:PivotTo(cf)
	bot.target = nil
	bot.nextChooseAt = 0
	bot.lastPos = bot.root.Position
	bot.lastCheckAt = os.clock()
	bot.humanoid.WalkSpeed = BotConfig.WalkSpeed
end

local function setBotSide(bot: Bot, side: Side)
	bot.side = side
	bot.model:SetAttribute("BotTeam", side)
	updateHighlight(bot)
end

local function createBot(index: number, side: Side): Bot?
	if not template then
		return nil
	end
	local model = template:Clone()
	model.Name = string.format("Bot_%d", index)

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		model:Destroy()
		return nil
	end

	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		root = model.PrimaryPart
	end
	if not root or not root:IsA("BasePart") then
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") and descendant.Name == "Torso" then
				root = descendant
				break
			end
		end
	end
	if not root or not root:IsA("BasePart") then
		model:Destroy()
		return nil
	end

	model.PrimaryPart = root
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
		end
	end

	humanoid.MaxHealth = Config.Match.PlayerHealth
	humanoid.Health = Config.Match.PlayerHealth
	humanoid.WalkSpeed = BotConfig.WalkSpeed
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	model:SetAttribute("IsBot", true)
	model:SetAttribute("BotTeam", side)
	model:SetAttribute("TargetHealth", Config.Match.PlayerHealth)
	model:SetAttribute("TargetMaxHealth", Config.Match.PlayerHealth)
	model:SetAttribute("TargetRespawnSeconds", Config.Match.RespawnSeconds)
	model:SetAttribute("TargetDown", false)

	model.Parent = botsFolder
	local bot: Bot = {
		model = model,
		humanoid = humanoid,
		root = root :: BasePart,
		side = side,
		target = nil,
		nextChooseAt = 0,
		lastPos = root.Position,
		lastCheckAt = os.clock(),
	}
	updateHighlight(bot)
	placeBot(bot)
	return bot
end

-- ------------------------------------------------------------
-- Ходьба: случайная точка на полу в границах карты, Humanoid:MoveTo.
-- Точки на крышах/ящиках отбрасываются проверкой высоты пола.
-- ------------------------------------------------------------
local function pickWaypoint(bot: Bot): Vector3?
	local map = currentMap()
	if not map then
		return nil
	end
	local bounds = map.bounds
	local margin = BotConfig.BoundsMargin
	local minX, maxX = bounds.min.x + margin, bounds.max.x - margin
	local minZ, maxZ = bounds.min.z + margin, bounds.max.z - margin
	local floorLimit = bounds.min.y + 2.5

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { botsFolder }

	local originPos = bot.root.Position
	for _ = 1, 24 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = rng:NextNumber(BotConfig.WaypointMinDistance, BotConfig.WaypointMaxDistance)
		local x = math.clamp(originPos.X + math.cos(angle) * distance, minX, maxX)
		local z = math.clamp(originPos.Z + math.sin(angle) * distance, minZ, maxZ)
		local castFrom = Vector3.new(x, bounds.max.y + 20, z)
		local result = Workspace:Raycast(castFrom, Vector3.new(0, -(bounds.max.y + 60), 0), params)
		if result and result.Position.Y <= floorLimit then
			return Vector3.new(x, originPos.Y, z)
		end
	end

	local centerX = (bounds.min.x + bounds.max.x) * 0.5
	local centerZ = (bounds.min.z + bounds.max.z) * 0.5
	return Vector3.new(centerX, originPos.Y, centerZ)
end

local function chooseWaypoint(bot: Bot, now: number)
	local point = pickWaypoint(bot)
	if point then
		bot.target = point
		bot.humanoid:MoveTo(point)
	end
	bot.nextChooseAt = now + BotConfig.RepathSeconds
end

local function stepBots(dt: number)
	local _ = dt
	local now = os.clock()
	for _, bot in bots do
		if not bot.model.Parent then
			continue
		end
		local down = bot.model:GetAttribute("TargetDown") == true
		if down or bot.humanoid.Health <= 0 then
			bot.target = nil
			bot.lastPos = bot.root.Position
			bot.lastCheckAt = now
			continue
		end

		local position = bot.root.Position
		local map = currentMap()
		local minY = if map then map.bounds.min.y else 0
		if position.Y < minY - 8 then
			placeBot(bot)
			continue
		end

		if now - bot.lastCheckAt >= BotConfig.StuckSeconds then
			local moved = (position - bot.lastPos).Magnitude
			if moved < BotConfig.StuckDistance then
				bot.target = nil
			end
			bot.lastPos = position
			bot.lastCheckAt = now
		end

		local target = bot.target
		local arrived = target ~= nil and (position - (target :: Vector3)).Magnitude <= BotConfig.ArriveDistance
		if target == nil or arrived or now >= bot.nextChooseAt then
			chooseWaypoint(bot, now)
		end
	end
end

local function refreshSide()
	local side = desiredSide()
	if side == botSide and #bots > 0 then
		return
	end
	botSide = side
	MatchService.setBotCount("A", if side == "A" then #bots else 0)
	MatchService.setBotCount("B", if side == "B" then #bots else 0)
	for _, bot in bots do
		setBotSide(bot, side)
		placeBot(bot)
	end
end

local function watchPlayer(player: Player)
	player:GetPropertyChangedSignal("Team"):Connect(refreshSide)
end

function BotService.start()
	if started or not BotConfig.Enabled then
		return
	end
	started = true

	botsFolder = Instance.new("Folder")
	botsFolder.Name = "TDMBots"
	botsFolder.Parent = Workspace

	template = loadNoobTemplate()
	if not template then
		return
	end

	botSide = desiredSide()
	for index = 1, BotConfig.Count do
		local bot = createBot(index, botSide)
		if bot then
			table.insert(bots, bot)
		end
	end
	MatchService.setBotCount("A", if botSide == "A" then #bots else 0)
	MatchService.setBotCount("B", if botSide == "B" then #bots else 0)

	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)

	RunService.Heartbeat:Connect(stepBots)

	Workspace:GetAttributeChangedSignal("TdmMapId"):Connect(function()
		for _, bot in bots do
			placeBot(bot)
		end
	end)

	Logger.info("BotService", string.format("spawned %d noob bots on team %s", #bots, botSide))
end

return BotService
