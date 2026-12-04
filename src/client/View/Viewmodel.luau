--!strict
-- Оружие в руках от первого лица.
-- Собрано из простых деталей, без внешних ассетов: серый прототип,
-- но с прикладом, магазином, прицелом и руками. Живёт только на клиенте,
-- другие игроки его не видят и оно ни с чем не сталкивается.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

export type Info = {
	speed: number,
	grounded: boolean,
	sprinting: boolean,
	sliding: boolean,
	verticalVelocity: number,
}

export type Handle = {
	setState: (info: Info) -> (),
}

local Viewmodel = {}

local METAL = Color3.fromRGB(44, 45, 50)
local POLYMER = Color3.fromRGB(66, 68, 74)
local DARK = Color3.fromRGB(24, 25, 28)
local ACCENT = Color3.fromRGB(214, 84, 38)
local GLOVE = Color3.fromRGB(32, 32, 36)
local LENS = Color3.fromRGB(110, 225, 255)

local function makePart(
	model: Model,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model

	return part
end

local function at(position: Vector3, rotation: Vector3?): CFrame
	local cframe = CFrame.new(position)
	if rotation then
		cframe = cframe * CFrame.Angles(rotation.X, rotation.Y, rotation.Z)
	end

	return cframe
end

local function build(): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "ViewModel"

	-- Ствол смотрит в -Z, вправо +X, вверх +Y.
	local receiver =
		makePart(model, "Receiver", Vector3.new(0.17, 0.21, 0.66), at(Vector3.new(0, 0, 0)), METAL, Enum.Material.Metal)

	makePart(model, "Rail", Vector3.new(0.09, 0.03, 0.52), at(Vector3.new(0, 0.115, -0.03)), DARK)
	makePart(model, "Handguard", Vector3.new(0.14, 0.15, 0.36), at(Vector3.new(0, 0.005, -0.46)), POLYMER)
	makePart(model, "Barrel", Vector3.new(0.06, 0.06, 0.4), at(Vector3.new(0, 0.02, -0.78)), METAL, Enum.Material.Metal)
	makePart(
		model,
		"Muzzle",
		Vector3.new(0.085, 0.085, 0.07),
		at(Vector3.new(0, 0.02, -0.99)),
		DARK,
		Enum.Material.Metal
	)
	makePart(
		model,
		"Magazine",
		Vector3.new(0.1, 0.3, 0.16),
		at(Vector3.new(0, -0.235, -0.02), Vector3.new(math.rad(14), 0, 0)),
		POLYMER
	)
	makePart(
		model,
		"Grip",
		Vector3.new(0.09, 0.21, 0.13),
		at(Vector3.new(0, -0.185, 0.22), Vector3.new(math.rad(-18), 0, 0)),
		POLYMER
	)
	makePart(model, "Stock", Vector3.new(0.09, 0.13, 0.26), at(Vector3.new(0, -0.005, 0.4)), METAL, Enum.Material.Metal)
	makePart(model, "Accent", Vector3.new(0.178, 0.03, 0.12), at(Vector3.new(0, -0.02, 0.14)), ACCENT)
	makePart(model, "SightBase", Vector3.new(0.06, 0.03, 0.16), at(Vector3.new(0, 0.135, -0.08)), DARK)
	makePart(
		model,
		"SightBody",
		Vector3.new(0.085, 0.09, 0.12),
		at(Vector3.new(0, 0.185, -0.08)),
		DARK,
		Enum.Material.Metal
	)

	local lens = makePart(
		model,
		"SightLens",
		Vector3.new(0.05, 0.05, 0.012),
		at(Vector3.new(0, 0.185, -0.142)),
		LENS,
		Enum.Material.Neon
	)
	lens.Transparency = 0.25

	-- Руки: тёмные перчатки, чтобы прототип не выглядел голым.
	makePart(
		model,
		"RightHand",
		Vector3.new(0.11, 0.14, 0.13),
		at(Vector3.new(0.015, -0.21, 0.24), Vector3.new(math.rad(-18), 0, 0)),
		GLOVE
	)
	makePart(
		model,
		"RightArm",
		Vector3.new(0.12, 0.12, 0.4),
		at(Vector3.new(0.1, -0.38, 0.4), Vector3.new(math.rad(-18), math.rad(10), 0)),
		GLOVE
	)
	makePart(model, "LeftHand", Vector3.new(0.11, 0.11, 0.15), at(Vector3.new(-0.015, -0.07, -0.46)), GLOVE)
	makePart(
		model,
		"LeftArm",
		Vector3.new(0.12, 0.12, 0.52),
		at(Vector3.new(-0.17, -0.3, -0.1), Vector3.new(math.rad(-28), math.rad(-16), 0)),
		GLOVE
	)

	model.PrimaryPart = receiver

	return model, receiver
end

function Viewmodel.start(): Handle
	local camera = Workspace.CurrentCamera
	local model = build()
	model.Parent = camera

	local state: Info = {
		speed = 0,
		grounded = true,
		sprinting = false,
		sliding = false,
		verticalVelocity = 0,
	}

	-- Базовое положение в пространстве камеры: чуть справа и ниже центра.
	local base = CFrame.new(0.38, -0.34, -1.15) * CFrame.Angles(0, math.rad(3), 0)
	local slidePose = CFrame.new(0, -0.045, 0.05) * CFrame.Angles(math.rad(2), 0, math.rad(12))
	local sprintPose = CFrame.new(-0.02, 0.012, 0.02) * CFrame.Angles(math.rad(3), math.rad(-5), 0)

	local sway = CFrame.new()
	local phase = 0
	local landDip = 0
	local slideBlend = 0
	local sprintBlend = 0
	local wasGrounded = true

	RunService:BindToRenderStep("Viewmodel", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
		local currentCamera = Workspace.CurrentCamera
		if not currentCamera then
			return
		end

		if model.Parent ~= currentCamera then
			model.Parent = currentCamera
		end

		-- Покачивание от мыши.
		local delta = UserInputService:GetMouseDelta()
		local targetSway = CFrame.Angles(
			math.clamp(-delta.Y * 0.0016, -0.07, 0.07),
			math.clamp(-delta.X * 0.0016, -0.07, 0.07),
			math.clamp(-delta.X * 0.0011, -0.06, 0.06)
		)
		sway = sway:Lerp(targetSway, 1 - math.exp(-14 * dt))

		-- Плавные переходы поз.
		slideBlend += ((if state.sliding then 1 else 0) - slideBlend) * (1 - math.exp(-10 * dt))
		local sprintTarget = if state.sprinting and state.grounded and not state.sliding then 1 else 0
		sprintBlend += (sprintTarget - sprintBlend) * (1 - math.exp(-8 * dt))

		-- Просадка при приземлении.
		if state.grounded and not wasGrounded then
			landDip = math.clamp(state.verticalVelocity * 0.0018, -0.07, 0)
		end
		wasGrounded = state.grounded
		landDip += (0 - landDip) * (1 - math.exp(-12 * dt))

		-- Покачивание при беге.
		local speedFactor = math.clamp(state.speed / Tuning.WalkSpeed, 0, 1.6)
		phase += dt * (if state.grounded then 5 + state.speed * 0.45 else 2)

		local bobX = math.cos(phase) * 0.006 * speedFactor
		local bobY = math.sin(phase * 2) * 0.004 * speedFactor

		local pose = base * sway * CFrame.new(bobX, bobY + landDip, 0)
		pose = pose * CFrame.new():Lerp(slidePose, slideBlend)
		pose = pose * CFrame.new():Lerp(sprintPose, sprintBlend)

		model:PivotTo(currentCamera.CFrame * pose)
	end)

	return {
		setState = function(info: Info)
			state = info
		end,
	}
end

return Viewmodel
