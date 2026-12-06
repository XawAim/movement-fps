--!strict
-- Тестовый полигон для движения. Только для разработки (Config.Environment = "dev").
-- Всё собрано кодом, чтобы не тащить модели. Удаляется одним скриптом.
--
-- Разметка (игрок спавнится около 0,0,0 и смотрит в -Z):
--   x = 0    прямая с метками дистанции, дальше прыжковая трасса
--   x = 30   полоса слайда, дальше вышка для дайва
--   x = -30  полоса стрейфа и два склона

local InsertService = game:GetService("InsertService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

if Config.Environment ~= "dev" then
	return
end

local FLOOR = Color3.fromRGB(38, 40, 46)
local MARK = Color3.fromRGB(236, 236, 241)
local ACCENT = Color3.fromRGB(214, 84, 38)
local PLATFORM = Color3.fromRGB(54, 57, 64)
local RAIL = Color3.fromRGB(90, 94, 102)

local folder = Instance.new("Folder")
folder.Name = "MovementGym"
folder.Parent = Workspace

local function part(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = if collide == nil then true else collide
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = folder

	return instance
end

local function sign(text: string, position: Vector3)
	local anchor = part("Sign", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), MARK)
	anchor.Transparency = 1
	anchor.CanCollide = false

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromScale(12, 4)
	billboard.AlwaysOnTop = true
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = MARK
	label.TextStrokeTransparency = 0.35
	label.TextScaled = true
	label.Parent = billboard
end

-- Пробуем точный Noob NPC. Если Roblox не отдаёт ассет, собираем
-- настоящий R6-аватар через HumanoidDescription (не кубики).
local NOOB_ASSET_ID = 4446576906
local noobTemplate: Model? = nil
do
	local ok, loaded = pcall(function()
		return InsertService:LoadAsset(NOOB_ASSET_ID)
	end)
	if ok and loaded then
		for _, descendant in loaded:GetDescendants() do
			if descendant:IsA("Model") and descendant:FindFirstChildOfClass("Humanoid") then
				noobTemplate = descendant
				break
			end
		end
		if not noobTemplate and loaded:FindFirstChildOfClass("Humanoid") then
			noobTemplate = loaded
		end
		if noobTemplate then
			warn("[Arena] loaded noob asset: " .. noobTemplate:GetFullName())
			for _, descendant in noobTemplate:GetDescendants() do
				if descendant:IsA("Script") or descendant:IsA("LocalScript") then
					descendant:Destroy()
				end
			end
		else
			warn("[Arena] noob asset loaded but no Humanoid model: " .. loaded:GetFullName())
			loaded:Destroy()
		end
	else
		warn("[Arena] noob asset load failed: " .. tostring(loaded))
	end
end

-- Fallback: настоящий R6-аватар, а не набор Part.
if not noobTemplate then
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = Color3.fromRGB(255, 216, 0)
	description.TorsoColor = Color3.fromRGB(0, 85, 255)
	description.LeftArmColor = Color3.fromRGB(255, 216, 0)
	description.RightArmColor = Color3.fromRGB(255, 216, 0)
	description.LeftLegColor = Color3.fromRGB(0, 170, 90)
	description.RightLegColor = Color3.fromRGB(0, 170, 90)
	description.Shirt = 0
	description.Pants = 0
	local ok, avatar = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	end)
	if ok and avatar then
		noobTemplate = avatar
		warn("[Arena] using generated R6 noob fallback")
	else
		warn("[Arena] generated R6 fallback failed: " .. tostring(avatar))
	end
end

-- Настоящий R6-риг: Humanoid + Motor6D, классический noob.
local NOOB_YELLOW = Color3.fromRGB(255, 216, 0)
local NOOB_BLUE = Color3.fromRGB(0, 85, 255)
local NOOB_GREEN = Color3.fromRGB(0, 170, 90)

local function motor(parent: BasePart, name: string, part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame)
	local joint = Instance.new("Motor6D")
	joint.Name = name
	joint.Part0 = part0
	joint.Part1 = part1
	joint.C0 = c0
	joint.C1 = c1
	joint.Parent = parent
end

local function fallbackNoob(x: number, z: number)
	local model = Instance.new("Model")
	model.Name = "R6NoobDummy"

	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(x, 3.4, z), Color3.new(1, 1, 1))
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = model

	local torso = part("Torso", Vector3.new(2, 2, 1), CFrame.new(x, 3.4, z), NOOB_BLUE)
	torso.Parent = model

	local head = part("Head", Vector3.new(2, 2, 2), CFrame.new(x, 5.4, z), NOOB_YELLOW)
	head.Parent = model
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	local leftArm = part("Left Arm", Vector3.new(1, 2, 1), CFrame.new(x - 1.5, 3.4, z), NOOB_YELLOW)
	leftArm.Parent = model
	local rightArm = part("Right Arm", Vector3.new(1, 2, 1), CFrame.new(x + 1.5, 3.4, z), NOOB_YELLOW)
	rightArm.Parent = model
	local leftLeg = part("Left Leg", Vector3.new(1, 2, 1), CFrame.new(x - 0.55, 1.4, z), NOOB_GREEN)
	leftLeg.Parent = model
	local rightLeg = part("Right Leg", Vector3.new(1, 2, 1), CFrame.new(x + 0.55, 1.4, z), NOOB_GREEN)
	rightLeg.Parent = model

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.MaxHealth = 300
	humanoid.Health = 300
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	motor(root, "RootJoint", root, torso, CFrame.new(0, 0, 0), CFrame.new(0, 0, 0))
	motor(torso, "Neck", torso, head, CFrame.new(0, 1, 0), CFrame.new(0, -1, 0))
	motor(torso, "Left Shoulder", torso, leftArm, CFrame.new(-1, 0.5, 0), CFrame.new(0, 0.5, 0))
	motor(torso, "Right Shoulder", torso, rightArm, CFrame.new(1, 0.5, 0), CFrame.new(0, 0.5, 0))
	motor(torso, "Left Hip", torso, leftLeg, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
	motor(torso, "Right Hip", torso, rightLeg, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))

	model.PrimaryPart = root
	model:SetAttribute("TargetHealth", 300)
	model:SetAttribute("TargetMaxHealth", 300)
	model:SetAttribute("TargetRespawnSeconds", 3)
	model:SetAttribute("TargetDown", false)
	model.Parent = folder
end

local function targetDummy(x: number, z: number)
	local template = noobTemplate
	if not template then
		fallbackNoob(x, z)
		return
	end

	local model = template:Clone()
	model.Name = "R6NoobDummy"
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.MaxHealth = 300
		humanoid.Health = 300
		humanoid.BreakJointsOnDeath = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end

	local _, size = model:GetBoundingBox()
	local bbox = model:GetBoundingBox()
	local shift = Vector3.new(x - bbox.Position.X, 0.6 + size.Y * 0.5 - bbox.Position.Y, z - bbox.Position.Z)
	model:PivotTo(model:GetPivot() + shift)
	model.PrimaryPart = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	model:SetAttribute("TargetHealth", 300)
	model:SetAttribute("TargetMaxHealth", 300)
	model:SetAttribute("TargetRespawnSeconds", 3)
	model:SetAttribute("TargetDown", false)
	model.Parent = folder
end

-- Рампа между двумя точками по Z и Y.
local function ramp(x: number, zStart: number, zEnd: number, yStart: number, yEnd: number, width: number)
	local dz = zEnd - zStart
	local dy = yEnd - yStart
	local length = math.sqrt(dz * dz + dy * dy)
	local center = Vector3.new(x, (yStart + yEnd) * 0.5, (zStart + zEnd) * 0.5)

	local angle = math.atan2(dy, math.abs(dz))
	if zEnd > zStart then
		angle = -angle
	end

	part(
		"Ramp",
		Vector3.new(width, 0.6, length),
		CFrame.new(center) * CFrame.Angles(angle, 0, 0),
		PLATFORM,
		Enum.Material.Slate
	)
end

-- Пол.
part("Floor", Vector3.new(90, 0.4, 230), CFrame.new(0, 0.4, -95), FLOOR, Enum.Material.Concrete)

-- Стартовая площадка. В dev отключаем стандартные спавны, иначе игрок
-- может появиться в другом месте карты и не увидеть полигон.
for _, descendant in Workspace:GetDescendants() do
	if descendant:IsA("SpawnLocation") then
		descendant.Enabled = false
	end
end

local spawn = Instance.new("SpawnLocation")
spawn.Name = "StartSpawn"
spawn.Size = Vector3.new(12, 0.2, 12)
spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.8, 4), Vector3.new(0, 0.8, 3))
spawn.Anchored = true
spawn.CanCollide = false
spawn.Transparency = 1
spawn.Neutral = true
spawn.Enabled = true
spawn.Parent = folder

part("StartPad", Vector3.new(12, 0.1, 12), CFrame.new(0, 0.66, 4), ACCENT, Enum.Material.SmoothPlastic, false)
sign("MOVEMENT GYM", Vector3.new(0, 5, -2))
sign("START", Vector3.new(0, 4, 4))
sign(
	"SHIFT  SPRINT\nSHIFT x2  TAC\nC  SLIDE\nZ  DIVE\nX  PRONE\nSPACE  JUMP / MANTLE\nLMB  FIRE",
	Vector3.new(-9, 5, 2)
)

-- Мишени для стрельбы.
for _, z in { -30, -42, -54 } do
	targetDummy(-14, z)
end
sign("SHOOT", Vector3.new(-14, 9, -30))

-- Полоса пробития: три стены разной толщины, за каждой мишень.
local penetrationLanes = {
	{ x = -36, depth = 0.5 },
	{ x = -40, depth = 1.0 },
	{ x = -44, depth = 2.0 },
}
for _, lane in penetrationLanes do
	local wall = part(
		"PenetrableWall",
		Vector3.new(8, 8, lane.depth),
		CFrame.new(lane.x, 4.6, -30),
		Color3.fromRGB(74, 78, 86),
		Enum.Material.Metal
	)
	wall:SetAttribute("Penetrable", true)
	wall:SetAttribute("PenetrationDepth", lane.depth)
	targetDummy(lane.x, -42)
	sign(string.format("PEN %.1f", lane.depth), Vector3.new(lane.x, 9.5, -30))
end
sign("PENETRATION TEST\n0.5 / 1.0 / 2.0", Vector3.new(-40, 14, -22))

-- Стена для просмотра паттерна отдачи. F7 на клиенте очищает отметины.
part(
	"PatternWall",
	Vector3.new(8, 16, 0.4),
	CFrame.new(40, 8.6, -30),
	Color3.fromRGB(26, 28, 34),
	Enum.Material.SmoothPlastic,
	false
)
sign("PATTERN WALL\nF7 CLEAR", Vector3.new(40, 18, -30))

-- Прямая: метка каждые 10 студов, подпись каждые 50.
for i = 1, 20 do
	local z = -10 * i
	local color = if i % 5 == 0 then ACCENT else MARK
	part("Marker", Vector3.new(14, 0.06, 0.4), CFrame.new(0, 0.64, z), color, nil, false)

	if i % 5 == 0 then
		sign(tostring(i * 10), Vector3.new(11, 3, z))
	end
end

-- Полоса слайда: борта и метки.
for _, x in { 23.5, 36.5 } do
	part("Rail", Vector3.new(0.4, 1.4, 70), CFrame.new(x, 1.1, -40), RAIL)
end
for i = 1, 6 do
	part("SlideMarker", Vector3.new(10, 0.06, 0.4), CFrame.new(30, 0.64, -10 * i), MARK, nil, false)
end
sign("SLIDE", Vector3.new(30, 3, -5))

-- Полоса стрейфа.
for i = 1, 6 do
	part("StrafeMarker", Vector3.new(14, 0.06, 0.4), CFrame.new(-30, 0.64, -10 * i), MARK, nil, false)
end
sign("STRAFE", Vector3.new(-30, 3, -5))

-- Мантл: три уступа разной высоты и низкий бортик под валт.
local mantleX = 14
local mantleZ = { -10, -18, -26 }
local mantleHeights = { 2.2, 3.6, 5.2 }
for index, height in mantleHeights do
	local z = mantleZ[index]
	part(
		"MantleWall" .. index,
		Vector3.new(10, height, 2.2),
		CFrame.new(mantleX, 0.6 + height * 0.5, z),
		PLATFORM,
		Enum.Material.Slate
	)
end
part("VaultBox", Vector3.new(8, 1.8, 3), CFrame.new(mantleX, 0.6 + 0.9, -4), ACCENT, Enum.Material.Slate)
sign("MANTLE", Vector3.new(mantleX, 7, -10))
sign("VAULT", Vector3.new(mantleX, 3.6, -1))

-- Прыжковая трасса: разгон, рамп, четыре платформы с разрывами 7 / 9 / 11.
ramp(0, -92, -108, 0.6, 6.6, 14)
part("Jump1", Vector3.new(14, 1, 10), CFrame.new(0, 6, -115), PLATFORM)
part("Jump2", Vector3.new(12, 1, 10), CFrame.new(0, 6, -132), PLATFORM)
part("Jump3", Vector3.new(10, 1, 10), CFrame.new(0, 7, -151), PLATFORM)
part("Jump4", Vector3.new(10, 1, 10), CFrame.new(0, 7, -172), PLATFORM)
sign("JUMP", Vector3.new(11, 9, -115))
sign("SLIDE JUMP", Vector3.new(11, 10, -172))

-- Вышка для дайва.
ramp(30, -110, -126, 0.6, 8.6, 8)
part("DivePlatform", Vector3.new(16, 1, 20), CFrame.new(30, 8, -136), PLATFORM)
sign("DIVE", Vector3.new(30, 12, -136))

-- Склоны 15 и 35 градусов.
ramp(-30, -100, -115, 0.6, 4.6, 8)
sign("15 deg", Vector3.new(-30, 5.5, -100))
ramp(-30, -140, -149, 0.6, 6.6, 8)
sign("35 deg", Vector3.new(-30, 8, -140))
