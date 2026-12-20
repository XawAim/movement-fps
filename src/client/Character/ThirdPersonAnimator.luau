--!strict
-- Процедурные анимации третьего лица для кастомного визуала персонажа.
--
-- Визуал (CustomVisual) приварен к невидимому Anchored-руту "VisualRoot".
-- Каждый клиент сам ставит VisualRoot.CFrame = HRP.CFrame * поза: изменения
-- CFrame привязанной части не реплицируются, поэтому анимация чисто локальная
-- и не конфликтует с физикой/сетью.
-- Источник состояния:
--   - свой персонаж — атрибуты Move*, которые пишет Controller каждый тик;
--   - чужие персонажи — те же атрибуты, которые пишет сервер (MovementGuard)
--     из MovementSnapshot (state, скорость).
-- Если атрибутов ещё нет — берём скорость HRP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared:WaitForChild("Movement"):WaitForChild("Tuning"))

local ThirdPersonAnimator = {}

type RigRef = {
	root: BasePart,
	visual: BasePart,
}

type Track = {
	character: Model,
	root: BasePart,
	visual: BasePart,
	phase: number,
	time: number,
	grounded: boolean,
	prevVy: number,
	airborne: number,
	prone: number,
	dive: number,
	slide: number,
	crouch: number,
	mantle: number,
	sprint: number,
	land: number,
	smoothPitch: number,
	smoothRoll: number,
	smoothLift: number,
}

local tracks: { [Model]: Track } = {}
local started = false

local function num(value: any, default: number): number
	local n = tonumber(value)
	return if n and n == n then n else default
end

local function bool(value: any, default: boolean): boolean
	if type(value) == "boolean" then
		return value
	end
	return default
end

local function blend(current: number, target: number, rate: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-rate * dt))
end

local function newTrack(character: Model, root: BasePart, visual: BasePart): Track
	return {
		character = character,
		root = root,
		visual = visual,
		phase = 0,
		time = math.random() * 10,
		grounded = true,
		prevVy = 0,
		airborne = 0,
		prone = 0,
		dive = 0,
		slide = 0,
		crouch = 0,
		mantle = 0,
		sprint = 0,
		land = 0,
		smoothPitch = 0,
		smoothRoll = 0,
		smoothLift = 0,
	}
end

local function findRig(character: Model): RigRef?
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local visual = character:FindFirstChild("VisualRoot")
	if not visual or not visual:IsA("BasePart") then
		return nil
	end
	return { root = root, visual = visual }
end

local function updateTrack(track: Track, dt: number)
	local character = track.character
	local root = track.root

	local state = character:GetAttribute("MoveState")
	local velocity = root.AssemblyLinearVelocity
	local speed = num(
		character:GetAttribute("MoveSpeed"),
		math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	)
	local vertical = num(character:GetAttribute("MoveVelY"), velocity.Y)
	local grounded = bool(character:GetAttribute("MoveGrounded"), state ~= "AIR")

	local lateral: number
	local lateralAttr = character:GetAttribute("MoveLateral")
	if lateralAttr ~= nil then
		lateral = num(lateralAttr, 0)
	else
		local localVel = root.CFrame:VectorToObjectSpace(velocity)
		lateral = math.clamp(localVel.X / math.max(speed, 1), -1, 1)
	end

	local isProne = state == "PRONE"
	local isDive = state == "DIVE"
	local isSlide = state == "SLIDE"
	local isCrouch = state == "CROUCH"
	local isMantle = state == "MANTLE"
	local isSprint = state == "SPRINT" or state == "TAC SPRINT"

	-- Приземление: импульс просадки, сила зависит от скорости падения.
	if grounded and not track.grounded then
		track.land = math.clamp(-track.prevVy / 28, 0.15, 1)
	end
	track.grounded = grounded
	track.prevVy = vertical

	-- Плавные веса состояний.
	track.prone = blend(track.prone, if isProne then 1 else 0, Tuning.AnimPoseRate, dt)
	track.dive = blend(track.dive, if isDive then 1 else 0, Tuning.AnimPoseRate, dt)
	track.slide = blend(track.slide, if isSlide then 1 else 0, Tuning.AnimPoseRate, dt)
	track.crouch = blend(track.crouch, if isCrouch then 1 else 0, Tuning.AnimPoseRate, dt)
	track.mantle = blend(track.mantle, if isMantle then 1 else 0, Tuning.AnimPoseRate, dt)
	track.airborne = blend(track.airborne, if grounded then 0 else 1, Tuning.AnimAirRate, dt)
	track.land *= math.exp(-Tuning.AnimLandDecay * dt)

	local special = math.max(track.slide, track.dive, track.prone, track.crouch)
	local canStep = grounded and not isSlide and not isDive and not isProne and not isMantle
	local moving = canStep and speed > 1.5
	local moveFactor = if moving then math.clamp(speed / Tuning.WalkSpeed, 0, 1.9) else 0
	track.sprint = blend(track.sprint, if isSprint and moveFactor > 0.6 then 1 else 0, Tuning.AnimPoseRate, dt)

	track.time += dt
	if moving then
		track.phase += dt * math.max(speed, Tuning.WalkSpeed * 0.5) * Tuning.AnimPhasePerStud
	end

	local bobScale = 1 + 0.35 * track.sprint
	local bob = math.sin(track.phase * 2) * Tuning.AnimBobPerSpeed * speed * moveFactor * bobScale
	local swayRoll = math.sin(track.phase) * Tuning.AnimSwayRoll * moveFactor
	local swayYaw = math.sin(track.phase) * Tuning.AnimYawSway * moveFactor

	-- Pitch: + назад (к спине), - вперёд (лицом вниз).
	local pitch = 0
	pitch -= speed * Tuning.AnimLeanPerSpeed * moveFactor * (1 - special)
	pitch -= track.sprint * Tuning.AnimSprintLean * (1 - special)
	pitch += track.airborne * math.clamp(vertical * Tuning.AnimAirPitchPerVy, -Tuning.AnimAirPitchMax, Tuning.AnimAirPitchMax)
	pitch += track.slide * Tuning.AnimSlideLean
	pitch -= track.dive * Tuning.AnimDivePitch
	pitch -= track.prone * Tuning.AnimPronePitch
	pitch -= track.crouch * Tuning.AnimCrouchLean
	pitch -= track.mantle * Tuning.AnimMantlePitch
	pitch -= track.land * Tuning.AnimLandPitch

	local roll = swayRoll
		+ lateral * Tuning.AnimStrafeRoll * math.clamp(speed / Tuning.WalkSpeed, 0.25, 1) * (1 - math.max(track.slide, track.dive, track.prone))
	roll += math.sin(track.time * Tuning.AnimIdleBreathSpeed) * Tuning.AnimIdleTilt * (1 - moveFactor) * (1 - special)

	local lift = bob
	lift -= track.crouch * Tuning.AnimCrouchDrop
	lift -= track.slide * Tuning.AnimSlideDrop
	lift -= track.dive * Tuning.AnimDiveDrop
	lift -= track.prone * Tuning.AnimProneDrop
	lift -= track.mantle * Tuning.AnimMantleDrop
	lift -= track.land * Tuning.AnimLandDrop
	lift += math.sin(track.time * Tuning.AnimIdleBreathSpeed) * Tuning.AnimIdleBreath * (1 - moveFactor) * (1 - special)

	track.smoothPitch = blend(track.smoothPitch, pitch, Tuning.AnimTiltRate, dt)
	track.smoothRoll = blend(track.smoothRoll, roll, Tuning.AnimTiltRate, dt)
	track.smoothLift = blend(track.smoothLift, lift, Tuning.AnimTiltRate, dt)

	local pose = CFrame.new(0, track.smoothLift, 0) * CFrame.Angles(track.smoothPitch, swayYaw, -track.smoothRoll)
	track.visual.CFrame = root.CFrame * pose
end

local function step(dt: number)
	local alive: { [Model]: boolean } = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			local track = tracks[character]
			if not track then
				local rig = findRig(character)
				if rig then
					track = newTrack(character, rig.root, rig.visual)
					tracks[character] = track
				end
			end
			if track and track.visual.Parent then
				alive[character] = true
				updateTrack(track, dt)
			end
		end
	end
	for character in pairs(tracks) do
		if not alive[character] or not character.Parent then
			tracks[character] = nil
		end
	end
end

function ThirdPersonAnimator.start()
	if started then
		return
	end
	started = true
	RunService:BindToRenderStep("ThirdPersonAnimator", Enum.RenderPriority.Character.Value + 1, function(dt: number)
		step(math.min(dt, 0.1))
	end)
end

return ThirdPersonAnimator
