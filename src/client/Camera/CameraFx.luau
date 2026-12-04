--!strict
-- Камера: первый вид, FOV на разгон и слайд, наклон и просадка на слайде.
-- Работает после стандартной камеры, поэтому может её донастроить.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

local CameraFx = {}

local humanoid: Humanoid? = nil
local currentFov = Tuning.BaseFov
local currentDrop = 0
local currentRoll = 0
local targetFov = Tuning.BaseFov
local targetDrop = 0
local targetRoll = 0

local function approach(current: number, target: number, speed: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

function CameraFx.start(player: Player)
	if Tuning.ForceFirstPerson then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	end

	RunService:BindToRenderStep("CameraFx", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		currentFov = approach(currentFov, targetFov, Tuning.FovLerp, dt)
		camera.FieldOfView = currentFov

		currentRoll = approach(currentRoll, targetRoll, Tuning.RollLerp, dt)
		if math.abs(currentRoll) > 1e-4 then
			camera.CFrame = camera.CFrame * CFrame.Angles(0, 0, currentRoll)
		end

		currentDrop = approach(currentDrop, targetDrop, Tuning.DropLerp, dt)
		if humanoid then
			humanoid.CameraOffset = Vector3.new(0, -currentDrop, 0)
		end
	end)
end

function CameraFx.setHumanoid(value: Humanoid?)
	humanoid = value
end

function CameraFx.setTarget(fov: number, drop: number, roll: number)
	targetFov = fov
	targetDrop = drop
	targetRoll = roll
end

return CameraFx
