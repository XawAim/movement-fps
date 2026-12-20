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
local adsLerp = Tuning.AimLerp
local recoilPitch = 0
local recoilYaw = 0
local recoilRecovery = 9
local shakeX = 0
local shakeY = 0
local shakeRoll = 0
local shakeRecovery = 30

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

		aimBlend = approach(aimBlend, if aiming then 1 else 0, adsLerp, dt)
		local fov = targetFov + (Tuning.AimFov - targetFov) * aimBlend
		currentFov = approach(currentFov, math.clamp(fov, 40, 120), Tuning.FovLerp, dt)
		camera.FieldOfView = currentFov

		impulse *= math.exp(-Tuning.CameraImpulseDecay * dt)

		currentRoll = approach(currentRoll, targetRoll, Tuning.RollLerp, dt)
		currentDrop = approach(currentDrop, targetDrop + impulse, Tuning.DropLerp, dt)
		currentShift = approach(currentShift, targetShift, Tuning.DropLerp, dt)

		local recovery = math.exp(-recoilRecovery * dt)
		recoilPitch *= recovery
		recoilYaw *= recovery
		local shakeDecay = math.exp(-shakeRecovery * dt)
		shakeX *= shakeDecay
		shakeY *= shakeDecay
		shakeRoll *= shakeDecay

		local totalRoll = currentRoll + shakeRoll
		if math.abs(totalRoll) > 1e-4 or math.abs(recoilPitch) > 1e-4 or math.abs(recoilYaw) > 1e-4 then
			camera.CFrame = camera.CFrame * CFrame.Angles(recoilPitch, recoilYaw, totalRoll)
		end

		-- Тряска — только смещение камеры, LookVector не меняется.
		if math.abs(shakeX) > 1e-5 or math.abs(shakeY) > 1e-5 then
			camera.CFrame = camera.CFrame * CFrame.new(shakeX, shakeY, 0)
		end

		-- Смещение через Humanoid: стандартная камера сама обходит препятствия.
		-- Вперёд камеру НЕ выносим: тело доворачивается в сторону движения,
		-- и любое смещение по Z превращается в дёрганье при смене направления.
		if humanoid then
			local lateral = if thirdPerson then Tuning.ThirdPersonShoulderOffset else 0
			humanoid.CameraOffset = Vector3.new(lateral + currentShift, -currentDrop, 0)
		end
	end)
end

function CameraFx.addRecoil(pitch: number, yaw: number, recovery: number)
	recoilPitch = math.clamp(recoilPitch + pitch, -0.35, 0.35)
	recoilYaw = math.clamp(recoilYaw + yaw, -0.25, 0.25)
	recoilRecovery = math.max(recovery, 1)
end

function CameraFx.flinch(strength: number, horizontal: number, adsScale: number)
	local pitch = math.rad(1.5) * strength * adsScale
	local yaw = math.rad(0.9) * strength * adsScale * horizontal
	CameraFx.addRecoil(pitch, yaw, 7)
	CameraFx.addScreenShake(
		0.02 * strength * adsScale,
		0.02 * strength * adsScale,
		math.rad(0.5) * strength * adsScale,
		18
	)
end

function CameraFx.addScreenShake(x: number, y: number, roll: number, recovery: number)
	shakeX = math.clamp(shakeX + x, -0.25, 0.25)
	shakeY = math.clamp(shakeY + y, -0.25, 0.25)
	shakeRoll = math.clamp(shakeRoll + roll, -0.06, 0.06)
	shakeRecovery = math.max(recovery, 1)
end

function CameraFx.getAimBlend(): number
	return aimBlend
end

function CameraFx.resetRecoil()
	recoilPitch = 0
	recoilYaw = 0
	shakeX = 0
	shakeY = 0
	shakeRoll = 0
end

function CameraFx.setAiming(value: boolean)
	aiming = value
end

function CameraFx.setAdsTime(seconds: number)
	if seconds > 0 then
		adsLerp = -math.log(0.05) / seconds
	end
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
