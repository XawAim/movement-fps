--!strict
-- Тестовый полигон для движения, стрельбы и урона. Только для разработки
-- (Config.ShowDevTools = true). Всё собрано кодом, чтобы не тащить модели.
--
-- План сверху (игрок спавнится в хабе и смотрит на -Z):
--   N (-Z)  MOVEMENT  — прямая 200, слайд, стрейф, мантл, прыжки, дайв, склоны
--   W (-X)  GUNPLAY   — мишени, пробитие стен, стена паттерна отдачи
--   E (+X)  DAMAGE    — шипы 5/10/25/50/100/300 и хил-пад
--   S (+Z)  COMBAT    — укрытия и мишени для связки движения и стрельбы
--
-- Между секциями есть короткие мосты: MOVEMENT <-> GUNPLAY/DAMAGE и
-- GUNPLAY/DAMAGE <-> COMBAT, чтобы не возвращаться каждый раз через хаб.
-- Полы светлее и используют разные материалы (Pavement/Concrete/DiamondPlate/
-- Slate/Cobblestone), а не одну плоскую плиту.
--
-- Подписи — физические таблички SurfaceGui на стойках/стенах. Никаких
-- BillboardGui с AlwaysOnTop: текст не должен просвечивать сквозь геометрию.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))

if not Config.ShowDevTools then
	return
end

local FLOOR_Y = 0.6
local RAIL_HEIGHT = 3
local SPIKE_COOLDOWN = 1
local BOARD = Color3.fromRGB(28, 31, 38)
local BOARD_POST = Color3.fromRGB(122, 128, 140)

local HUB_FLOOR = Color3.fromRGB(78, 82, 94)
local MOVE_FLOOR = Color3.fromRGB(64, 70, 82)
local GUN_FLOOR = Color3.fromRGB(96, 101, 112)
local DMG_FLOOR = Color3.fromRGB(88, 70, 72)
local FIGHT_FLOOR = Color3.fromRGB(78, 88, 78)
local MARK = Color3.fromRGB(242, 242, 247)
local ACCENT = Color3.fromRGB(232, 108, 52)
local PLATFORM = Color3.fromRGB(104, 110, 122)
local RAIL = Color3.fromRGB(136, 142, 155)
local COL_MOVE = Color3.fromRGB(110, 202, 255)
local COL_GUN = Color3.fromRGB(255, 188, 112)
local COL_DMG = Color3.fromRGB(255, 120, 110)
local COL_FIGHT = Color3.fromRGB(132, 236, 166)

local existing = Workspace:FindFirstChild("TestGrounds")
if existing then
	existing:Destroy()
end

-- Полигон из прошлой версии, чтобы повторный запуск в Studio не плодил копии.
local legacy = Workspace:FindFirstChild("MovementGym")
if legacy then
	legacy:Destroy()
end

local folder = Instance.new("Folder")
folder.Name = "TestGrounds"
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

-- Табличка — часть мира. SurfaceGui без AlwaysOnTop перекрывается стенами.
local function textBoard(
	text: string,
	position: Vector3,
	facing: Vector3,
	size: Vector3,
	textColor: Color3,
	boardColor: Color3?
): Part
	local board = part(
		"Sign",
		size,
		CFrame.lookAt(position, position + facing.Unit),
		boardColor or BOARD,
		Enum.Material.SmoothPlastic
	)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = Enum.NormalId.Front
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 48
	gui.Parent = board

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = textColor
	label.TextScaled = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Parent = gui

	return board
end

-- Табличка на двух стойках: ставится на пол, ничего не висит в воздухе.
local function mountedSign(text: string, position: Vector3, facing: Vector3, size: Vector3, textColor: Color3): Part
	local board = textBoard(text, position, facing, size, textColor)
	local postHeight = math.max(0.6, position.Y - size.Y * 0.5 - FLOOR_Y)

	for _, side in { -1, 1 } do
		local post = part(
			"SignPost",
			Vector3.new(0.55, postHeight, 0.55),
			board.CFrame * CFrame.new(side * (size.X * 0.5 - 0.7), -size.Y * 0.5 - postHeight * 0.5, 0),
			BOARD_POST,
			Enum.Material.Metal
		)
		post.CanQuery = false
	end

	return board
end

-- Плашка на стене: без стоек, просто наклеена на плоскость.
local function plaque(text: string, position: Vector3, facing: Vector3, size: Vector3, textColor: Color3): Part
	local board = textBoard(text, position, facing, size, textColor)
	board.CanCollide = false
	board.CanQuery = false
	return board
end

local function railAlongZ(name: string, x: number, z1: number, z2: number)
	local low = math.min(z1, z2)
	local high = math.max(z1, z2)
	part(
		name,
		Vector3.new(0.5, RAIL_HEIGHT, high - low),
		CFrame.new(x, FLOOR_Y + RAIL_HEIGHT * 0.5, (low + high) * 0.5),
		RAIL,
		Enum.Material.Metal
	)
end

local function railAlongX(name: string, z: number, x1: number, x2: number)
	local low = math.min(x1, x2)
	local high = math.max(x1, x2)
	part(
		name,
		Vector3.new(high - low, RAIL_HEIGHT, 0.5),
		CFrame.new((low + high) * 0.5, FLOOR_Y + RAIL_HEIGHT * 0.5, z),
		RAIL,
		Enum.Material.Metal
	)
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

-- Пробуем точный Noob NPC. Если Roblox не отдаёт ассет, собираем
-- настоящий R6-аватар через HumanoidDescription (не кубики).
local NOOB_ASSET_ID = 4446576906
local noobTemplate: Model? = nil
do
	local ok, loaded = pcall(function()
		return game:GetService("InsertService"):LoadAsset(NOOB_ASSET_ID)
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
	humanoid.MaxHealth = Config.Match.PlayerHealth
	humanoid.Health = Config.Match.PlayerHealth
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
	model:SetAttribute("TargetHealth", Config.Match.PlayerHealth)
	model:SetAttribute("TargetMaxHealth", Config.Match.PlayerHealth)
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
		humanoid.MaxHealth = Config.Match.PlayerHealth
		humanoid.Health = Config.Match.PlayerHealth
		humanoid.BreakJointsOnDeath = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end

	local bboxCFrame, bboxSize = model:GetBoundingBox()
	local shift = Vector3.new(
		x - bboxCFrame.Position.X,
		FLOOR_Y + bboxSize.Y * 0.5 - bboxCFrame.Position.Y,
		z - bboxCFrame.Position.Z
	)
	model:PivotTo(model:GetPivot() + shift)
	model.PrimaryPart = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	model:SetAttribute("TargetHealth", Config.Match.PlayerHealth)
	model:SetAttribute("TargetMaxHealth", Config.Match.PlayerHealth)
	model:SetAttribute("TargetRespawnSeconds", 3)
	model:SetAttribute("TargetDown", false)
	model.Parent = folder
end

-- Урон от шипов. Это dev-числа полигона, не баланс игры.
local lastSpikeHit: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any
local lastHeal: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any

local function hitPlayerFromSpike(trigger: BasePart, damage: number, hit: BasePart)
	local character = hit:FindFirstAncestorOfClass("Model")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end

	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end

	local now = os.clock()
	local previous = lastSpikeHit[humanoid]
	if previous and now - previous < SPIKE_COOLDOWN then
		return
	end
	lastSpikeHit[humanoid] = now

	humanoid:TakeDamage(damage)

	local event = {
		version = Contracts.VERSION,
		eventId = string.format("spike-%d-%d", player.UserId, math.floor(now * 1000)),
		serverTime = now,
		attackerUserId = 0,
		victimUserId = player.UserId,
		weaponId = "test_spikes",
		amount = damage,
		hitPart = hit.Name,
		headshot = false,
		point = { x = hit.Position.X, y = hit.Position.Y, z = hit.Position.Z },
		sourcePosition = { x = trigger.Position.X, y = trigger.Position.Y, z = trigger.Position.Z },
		remainingHealth = humanoid.Health,
	}
	local remote = Remotes.get("DamageEvent") :: any
	remote:FireClient(player, event)
end

local function spikePad(position: Vector3, damage: number, spikeColor: Color3)
	part(
		"SpikeBase",
		Vector3.new(18, 0.8, 18),
		CFrame.new(position.X, FLOOR_Y + 0.4, position.Z),
		Color3.fromRGB(68, 50, 54),
		Enum.Material.Metal
	)

	for ix = -1, 1 do
		for iz = -1, 1 do
			local spike = part(
				"Spike",
				Vector3.new(1.7, 3.4, 1.7),
				CFrame.new(position.X + ix * 5.4, FLOOR_Y + 0.8 + 1.7, position.Z + iz * 5.4),
				spikeColor,
				Enum.Material.Metal,
				false
			)
			spike.CanQuery = false
			spike.CanTouch = false

			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Pyramid
			mesh.Parent = spike
		end
	end

	local trigger = part(
		"SpikeTrigger",
		Vector3.new(17.5, 4.8, 17.5),
		CFrame.new(position.X, FLOOR_Y + 2.4, position.Z),
		MARK,
		nil,
		false
	)
	trigger.Transparency = 1
	trigger.CanQuery = false
	trigger.CanTouch = true
	trigger.Touched:Connect(function(hit: BasePart)
		hitPlayerFromSpike(trigger, damage, hit)
	end)

	local label = if damage >= Config.Match.PlayerHealth
		then string.format("%d DMG\nLETHAL", damage)
		else string.format("%d DMG", damage)
	mountedSign(
		label,
		Vector3.new(position.X - 14, 6, position.Z),
		Vector3.new(-1, 0, 0),
		Vector3.new(9, 3.6, 0.35),
		MARK
	)
end

local function healPad(position: Vector3)
	part(
		"HealPad",
		Vector3.new(18, 0.2, 18),
		CFrame.new(position.X, FLOOR_Y + 0.1, position.Z),
		Color3.fromRGB(58, 170, 104),
		Enum.Material.Neon,
		false
	)

	local trigger = part(
		"HealTrigger",
		Vector3.new(17.5, 4.8, 17.5),
		CFrame.new(position.X, FLOOR_Y + 2.4, position.Z),
		MARK,
		nil,
		false
	)
	trigger.Transparency = 1
	trigger.CanQuery = false
	trigger.CanTouch = true
	trigger.Touched:Connect(function(hit: BasePart)
		local character = hit:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then
			return
		end
		if not Players:GetPlayerFromCharacter(character) then
			return
		end

		local now = os.clock()
		local previous = lastHeal[humanoid]
		if previous and now - previous < SPIKE_COOLDOWN then
			return
		end
		lastHeal[humanoid] = now
		humanoid.Health = humanoid.MaxHealth
	end)

	mountedSign(
		"HEAL",
		Vector3.new(position.X + 14, 6, position.Z),
		Vector3.new(-1, 0, 0),
		Vector3.new(9, 3.6, 0.35),
		Color3.fromRGB(140, 255, 178)
	)
end

-- Стартовые спавны отключаем, иначе игрок может появиться в другом месте.
-- Спавны TDM не трогаем: MatchService создаёт их сам и ставит игрокам RespawnLocation.
local tdmFolder = Workspace:FindFirstChild("TDM")
for _, descendant in Workspace:GetDescendants() do
	if descendant:IsA("SpawnLocation") and not (tdmFolder and descendant:IsDescendantOf(tdmFolder)) then
		descendant.Enabled = false
	end
end

-- ============================================================
-- HUB
-- ============================================================
part("HubFloor", Vector3.new(72, 0.6, 72), CFrame.new(0, 0.3, 0), HUB_FLOOR, Enum.Material.Pavement)

part("NorthCorridor", Vector3.new(24, 0.6, 10), CFrame.new(0, 0.3, -41), HUB_FLOOR, Enum.Material.Pavement)
part("WestCorridor", Vector3.new(36, 0.6, 24), CFrame.new(-54, 0.3, 0), HUB_FLOOR, Enum.Material.Pavement)
part("EastCorridor", Vector3.new(36, 0.6, 24), CFrame.new(54, 0.3, 0), HUB_FLOOR, Enum.Material.Pavement)
part("SouthCorridor", Vector3.new(24, 0.6, 10), CFrame.new(0, 0.3, 41), HUB_FLOOR, Enum.Material.Pavement)

-- Цветные полосы в хабе ведут к секциям.
part("BandNorth", Vector3.new(10, 0.06, 38), CFrame.new(0, 0.63, -18), COL_MOVE, nil, false)
part("BandWest", Vector3.new(38, 0.06, 10), CFrame.new(-18, 0.63, 0), COL_GUN, nil, false)
part("BandEast", Vector3.new(38, 0.06, 10), CFrame.new(18, 0.63, 0), COL_DMG, nil, false)
part("BandSouth", Vector3.new(10, 0.06, 38), CFrame.new(0, 0.63, 18), COL_FIGHT, nil, false)

railAlongX("HubRailNorthLeft", -36, -36, -12)
railAlongX("HubRailNorthRight", -36, 12, 36)
railAlongX("HubRailSouthLeft", 36, -36, -12)
railAlongX("HubRailSouthRight", 36, 12, 36)
railAlongZ("HubRailWestNorth", -36, -36, -12)
railAlongZ("HubRailWestSouth", -36, 12, 36)
railAlongZ("HubRailEastNorth", 36, -36, -12)
railAlongZ("HubRailEastSouth", 36, 12, 36)

-- Борта коридоров: между секциями есть пустота, падать туда не должны.
railAlongZ("NorthCorridorRailWest", -12, -46, -36)
railAlongZ("NorthCorridorRailEast", 12, -46, -36)
railAlongX("WestCorridorRailNorth", -12, -72, -36)
railAlongX("WestCorridorRailSouth", 12, -72, -36)
railAlongX("EastCorridorRailNorth", -12, 36, 72)
railAlongX("EastCorridorRailSouth", 12, 36, 72)
railAlongZ("SouthCorridorRailWest", -12, 36, 46)
railAlongZ("SouthCorridorRailEast", 12, 36, 46)

local spawn = Instance.new("SpawnLocation")
spawn.Name = "StartSpawn"
spawn.Size = Vector3.new(14, 0.2, 14)
spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.7, 12), Vector3.new(0, 0.7, -6))
spawn.Anchored = true
spawn.CanCollide = false
spawn.Transparency = 1
spawn.Neutral = true
spawn.Enabled = true
spawn.Parent = folder

part("StartPad", Vector3.new(14, 0.06, 14), CFrame.new(0, 0.63, 12), ACCENT, nil, false)
mountedSign(
	"TEST GROUNDS\nN MOVEMENT    W GUNPLAY\nE DAMAGE    S COMBAT",
	Vector3.new(0, 13, 0),
	Vector3.new(0, 0, 1),
	Vector3.new(28, 7, 0.5),
	MARK
)

-- ============================================================
-- MOVEMENT (север)
-- ============================================================
part("MovementFloor", Vector3.new(140, 0.6, 414), CFrame.new(0, 0.3, -253), MOVE_FLOOR, Enum.Material.Concrete)

-- Западный и восточный борта с проёмами под короткие мосты в GUNPLAY и DAMAGE.
railAlongZ("MoveRailWestFar", -70, -460, -68)
railAlongZ("MoveRailWestNear", -70, -52, -46)
railAlongZ("MoveRailEastFar", 70, -460, -68)
railAlongZ("MoveRailEastNear", 70, -52, -46)
railAlongX("MoveRailNorth", -460, -70, 70)
railAlongX("MoveRailSouthLeft", -46, -70, -12)
railAlongX("MoveRailSouthRight", -46, 12, 70)

mountedSign("MOVEMENT", Vector3.new(0, 10, -50), Vector3.new(0, 0, 1), Vector3.new(22, 5, 0.5), COL_MOVE)

-- Короткие мосты из MOVEMENT прямо в GUNPLAY и DAMAGE, минуя хаб.
part("BridgeMoveGunplay", Vector3.new(8, 0.6, 16), CFrame.new(-71, 0.32, -60), HUB_FLOOR, Enum.Material.Pavement)
part("BridgeMoveDamage", Vector3.new(8, 0.6, 16), CFrame.new(71, 0.32, -60), HUB_FLOOR, Enum.Material.Pavement)
part("BridgeMoveGunplayTint", Vector3.new(8, 0.06, 16), CFrame.new(-71, 0.65, -60), COL_GUN, nil, false)
railAlongX("BridgeMoveGunplayNorth", -68, -75, -67)
railAlongX("BridgeMoveGunplaySouth", -52, -75, -67)
part("BridgeMoveDamageTint", Vector3.new(8, 0.06, 16), CFrame.new(71, 0.65, -60), COL_DMG, nil, false)
railAlongX("BridgeMoveDamageNorth", -68, 67, 75)
railAlongX("BridgeMoveDamageSouth", -52, 67, 75)

-- Прямая: метка каждые 10 студов, подпись каждые 50.
for i = 1, 20 do
	local z = -70 - 10 * i
	local color = if i % 5 == 0 then COL_MOVE else MARK
	part("Marker", Vector3.new(16, 0.06, 0.4), CFrame.new(0, 0.63, z), color, nil, false)

	if i % 5 == 0 then
		mountedSign(tostring(i * 10), Vector3.new(-13, 5, z), Vector3.new(1, 0, 0), Vector3.new(7, 3, 0.35), COL_MOVE)
	end
end

-- Полоса слайда.
part("SlideCarpet", Vector3.new(24, 0.06, 160), CFrame.new(40, 0.63, -160), Color3.fromRGB(58, 92, 132), nil, false)
part("SlideRailLeft", Vector3.new(0.4, 1.4, 160), CFrame.new(28, 1.3, -160), RAIL, Enum.Material.Metal)
part("SlideRailRight", Vector3.new(0.4, 1.4, 160), CFrame.new(52, 1.3, -160), RAIL, Enum.Material.Metal)
for i = 1, 8 do
	part("SlideMarker", Vector3.new(20, 0.06, 0.4), CFrame.new(40, 0.63, -80 - 20 * i), MARK, nil, false)
end
mountedSign("SLIDE", Vector3.new(57, 6, -84), Vector3.new(0, 0, 1), Vector3.new(8, 3.2, 0.35), COL_MOVE)

-- Полоса стрейфа.
part("StrafeCarpet", Vector3.new(24, 0.06, 150), CFrame.new(-40, 0.63, -155), Color3.fromRGB(112, 78, 54), nil, false)
for i = 1, 7 do
	part("StrafeMarker", Vector3.new(20, 0.06, 0.4), CFrame.new(-40, 0.63, -80 - 20 * i), MARK, nil, false)
end
mountedSign("STRAFE", Vector3.new(-57, 6, -84), Vector3.new(0, 0, 1), Vector3.new(8, 3.2, 0.35), COL_MOVE)

-- Мантл и валт.
part("MantleCarpet", Vector3.new(24, 0.06, 110), CFrame.new(60, 0.63, -140), Color3.fromRGB(82, 74, 122), nil, false)
part("VaultBox", Vector3.new(14, 1.8, 3), CFrame.new(60, FLOOR_Y + 0.9, -102), ACCENT, Enum.Material.Slate)

local mantleZ = { -125, -143, -161 }
local mantleHeights = { 2.2, 3.6, 5.2 }
for index, height in mantleHeights do
	part(
		"MantleWall" .. index,
		Vector3.new(14, height, 2.2),
		CFrame.new(60, FLOOR_Y + height * 0.5, mantleZ[index]),
		PLATFORM,
		Enum.Material.Slate
	)
end
mountedSign("MANTLE / VAULT", Vector3.new(60, 9, -88), Vector3.new(0, 0, 1), Vector3.new(14, 4, 0.35), COL_MOVE)

-- Прыжковая трасса: рамп, четыре платформы с разрывами 7 / 9 / 11.
ramp(0, -300, -318, FLOOR_Y, 7, 16)
part("Jump1", Vector3.new(16, 1, 14), CFrame.new(0, 6.5, -325), PLATFORM, Enum.Material.Slate)
part("Jump2", Vector3.new(14, 1, 12), CFrame.new(0, 6.5, -345), PLATFORM, Enum.Material.Slate)
part("Jump3", Vector3.new(12, 1, 12), CFrame.new(0, 7.5, -366), PLATFORM, Enum.Material.Slate)
part("Jump4", Vector3.new(10, 1, 12), CFrame.new(0, 7.5, -389), PLATFORM, Enum.Material.Slate)
part("JumpLanding", Vector3.new(20, 1, 18), CFrame.new(0, 7.5, -407), PLATFORM, Enum.Material.Slate)
mountedSign(
	"JUMP COURSE\nGAPS 7 / 9 / 11",
	Vector3.new(18, 8, -312),
	Vector3.new(0, 0, 1),
	Vector3.new(12, 4, 0.35),
	COL_MOVE
)
mountedSign("SLIDE JUMP", Vector3.new(16, 10, -385), Vector3.new(0, 0, 1), Vector3.new(10, 3.2, 0.35), COL_MOVE)

-- Вышка для дайва.
ramp(40, -300, -320, FLOOR_Y, 10, 10)
part("DivePlatform", Vector3.new(18, 1, 24), CFrame.new(40, 9.5, -333), PLATFORM, Enum.Material.Slate)
mountedSign("DIVE", Vector3.new(54, 12, -322), Vector3.new(0, 0, 1), Vector3.new(8, 3.2, 0.35), COL_MOVE)

-- Склоны 15 и 35 градусов.
ramp(-45, -250, -280, FLOOR_Y, 8.6, 12)
part("SlopeTop15", Vector3.new(12, 1, 16), CFrame.new(-45, 8.1, -288), PLATFORM, Enum.Material.Slate)
mountedSign("15 DEG", Vector3.new(-60, 6, -250), Vector3.new(0, 0, 1), Vector3.new(8, 3.2, 0.35), COL_MOVE)

ramp(-45, -330, -350, FLOOR_Y, 14.6, 12)
part("SlopeTop35", Vector3.new(12, 1, 16), CFrame.new(-45, 14.1, -358), PLATFORM, Enum.Material.Slate)
mountedSign("35 DEG", Vector3.new(-60, 7, -330), Vector3.new(0, 0, 1), Vector3.new(8, 3.2, 0.35), COL_MOVE)

-- ============================================================
-- GUNPLAY (запад)
-- ============================================================
part("GunplayFloor", Vector3.new(248, 0.6, 180), CFrame.new(-196, 0.3, 0), GUN_FLOOR, Enum.Material.DiamondPlate)

railAlongZ("GunRailWest", -320, -90, 90)
railAlongX("GunRailNorth", -90, -320, -72)
railAlongX("GunRailSouth", 90, -320, -72)
railAlongZ("GunRailEastNorth", -72, -90, -68)
railAlongZ("GunRailEastMid", -72, -52, 52)
railAlongZ("GunRailEastSouth", -72, 68, 90)

-- Короткий мост в COMBAT, чтобы не возвращаться через хаб.
part("BridgeGunCombat", Vector3.new(8, 0.6, 16), CFrame.new(-68, 0.32, 60), HUB_FLOOR, Enum.Material.Pavement)
part("BridgeGunCombatTint", Vector3.new(8, 0.06, 16), CFrame.new(-68, 0.65, 60), COL_FIGHT, nil, false)
railAlongX("BridgeGunCombatNorth", 52, -72, -64)
railAlongX("BridgeGunCombatSouth", 68, -72, -64)

mountedSign("GUNPLAY", Vector3.new(-76, 10, 0), Vector3.new(1, 0, 0), Vector3.new(22, 5, 0.5), COL_GUN)
part("ShooterPad", Vector3.new(16, 0.06, 16), CFrame.new(-128, 0.63, 0), COL_GUN, nil, false)

-- Мишени на 35 / 70 / 110 / 150 студов от стрелковой площадки.
targetDummy(-165, -80)
targetDummy(-195, -70)
targetDummy(-235, 15)
targetDummy(-275, -80)

-- Полоса пробития: три стены разной толщины, за каждой мишень.
local penetrationLanes = {
	{ x = -170, z = 35, depth = 0.5 },
	{ x = -185, z = 55, depth = 1.0 },
	{ x = -200, z = 75, depth = 2.0 },
}
for _, lane in penetrationLanes do
	local wall = part(
		"PenetrableWall",
		Vector3.new(lane.depth, 8, 10),
		CFrame.new(lane.x, 4.6, lane.z),
		Color3.fromRGB(116, 121, 132),
		Enum.Material.Metal
	)
	wall:SetAttribute("Penetrable", true)
	wall:SetAttribute("PenetrationDepth", lane.depth)
	targetDummy(-215, lane.z)
	plaque(
		string.format("PEN %.1f", lane.depth),
		Vector3.new(lane.x + lane.depth * 0.5 + 0.25, 6.8, lane.z),
		Vector3.new(1, 0, 0),
		Vector3.new(8.5, 3, 0.3),
		COL_GUN
	)
end

-- Стена для просмотра паттерна отдачи. F7 на клиенте очищает отметины.
part(
	"PatternWall",
	Vector3.new(0.6, 18, 26),
	CFrame.new(-292, 9.6, -50),
	Color3.fromRGB(52, 56, 68),
	Enum.Material.Concrete
)
plaque("PATTERN WALL\nF7 CLEAR", Vector3.new(-291.5, 13, -50), Vector3.new(1, 0, 0), Vector3.new(16, 5, 0.3), COL_GUN)

-- ============================================================
-- DAMAGE (восток)
-- ============================================================
part("DamageFloor", Vector3.new(228, 0.6, 200), CFrame.new(186, 0.3, 0), DMG_FLOOR, Enum.Material.Slate)

railAlongZ("DamageRailWestNorth", 72, -100, -68)
railAlongZ("DamageRailWestMid", 72, -52, 52)
railAlongZ("DamageRailWestSouth", 72, 68, 100)
railAlongZ("DamageRailEast", 300, -100, 100)
railAlongX("DamageRailNorth", -100, 72, 300)
railAlongX("DamageRailSouth", 100, 72, 300)

-- Короткий мост в COMBAT.
part("BridgeDamageCombat", Vector3.new(8, 0.6, 16), CFrame.new(68, 0.32, 60), HUB_FLOOR, Enum.Material.Pavement)
part("BridgeDamageCombatTint", Vector3.new(8, 0.06, 16), CFrame.new(68, 0.65, 60), COL_FIGHT, nil, false)
railAlongX("BridgeDamageCombatNorth", 52, 64, 72)
railAlongX("BridgeDamageCombatSouth", 68, 64, 72)

mountedSign(
	"DAMAGE LAB\nSPIKES / HEAL",
	Vector3.new(76, 10, 0),
	Vector3.new(-1, 0, 0),
	Vector3.new(22, 5, 0.5),
	COL_DMG
)
healPad(Vector3.new(122, 0, 0))

local damagePads = {
	{ x = 165, z = -55, damage = 5, color = Color3.fromRGB(170, 180, 195) },
	{ x = 165, z = 0, damage = 10, color = Color3.fromRGB(230, 210, 80) },
	{ x = 165, z = 55, damage = 25, color = Color3.fromRGB(240, 150, 60) },
	{ x = 235, z = -55, damage = 50, color = Color3.fromRGB(240, 90, 60) },
	{ x = 235, z = 0, damage = 100, color = Color3.fromRGB(220, 40, 40) },
	{ x = 235, z = 55, damage = 300, color = Color3.fromRGB(130, 18, 24) },
}
for _, pad in damagePads do
	spikePad(Vector3.new(pad.x, 0, pad.z), pad.damage, pad.color)
end

-- ============================================================
-- COMBAT SANDBOX (юг)
-- ============================================================
part("CombatFloor", Vector3.new(128, 0.6, 254), CFrame.new(0, 0.3, 173), FIGHT_FLOOR, Enum.Material.Cobblestone)

railAlongZ("CombatRailWestNorth", -64, 46, 52)
railAlongZ("CombatRailWestSouth", -64, 68, 300)
railAlongZ("CombatRailEastNorth", 64, 46, 52)
railAlongZ("CombatRailEastSouth", 64, 68, 300)
railAlongX("CombatRailSouth", 300, -64, 64)
railAlongX("CombatRailNorthLeft", 46, -64, -12)
railAlongX("CombatRailNorthRight", 46, 12, 64)

mountedSign("COMBAT", Vector3.new(0, 10, 50), Vector3.new(0, 0, -1), Vector3.new(22, 5, 0.5), COL_FIGHT)

part("CoverBoxA", Vector3.new(18, 6, 18), CFrame.new(-45, FLOOR_Y + 3, 160), PLATFORM, Enum.Material.Slate)
part("CoverBoxB", Vector3.new(14, 4, 14), CFrame.new(40, FLOOR_Y + 2, 145), PLATFORM, Enum.Material.Slate)
part("CoverLowWall", Vector3.new(34, 3, 2), CFrame.new(10, FLOOR_Y + 1.5, 185), PLATFORM, Enum.Material.Slate)

ramp(-50, 205, 220, FLOOR_Y, 4.6, 10)
part("CombatPlatform", Vector3.new(24, 1, 30), CFrame.new(-50, 4.1, 235), PLATFORM, Enum.Material.Slate)

targetDummy(-50, 270)
targetDummy(0, 275)
targetDummy(50, 265)
