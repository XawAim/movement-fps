--!strict
-- Камера: первый и третий вид, FOV на разгон и слайд, наклон, просадка,
-- кик при приземлении. Работает после стандартной камеры.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

local CameraFx = {}

local player: Player? = nil
local humanoid: Humanoid? = nil

local thirdPerson = false
local currentFov = Tuning.BaseFov
local targetFov = Tuning.BaseFov
local currentDrop = 0
local targetDrop = 0
local currentRoll = 0
local targetRoll = 0
local currentShift = 0
local targetShift = 0
local impulse = 0
local aiming = false
local aimBlend = 0

local function approach(current: number, target: number, speed: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

function CameraFx.start(value: Player)
	player = value

	CameraFx.setThirdPerson(Tuning.DefaultThirdPerson)

	RunService:BindToRenderStep("CameraFx", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		aimBlend = approach(aimBlend, if aiming then 1 else 0, Tuning.AimLerp, dt)
		local fov = targetFov + (Tuning.AimFov - targetFov) * aimBlend
		currentFov = approach(currentFov, math.clamp(fov, 40, 120), Tuning.FovLerp, dt)
		camera.FieldOfView = currentFov

		impulse *= math.exp(-Tuning.CameraImpulseDecay * dt)

		currentRoll = approach(currentRoll, targetRoll, Tuning.RollLerp, dt)
		currentDrop = approach(currentDrop, targetDrop + impulse, Tuning.DropLerp, dt)
		currentShift = approach(currentShift, targetShift, Tuning.DropLerp, dt)

		if math.abs(currentRoll) > 1e-4 then
			camera.CFrame = camera.CFrame * CFrame.Angles(0, 0, currentRoll)
		end

		-- Смещение через Humanoid: стандартная камера сама обходит препятствия.
		if humanoid then
			local lateral = if thirdPerson then Tuning.ThirdPersonShoulderOffset else 0
			humanoid.CameraOffset = Vector3.new(lateral + currentShift, -currentDrop, 0)
		end
	end)
end

function CameraFx.setAiming(value: boolean)
	aiming = value
end

function CameraFx.setHumanoid(value: Humanoid?)
	humanoid = value
end

function CameraFx.setThirdPerson(enabled: boolean)
	thirdPerson = enabled

	local currentPlayer = player
	if not currentPlayer then
		return
	end

	currentPlayer.CameraMode = if enabled then Enum.CameraMode.Classic else Enum.CameraMode.LockFirstPerson

	if enabled then
		currentPlayer.CameraMinZoomDistance = Tuning.ThirdPersonMinZoom
		currentPlayer.CameraMaxZoomDistance = Tuning.ThirdPersonMaxZoom
	else
		currentPlayer.CameraMinZoomDistance = Tuning.FirstPersonZoom
		currentPlayer.CameraMaxZoomDistance = Tuning.FirstPersonZoom
	end
end

function CameraFx.isThirdPerson(): boolean
	return thirdPerson
end

function CameraFx.setTarget(fov: number, drop: number, roll: number, shift: number?)
	targetFov = fov
	targetDrop = drop
	targetRoll = roll
	targetShift = shift or 0
end

-- Разовый кик вниз: приземление, тяжёлый шаг.
function CameraFx.impulse(amount: number)
	impulse = math.min(impulse + amount, Tuning.LandingKickMax)
end

return CameraFx
