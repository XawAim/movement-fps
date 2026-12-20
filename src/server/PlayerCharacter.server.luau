--!strict
-- Собирает кастомного игрока из импортированной модели в Workspace.
-- Визуал крепится к стандартному R15-ригу: он отвечает за коллизию,
-- движение, респавн и камеру.

local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Выключаем автозагрузку ДО любых WaitForChild: пока скрипт ждёт Shared/Assets,
-- игрок в Studio успевает заспавниться классическим R15, и его потом
-- не перезагружают. Стартер-шаблон кастомный — даём ему шанс встать первым.
Players.CharacterAutoLoads = false

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))
local MeshRuntime = require(Shared:WaitForChild("MeshRuntime"))

local CUSTOM_NAME_PARTS = { "тестмодель", "testmodel", "test model", "testcharacter" }

local function matchesCustomName(name: string): boolean
	local lower = string.lower(name)
	for _, fragment in CUSTOM_NAME_PARTS do
		if string.find(lower, fragment, 1, true) then
			return true
		end
	end
	return false
end

local function findCustomModel(): Model?
	-- Основной путь: ассет из default.project.json -> ReplicatedStorage.Assets.TestCharacter.
	-- Раньше модель лежала в Workspace, и после переноса в Assets поиск её терял,
	-- из-за чего подставлялся стандартный аватар Roblox.
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets then
		local direct = assets:FindFirstChild("TestCharacter")
		if direct and direct:IsA("Model") then
			return direct
		end
		for _, descendant in assets:GetDescendants() do
			if descendant:IsA("Model") and matchesCustomName(descendant.Name) then
				return descendant
			end
		end
	end

	-- Fallback: старая раскладка, когда модель лежит в Workspace.
	local found: Model? = nil
	local matches = 0
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("Model") and matchesCustomName(descendant.Name) then
			found = descendant
			matches += 1
		end
	end
	if matches > 1 then
		Logger.warn("PlayerCharacter", string.format("found %d custom models; using the last one", matches))
	end
	return found
end

-- Ассет может появиться не в первый момент старта (StreamingEnabled / порядок
-- sync в Studio). Пробуем найти его несколько раз с короткой паузой.
local function findCustomModelWithRetry(attempts: number, delaySeconds: number): Model?
	for _ = 1, attempts do
		local custom = findCustomModel()
		if custom then
			return custom
		end
		if _ < attempts then
			task.wait(delaySeconds)
		end
	end
	return nil
end

local function makeBaseRig(): Model?
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = Color3.fromRGB(255, 216, 0)
	description.TorsoColor = Color3.fromRGB(0, 85, 255)
	description.LeftArmColor = Color3.fromRGB(255, 216, 0)
	description.RightArmColor = Color3.fromRGB(255, 216, 0)
	description.LeftLegColor = Color3.fromRGB(0, 170, 90)
	description.RightLegColor = Color3.fromRGB(0, 170, 90)
	description.Shirt = 0
	description.Pants = 0

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		Logger.warn("PlayerCharacter", "R15 base failed: " .. tostring(model))
		return nil
	end
	model.Name = "PlayerCharacter"
	model.Archivable = true
	return model
end

local function attachVisual(base: Model, source: Model): boolean
	local visual = source:Clone()
	visual.Name = "CustomVisual"
	-- Живой синк Rojo не приносит меши (серые кубы) — догружаем геометрию
	-- до расчёта bbox/масштаба.
	MeshRuntime.apply(visual, source.Name)

	local parts: { MeshPart } = {}
	for _, descendant in visual:GetDescendants() do
		if descendant:IsA("MeshPart") then
			-- После живого синка Rojo MeshId пустой, даже если меш уже догружен
			-- из MeshAssets — такие части тоже оставляем.
			if descendant.MeshId ~= "" or MeshRuntime.hasAsset(source.Name, descendant.Name) then
				table.insert(parts, descendant)
			else
				descendant:Destroy()
			end
		elseif
			descendant:IsA("BasePart")
			or descendant:IsA("Script")
			or descendant:IsA("LocalScript")
			or descendant:IsA("Humanoid")
		then
			descendant:Destroy()
		end
	end
	if #parts == 0 then
		Logger.warn("PlayerCharacter", "custom mesh has no MeshPart")
		visual:Destroy()
		return false
	end
	Logger.info("PlayerCharacter", string.format("custom mesh parts: %d", #parts))

	local _, initialSize = visual:GetBoundingBox()
	if initialSize.Z > initialSize.Y * 1.15 then
		visual:PivotTo(visual:GetPivot() * CFrame.Angles(math.rad(-90), 0, 0))
	elseif initialSize.X > initialSize.Y * 1.15 then
		visual:PivotTo(visual:GetPivot() * CFrame.Angles(0, 0, math.rad(90)))
	end
	-- Исходник уже ориентирован как R15 (лицом вперёд, +Z): доворот по Y не нужен.

	local _, size = visual:GetBoundingBox()
	if size.Y < 1e-3 then
		visual:Destroy()
		return false
	end

	local baseRoot = base:FindFirstChild("HumanoidRootPart")
	if not baseRoot or not baseRoot:IsA("BasePart") then
		visual:Destroy()
		return false
	end

	local baseCFrame, baseSize = base:GetBoundingBox()
	visual:ScaleTo(visual:GetScale() * (baseSize.Y / size.Y))

	local meshCFrame, meshSize = visual:GetBoundingBox()
	local targetCenter = Vector3.new(
		baseRoot.Position.X,
		baseCFrame.Position.Y - baseSize.Y * 0.5 + meshSize.Y * 0.5,
		baseRoot.Position.Z
	)
	visual:PivotTo(visual:GetPivot() + (targetCenter - meshCFrame.Position))

	-- Все части визуала висят на одном невидимом Anchored-руте VisualRoot.
	-- Клиентский ThirdPersonAnimator каждый кадр ставит VisualRoot.CFrame =
	-- HRP.CFrame * поза (изменения CFrame привязанной части не реплицируются).
	local visualRoot = Instance.new("Part")
	visualRoot.Name = "VisualRoot"
	visualRoot.Size = Vector3.new(0.2, 0.2, 0.2)
	visualRoot.Transparency = 1
	visualRoot.Anchored = true
	visualRoot.CanCollide = false
	visualRoot.CanQuery = false
	visualRoot.CanTouch = false
	visualRoot.CastShadow = false
	visualRoot.Massless = true
	visualRoot.CFrame = baseRoot.CFrame
	visualRoot.Parent = base

	for _, part in parts do
		if not part.Parent then
			continue
		end
		part.Anchored = false
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = true
		part.CastShadow = false
		part.Massless = true

		local weld = Instance.new("WeldConstraint")
		weld.Name = "VisualWeld"
		weld.Part0 = visualRoot
		weld.Part1 = part
		weld.Parent = visualRoot
	end



	baseRoot.Transparency = 1
	baseRoot.LocalTransparencyModifier = 1
	baseRoot.CastShadow = false
	for _, descendant in base:GetDescendants() do
		if descendant:IsA("BasePart") and descendant ~= baseRoot then
			descendant.Transparency = 1
			descendant.CastShadow = false
		end
	end

	visual.Parent = base
	base.PrimaryPart = baseRoot
	return true
end

local custom = findCustomModelWithRetry(5, 0.5)
Logger.info("PlayerCharacter", "custom: " .. (if custom then custom:GetFullName() else "none"))

local template: Model? = nil
if custom then
	local base = makeBaseRig()
	if base then
		local ok, attached = pcall(attachVisual, base, custom)
		if ok and attached then
			template = base
			Logger.info("PlayerCharacter", "custom visual attached")
		else
			Logger.warn("PlayerCharacter", "attach failed: " .. tostring(attached))
		end
	end
end
if not template then
	template = makeBaseRig()
end
if not template then
	return
end

local templateHumanoid = template:FindFirstChildOfClass("Humanoid")
if templateHumanoid then
	templateHumanoid.MaxHealth = Config.Match.PlayerHealth
	templateHumanoid.Health = Config.Match.PlayerHealth
end
-- Свойство StarterPlayer.StarterCharacter только для чтения: шаблон должен
-- лежать в StarterPlayer под именем StarterCharacter.
template.Name = "StarterCharacter"
template.Archivable = true
template.Parent = StarterPlayer
Logger.info("PlayerCharacter", "StarterCharacter template ready")

Players.CharacterAutoLoads = true
-- Игроки, которые успели заспавниться классическим R15 до готовности шаблона,
-- перезагружаются: у них нет кастомного визуала, и они не увидят его до смерти.
for _, player in Players:GetPlayers() do
	local character = player.Character
	if character and character:FindFirstChild("CustomVisual") then
		continue
	end
	player:LoadCharacter()
end
Players.PlayerAdded:Connect(function(player)
	task.defer(function()
		if not player.Character then
			player:LoadCharacter()
		end
	end)
end)

Logger.info("PlayerCharacter", "ready")
