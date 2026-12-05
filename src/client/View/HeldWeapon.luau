--!strict
-- Чистый viewmodel оружия из assets. Без сцен Workspace и без рук.
-- Модель: ReplicatedStorage.Assets.HoneyBadger.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = ReplicatedStorage:WaitForChild("Assets")

export type Built = {
	model: Model,
	receiver: BasePart,
	muzzle: BasePart,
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
	local template = Assets:FindFirstChild(assetName or "HoneyBadger")
	if not template or not template:IsA("Model") then
		return nil
	end

	local model = template:Clone() :: Model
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
		model:Destroy()
		return nil
	end

	model:ScaleTo(TARGET_LENGTH / longest)

	local bboxCF, bboxSize = model:GetBoundingBox()
	if bboxSize.X > bboxSize.Z then
		model:PivotTo(bboxCF * CFrame.Angles(0, math.rad(90), 0))
	elseif bboxSize.Y > bboxSize.Z then
		model:PivotTo(bboxCF * CFrame.Angles(math.rad(90), 0, 0))
	end

	model:PivotTo(CFrame.new())

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.1, 0.1, 0.1)
	root.Transparency = 1
	root.CFrame = CFrame.new()
	preparePart(root)
	root.Parent = model
	model.PrimaryPart = root

	local _, finalSize = model:GetBoundingBox()
	local muzzle = Instance.new("Part")
	muzzle.Name = "MuzzlePoint"
	muzzle.Size = Vector3.new(0.02, 0.02, 0.02)
	muzzle.Transparency = 1
	muzzle.CFrame = CFrame.new(0, 0.02, -finalSize.Z * 0.5)
	preparePart(muzzle)
	muzzle.Parent = model

	return {
		model = model,
		receiver = root,
		muzzle = muzzle,
	}
end

return HeldWeapon
