--!strict
-- Метательный нож в правой руке: пока игрок держит G/кнопку, нож виден
-- так, будто его держат за лезвие (рукоять смотрит от ладони вверх-влево).
-- При отпускании — короткий замах/бросок вправо-вперёд, затем нож исчезает.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MeshRuntime = require(Shared:WaitForChild("MeshRuntime"))
local ThrowingKnifeConfig = require(Shared:WaitForChild("Weapons"):WaitForChild("ThrowingKnifeConfig"))

local KnifeViewModel = {}

local TARGET_LENGTH = 0.62
-- Если нож окажется развёрнут рукоятью к ладони — поменяй знак на -1.
local HANDLE_END_SIGN = 1

-- Позиция ладони справа-снизу; лезвие зажато в пальцах у ладони,
-- рукоять уходит вверх-влево к центру экрана.
local HOLD_POSITION = Vector3.new(0.36, -0.2, -0.58)
local HOLD_DIRECTION = Vector3.new(-0.58, 0.66, -0.42).Unit
local HOLD_ROLL = math.rad(28)

-- Точка броска: рука уходит вперёд-влево, нож разворачивается остриём вперёд.
local RELEASE_POSITION = Vector3.new(0.08, -0.06, -0.72)
local RELEASE_DIRECTION = Vector3.new(-0.16, 0.06, -1).Unit
local RELEASE_ROLL = math.rad(65)

local function poseFrom(position: Vector3, direction: Vector3, roll: number): CFrame
	local dir = direction.Unit * HANDLE_END_SIGN
	-- lookAt смотрит -Z, поэтому целимся в -(направление рукояти), чтобы +Z смотрел вдоль рукояти.
	return CFrame.lookAt(position, position - dir) * CFrame.Angles(0, 0, roll)
end

local HOLD_POSE = poseFrom(HOLD_POSITION, HOLD_DIRECTION, HOLD_ROLL)

local function findTemplate(): Model?
	local direct = Assets:FindFirstChild("ThrowingKnife")
	if direct and direct:IsA("Model") then
		return direct
	end
	for _, descendant in Assets:GetDescendants() do
		if descendant:IsA("Model") and string.find(string.lower(descendant.Name), "knife", 1, true) then
			return descendant
		end
	end
	return nil
end

local function prepareModel(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
			descendant.Massless = true
			descendant.Locked = true
		end
	end

	local _, size = model:GetBoundingBox()
	local longest = math.max(size.X, math.max(size.Y, size.Z))
	if longest > 1e-3 then
		model:ScaleTo(model:GetScale() * (TARGET_LENGTH / longest))
	end
	local centerCf = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() - centerCf.Position)
	model.Name = "KnifeViewModel"
end

local function easeOutCubic(t: number): number
	local clamped = math.clamp(t, 0, 1)
	local inv = 1 - clamped
	return 1 - inv * inv * inv
end

export type Handle = {
	hold: () -> (),
	release: (onFinished: (() -> ())?) -> (),
	stop: () -> (),
	destroy: () -> (),
	isHolding: () -> boolean,
}

function KnifeViewModel.start(): Handle?
	local template = findTemplate()
	if not template then
		return nil
	end

	template.Archivable = true
	local cloned = template:Clone()
	if not cloned or not cloned:IsA("Model") then
		return nil
	end
	local model = cloned :: Model
	-- Живой синк Rojo не приносит меши (серые кубы) — догружаем геометрию
	-- до расчёта bbox/масштаба.
	MeshRuntime.apply(model, template.Name)
	prepareModel(model)

	local holding = false
	local releasing = false
	local releaseElapsed = 0
	local releaseCallbacks: { () -> () } = {}
	local holdStartedAt = 0

	local function hide()
		if model.Parent then
			model.Parent = nil
		end
	end
	hide()

	local function finishRelease()
		releasing = false
		releaseElapsed = 0
		hide()
		local callbacks = releaseCallbacks
		releaseCallbacks = {}
		for _, callback in callbacks do
			callback()
		end
	end

	local handle: Handle = {
		hold = function()
			if releasing then
				return
			end
			if holding then
				return
			end
			holding = true
			holdStartedAt = os.clock()
		end,
		release = function(onFinished: (() -> ())?)
			if not holding then
				return
			end
			holding = false
			releasing = true
			releaseElapsed = 0
			if onFinished then
				table.insert(releaseCallbacks, onFinished)
			end
		end,
		stop = function()
			holding = false
			releasing = false
			releaseElapsed = 0
			releaseCallbacks = {}
			hide()
		end,
		destroy = function()
			handle.stop()
			RunService:UnbindFromRenderStep("KnifeViewModel")
			model:Destroy()
		end,
		isHolding = function(): boolean
			return holding
		end,
	}

	RunService:BindToRenderStep("KnifeViewModel", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
		if not holding and not releasing then
			hide()
			return
		end

		local ok, err = pcall(function()
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			if model.Parent ~= camera then
				model.Parent = camera
			end

			if holding then
				-- Лёгкое дыхание/покачивание удерживаемого ножа.
				local t = os.clock() - holdStartedAt
				local bob = math.sin(t * 3.2) * 0.006
				local sway = math.sin(t * 2.1) * math.rad(1.6)
				local pose = HOLD_POSE * CFrame.new(0, bob, 0) * CFrame.Angles(0, 0, sway)
				model:PivotTo(camera.CFrame * pose)
				return
			end

			releaseElapsed += dt
			local throwSeconds = ThrowingKnifeConfig.ThrowSeconds
			if releaseElapsed >= throwSeconds then
				finishRelease()
				return
			end

			-- Быстрый хлёсткий бросок: резкий уход вперёд-влево с разворотом.
			local t = easeOutCubic(releaseElapsed / throwSeconds)
			local arc = math.sin(math.clamp(releaseElapsed / throwSeconds, 0, 1) * math.pi) * 0.05
			local position = HOLD_POSITION:Lerp(RELEASE_POSITION, t) + Vector3.new(0, arc, 0)
			local direction = HOLD_DIRECTION:Lerp(RELEASE_DIRECTION, t)
			local roll = HOLD_ROLL + (RELEASE_ROLL - HOLD_ROLL) * t
			local pose = poseFrom(position, direction, roll)
			model:PivotTo(camera.CFrame * pose)
		end)
		if not ok then
			warn("[KnifeViewModel] " .. tostring(err))
			finishRelease()
		end
	end)

	return handle
end

return KnifeViewModel
