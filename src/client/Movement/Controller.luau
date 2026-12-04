--!strict
-- Связывает ввод, мотор и тело. Один цикл на кадр.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Logger = require(Shared:WaitForChild("Logger"))
local Tuning = require(Movement:WaitForChild("Tuning"))
local Motor = require(Movement:WaitForChild("Motor"))

local Animations = require(script.Parent.Animations)
local HumanoidBody = require(script.Parent.HumanoidBody)
local Input = require(script.Parent.Input)

local clientRoot = script.Parent.Parent
local CameraFx = require(clientRoot:WaitForChild("Camera"):WaitForChild("CameraFx"))
local Viewmodel = require(clientRoot:WaitForChild("View"):WaitForChild("Viewmodel"))

local Controller = {}

local player = Players.LocalPlayer
local body: HumanoidBody.Body? = nil
local animations: Animations.Handle? = nil
local viewmodel: Viewmodel.Handle? = nil
local state: Motor.State = Motor.newState()
local facingYaw = 0

local function yawOf(cframe: CFrame): number
	local look = cframe.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function lerpAngle(from: number, to: number, alpha: number): number
	local delta = (to - from + math.pi) % (math.pi * 2) - math.pi
	return from + delta * alpha
end

local function horizontalSpeed(velocity: Vector3): number
	return Vector3.new(velocity.X, 0, velocity.Z).Magnitude
end

-- Насколько ввод уходит вбок относительно камеры: для наклона на слайде.
local function lateralInput(direction: Vector3): number
	local camera = Workspace.CurrentCamera
	if not camera or direction.Magnitude < 0.01 then
		return 0
	end

	local right = camera.CFrame.RightVector
	local flatRight = Vector3.new(right.X, 0, right.Z)
	if flatRight.Magnitude < 1e-3 then
		return 0
	end

	return direction:Dot(flatRight.Unit)
end

local function onCharacter(character: Model)
	local newBody = HumanoidBody.new(character)

	body = newBody
	animations = Animations.new(character, newBody.humanoid)
	state = Motor.newState()
	facingYaw = yawOf(newBody:getRootCFrame())

	CameraFx.setHumanoid(newBody.humanoid)
end

local function step(dt: number)
	local currentBody = body

	if not currentBody or not currentBody:isAlive() then
		return
	end

	local direction = Input.getDirection()
	local grounded = currentBody:isGrounded()

	local input: Motor.Input = {
		direction = direction,
		sprint = Input.isSprinting(),
		jump = Input.consumeJumpPress(),
		slide = Input.consumeSlidePress(),
	}

	local result = Motor.step(state, input, { grounded = grounded }, dt)
	state = result.state

	currentBody:applyHorizontal(state.velocity)

	-- Держим тело вертикально всегда, а направление меняем только на земле:
	-- в воздухе персонаж не должен разворачиваться против прыжка.
	if grounded and direction.Magnitude > 0.01 and not state.sliding then
		local targetYaw = math.atan2(-direction.X, -direction.Z)
		facingYaw = lerpAngle(facingYaw, targetYaw, 1 - math.exp(-16 * dt))
	end

	currentBody:setOrientation(facingYaw)

	if result.jump then
		currentBody:jump(Tuning.JumpVelocity)
	end

	local vertical = currentBody:getVerticalVelocity()
	local speed = horizontalSpeed(state.velocity)

	local currentAnimations = animations
	if currentAnimations then
		currentAnimations:update({
			grounded = grounded,
			speed = speed,
			sliding = state.sliding,
			verticalVelocity = vertical,
		})
	end

	-- Камера: FOV на разгон и слайд, просадка и наклон на слайде.
	local fovAdd = 0
	local drop = 0
	local roll = 0

	if state.sliding then
		fovAdd = Tuning.SlideFovAdd
		drop = Tuning.SlideCameraDrop
		roll = -lateralInput(direction) * Tuning.SlideRoll
	elseif input.sprint and speed > Tuning.WalkSpeed + 0.5 then
		fovAdd = Tuning.SprintFovAdd
	end

	CameraFx.setTarget(Tuning.BaseFov + fovAdd, drop, roll)

	local currentViewmodel = viewmodel
	if currentViewmodel then
		currentViewmodel.setState({
			speed = speed,
			grounded = grounded,
			sprinting = input.sprint,
			sliding = state.sliding,
			verticalVelocity = vertical,
		})
	end
end

function Controller.start()
	CameraFx.start(player)
	viewmodel = Viewmodel.start()

	if player.Character then
		onCharacter(player.Character)
	end

	player.CharacterAdded:Connect(onCharacter)
	RunService.RenderStepped:Connect(step)

	Logger.info("Movement", "controller started")
end

return Controller
