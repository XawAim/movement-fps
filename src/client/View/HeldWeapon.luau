--!strict
-- Чистый viewmodel оружия из assets. Без сцен Workspace и без рук.
-- Модель: ReplicatedStorage.Assets.HoneyBadger.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TestGuns = require(Shared:WaitForChild("Weapons"):WaitForChild("TestGuns"))

local function findTemplate(assetName: string): Model?
	local names = { assetName }
	for _, gun in TestGuns do
		if gun.asset == assetName or gun.id == assetName then
			table.insert(names, gun.display)
			for _, alias in gun.aliases do
				table.insert(names, alias)
			end
		end
	end
	for _, name in names do
		local found = Assets:FindFirstChild(name)
		if found and found:IsA("Model") then
			return found
		end
	end

	-- Импортированные через 3D Importer модели могут лежать не прямыми
	-- детьми Workspace, а внутри папок/групп.
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("Model") then
			for _, name in names do
				if string.lower(descendant.Name) == string.lower(name) then
					return descendant
				end
			end
		end
	end

	-- Если модели перенесли в ReplicatedStorage вручную.
	for _, descendant in ReplicatedStorage:GetDescendants() do
		if descendant:IsA("Model") then
			for _, name in names do
				if string.lower(descendant.Name) == string.lower(name) then
					return descendant
				end
			end
		end
	end
	return nil
end

local OPTIONAL_PARTS = {
	"sight",
	"scope",
	"optic",
	"muzzle",
	"suppressor",
	"brake",
	"extended",
	"xmag",
	"drum",
	"bipod",
	"laser",
	"underbarrel",
	"grenade",
	"bullet",
}

local function stripOptionalParts(model: Model, preserve: boolean)
	if preserve then
		return
	end
	local parts: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end

	local removable: { BasePart } = {}
	for _, part in parts do
		local lower = string.lower(part.Name)
		for _, pattern in OPTIONAL_PARTS do
			if string.find(lower, pattern, 1, true) then
				table.insert(removable, part)
				break
			end
		end
	end

	-- Не оставляем пустую базовую модель: если фильтр съедает всё,
	-- лучше показать исходник, чем невидимый ствол.
	if #parts - #removable < 1 then
		return
	end
	for _, part in removable do
		part:Destroy()
	end
end

export type Built = {
	model: Model,
	receiver: BasePart,
	muzzle: BasePart,
	aimPoint: BasePart?,
}

local HeldWeapon = {}

local TARGET_LENGTH = 1.9

local function preparePart(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.Locked = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

function HeldWeapon.build(assetName: string?): Built?
	local template = findTemplate(assetName or "HoneyBadger")
	if not template then
		return nil
	end

	template.Archivable = true
	local model = template:Clone() :: Model?
	if not model then
		warn("[HeldWeapon] clone failed for " .. template:GetFullName())
		return nil
	end

	local preserveAttachments = string.find(string.lower(template.Name), "arx", 1, true) ~= nil
		or string.find(string.lower(template.Name), "beretta", 1, true) ~= nil

	-- Импортёр принёс Model.Scale ≈ 5.55. Model:ScaleTo задаёт
	-- абсолютный масштаб, поэтому цель надо умножать на текущий Scale,
	-- иначе ствол ужимается в ~0.35 студа.
	local importedScale = model:GetScale()

	-- Импортированные маркеры ARX приехали отдельными Model с дикими
	-- координатами и раздували bbox. Их пересоберём по реальным частям.
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Model") and (descendant.Name == "AimPoint" or descendant.Name == "MuzzlePoint") then
			descendant:Destroy()
		end
	end

	local before = 0
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			before += 1
		end
	end
	stripOptionalParts(model, preserveAttachments)
	local after = 0
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			after += 1
		end
	end
	print(string.format("[HeldWeapon] %s parts %d -> %d", template.Name, before, after))
	model.Name = "HeldWeapon"
	model.PrimaryPart = nil

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			preparePart(descendant)
		end
	end

	local _, size = model:GetBoundingBox()
	local longest = math.max(size.X, math.max(size.Y, size.Z))
	if longest < 1e-3 then
		warn("[HeldWeapon] zero bbox for " .. template.Name)
		model:Destroy()
		return nil
	end

	model:ScaleTo(TARGET_LENGTH / longest * importedScale)

	print(string.format("[HeldWeapon] %s raw size=%s", template.Name, tostring(size)))
	local bboxCF, bboxSize = model:GetBoundingBox()
	if bboxSize.X > bboxSize.Z then
		model:PivotTo(bboxCF * CFrame.Angles(0, math.rad(90), 0))
	elseif bboxSize.Y > bboxSize.Z then
		model:PivotTo(bboxCF * CFrame.Angles(math.rad(90), 0, 0))
	end

	model:PivotTo(CFrame.new())
	-- HoneyBadger и ARX приходят стволом назад после авто-ориентации.
	if template.Name == "HoneyBadger" or preserveAttachments then
		model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.pi, 0))
	end

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.1, 0.1, 0.1)
	root.Transparency = 1
	root.CFrame = CFrame.new()
	preparePart(root)
	root.Parent = model
	model.PrimaryPart = root

	local finalCF, finalSize = model:GetBoundingBox()
	print(
		string.format(
			"[HeldWeapon] %s final pos=%s size=%s",
			template.Name,
			tostring(finalCF.Position),
			tostring(finalSize)
		)
	)
	local function firstPartUnder(containerName: string): BasePart?
		local container = model:FindFirstChild(containerName, true)
		if not container then
			return nil
		end
		if container:IsA("BasePart") then
			return container
		end
		for _, descendant in container:GetDescendants() do
			if descendant:IsA("BasePart") then
				return descendant
			end
		end
		return nil
	end

	local rearSight = firstPartUnder("RearSight")
	local importedAim = model:FindFirstChild("AimPoint", true)
	local aimPart: BasePart? = nil
	if importedAim and importedAim:IsA("BasePart") then
		aimPart = importedAim
		preparePart(aimPart)
		aimPart.Transparency = 1
	elseif rearSight then
		local aimPos = rearSight.Position
		local marker = Instance.new("Part")
		marker.Name = "AimPoint"
		marker.Size = Vector3.new(0.02, 0.02, 0.02)
		marker.Transparency = 1
		marker.CFrame = CFrame.new(aimPos)
		preparePart(marker)
		marker.Parent = model
		aimPart = marker
	end

	local barrelTemplate = model:FindFirstChild("Barrel", true)
	local importedMuzzle = model:FindFirstChild("MuzzlePoint", true)
	local muzzle: BasePart
	local muzzlePos: Vector3? = nil
	local reference = if rearSight then rearSight.Position else Vector3.zero
	if importedMuzzle and importedMuzzle:IsA("BasePart") then
		muzzle = importedMuzzle
		preparePart(muzzle)
		muzzle.Transparency = 1
	else
		if barrelTemplate then
			for _, part in barrelTemplate:GetDescendants() do
				if part:IsA("BasePart") then
					local axis = part.CFrame:VectorToWorldSpace(Vector3.new(0, 0, 1))
					local half = part.Size.Z * 0.5
					for _, candidate in { part.Position + axis * half, part.Position - axis * half } do
						if
							muzzlePos == nil
							or (candidate - reference).Magnitude > (muzzlePos - reference).Magnitude
						then
							muzzlePos = candidate
						end
					end
				end
			end
		end
		if muzzlePos then
			muzzle = Instance.new("Part")
			muzzle.Name = "MuzzlePoint"
			muzzle.Size = Vector3.new(0.02, 0.02, 0.02)
			muzzle.Transparency = 1
			muzzle.CFrame = CFrame.new(muzzlePos)
			preparePart(muzzle)
			muzzle.Parent = model
		else
			muzzle = Instance.new("Part")
			muzzle.Name = "MuzzlePoint"
			muzzle.Size = Vector3.new(0.02, 0.02, 0.02)
			muzzle.Transparency = 1
			muzzle.CFrame = CFrame.new(0, 0.02, -finalSize.Z * 0.5)
			preparePart(muzzle)
			muzzle.Parent = model
		end
	end

	return {
		model = model,
		receiver = root,
		muzzle = muzzle,
		aimPoint = aimPart,
	}
end

return HeldWeapon
