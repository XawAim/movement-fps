--!strict
-- Arena — базовая TDM-карта, вдохновлённая Arena из Roblox Rivals.
-- Зеркальная и симметричная: одинаковые спавны напротив друг друга,
-- центральное укрытие, боковые платформы с рампами с обеих сторон.
-- Без динамических объектов: только геометрия, укрытия и точки обзора.
--
-- Карта строится отдельно от тестового полигона (offset по X), чтобы
-- TestArena и Arena могли существовать одновременно.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local MapCatalog = require(Shared:WaitForChild("MapCatalog"))

local map = MapCatalog.get("arena")
assert(map, "[TdmArena] arena metadata is missing")

local valid, reason = Contracts.MapMetadata.validate(map)
assert(valid, "[TdmArena] invalid map metadata: " .. tostring(reason))

local origin = MapCatalog.arenaOrigin
local ORIGIN = CFrame.new(origin.x, origin.y, origin.z)

local FLOOR = Color3.fromRGB(82, 86, 98)
local WALL = Color3.fromRGB(66, 70, 80)
local PLATFORM = Color3.fromRGB(100, 106, 118)
local RAIL = Color3.fromRGB(140, 146, 160)
local CRATE = Color3.fromRGB(138, 108, 72)
local CENTER = Color3.fromRGB(108, 112, 124)
local ACCENT = Color3.fromRGB(232, 108, 52)
local TEAM_A = Color3.fromRGB(196, 64, 58)
local TEAM_B = Color3.fromRGB(62, 112, 214)

local old = Workspace:FindFirstChild("TdmArena")
if old then
	old:Destroy()
end

local folder = Instance.new("Folder")
folder.Name = "TdmArena"
folder:SetAttribute("MapId", map.id)
folder.Parent = Workspace

local function part(
	name: string,
	size: Vector3,
	localCFrame: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = ORIGIN * localCFrame
	instance.Color = color
	instance.Material = material or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = if collide == nil then true else collide
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = folder

	return instance
end

local function block(
	name: string,
	size: Vector3,
	x: number,
	y: number,
	z: number,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	return part(name, size, CFrame.new(x, y, z), color, material, collide)
end

-- Рампа между двумя точками по Z и Y.
local function ramp(x: number, zStart: number, zEnd: number, yStart: number, yEnd: number, width: number)
	local dz = zEnd - zStart
	local dy = yEnd - yStart
	local length = math.sqrt(dz * dz + dy * dy)
	local center = CFrame.new(x, (yStart + yEnd) * 0.5, (zStart + zEnd) * 0.5)

	local angle = math.atan2(dy, math.abs(dz))
	if zEnd > zStart then
		angle = -angle
	end

	part("Ramp", Vector3.new(width, 0.6, length), center * CFrame.Angles(angle, 0, 0), PLATFORM, Enum.Material.Slate)
end

-- ============================================================
-- ПОЛ И ВНЕШНИЕ СТЕНЫ
-- ============================================================
block("Floor", Vector3.new(160, 0.6, 260), 0, 0.3, 0, FLOOR, Enum.Material.Pavement)

local WALL_HEIGHT = 14
block("WallWest", Vector3.new(1.5, WALL_HEIGHT, 260), -80, 0.6 + WALL_HEIGHT * 0.5, 0, WALL, Enum.Material.Concrete)
block("WallEast", Vector3.new(1.5, WALL_HEIGHT, 260), 80, 0.6 + WALL_HEIGHT * 0.5, 0, WALL, Enum.Material.Concrete)
block("WallNorth", Vector3.new(160, WALL_HEIGHT, 1.5), 0, 0.6 + WALL_HEIGHT * 0.5, -130, WALL, Enum.Material.Concrete)
block("WallSouth", Vector3.new(160, WALL_HEIGHT, 1.5), 0, 0.6 + WALL_HEIGHT * 0.5, 130, WALL, Enum.Material.Concrete)

-- ============================================================
-- СПАВНЫ: одинаковые комнаты, отличаются только цветом команды
-- ============================================================
local function spawnRoom(z: number, color: Color3, suffix: string)
	block("SpawnPad" .. suffix, Vector3.new(26, 0.1, 26), 0, 0.65, z, color, Enum.Material.Neon, false)
	block("SpawnSideLeft" .. suffix, Vector3.new(1.2, 8, 44), -22, 4.6, z, color, Enum.Material.Concrete)
	block("SpawnSideRight" .. suffix, Vector3.new(1.2, 8, 44), 22, 4.6, z, color, Enum.Material.Concrete)

	-- Крыша спавна закрывает верхний обзор с платформ.
	block("SpawnRoof" .. suffix, Vector3.new(46, 0.5, 46), 0, 8.85, z, WALL, Enum.Material.Concrete)

	-- Две коробки на выходе из спавна: не дают смотреть через всю карту.
	local towardCenter = if z < 0 then 1 else -1
	block(
		"SpawnCoverLeft" .. suffix,
		Vector3.new(10, 4, 8),
		-12,
		2.6,
		z + towardCenter * 28,
		CRATE,
		Enum.Material.WoodPlanks
	)
	block(
		"SpawnCoverRight" .. suffix,
		Vector3.new(10, 4, 8),
		12,
		2.6,
		z + towardCenter * 28,
		CRATE,
		Enum.Material.WoodPlanks
	)
end

spawnRoom(-108, TEAM_A, "A")
spawnRoom(108, TEAM_B, "B")

-- ============================================================
-- ЦЕНТР: укрытие, которое рвёт линию спавн-спавн
-- ============================================================
block("CenterBlock", Vector3.new(18, 5, 14), 0, 3.1, 0, CENTER, Enum.Material.Concrete)
block("CenterTrim", Vector3.new(18.4, 0.35, 14.4), 0, 5.75, 0, ACCENT, Enum.Material.SmoothPlastic, false)

block("MidWallNorth", Vector3.new(22, 3, 2), 0, 2.1, -45, PLATFORM, Enum.Material.Concrete)
block("MidWallSouth", Vector3.new(22, 3, 2), 0, 2.1, 45, PLATFORM, Enum.Material.Concrete)

for _, x in { -22, 22 } do
	for _, z in { -28, 28 } do
		block("MidCrate", Vector3.new(8, 4, 8), x, 2.6, z, CRATE, Enum.Material.WoodPlanks)
	end
end

-- ============================================================
-- БОКОВЫЕ ПЛАТФОРМЫ И РАМПЫ (высокий уровень с обеих сторон)
-- ============================================================
for _, side in { -1, 1 } do
	local x = side * 48

	block("SidePlatform", Vector3.new(28, 1, 76), x, 10.1, 0, PLATFORM, Enum.Material.Slate)
	block("PlatformCrate", Vector3.new(10, 3, 10), x, 12.1, 0, CRATE, Enum.Material.WoodPlanks)
	block("PlatformRail", Vector3.new(0.4, 3, 76), side * 61.8, 12.1, 0, RAIL, Enum.Material.Metal)

	for _, z in { -30, 30 } do
		block("PlatformPost", Vector3.new(5, 9.5, 5), x, 5.35, z, WALL, Enum.Material.Concrete)
	end

	-- По рампе с каждого конца платформы: обе команды получают одинаковый доступ.
	ramp(x, -68, -38, 0.6, 10.6, 10)
	ramp(x, 68, 38, 0.6, 10.6, 10)
end

-- ============================================================
-- ВНЕШНИЕ ОБХОДЫ: узкие коридоры вдоль стен с укрытиями
-- ============================================================
for _, side in { -1, 1 } do
	local x = side * 71

	for _, z in { -55, 55 } do
		block("OuterWall", Vector3.new(2, 4, 14), x, 2.6, z, PLATFORM, Enum.Material.Concrete)
	end

	for _, z in { -20, 20 } do
		block("OuterCrate", Vector3.new(8, 4, 8), x, 2.6, z, CRATE, Enum.Material.WoodPlanks)
	end
end

-- ============================================================
-- МЕЛОЧЬ ДЛЯ ЧИТАЕМОСТИ
-- ============================================================
-- Тонкая полоса на полу: читается центральный маршрут.
block("MidStripe", Vector3.new(3, 0.06, 240), 0, 0.64, 0, ACCENT, Enum.Material.SmoothPlastic, false)
