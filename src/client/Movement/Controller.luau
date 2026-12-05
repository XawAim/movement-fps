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
local Hud = require(clientRoot:WaitForChild("Debug"):WaitForChild("Hud"))
local Viewmodel = require(clientRoot:WaitForChild("View"):WaitForChild("Viewmodel"))

local Controller = {}

local player = Players.LocalPlayer
local body: HumanoidBody.Body? = nil
local animations: Animations.Handle? = nil
local viewmodel: Viewmodel.Handle? = nil
local hud: Hud.Handle? = nil
local state: Motor.State = Motor.newState()
local facingYaw = 0
local thirdPerson = Tuning.DefaultThirdPerson
local wasGrounded = true
local hudTimer = 0
local jumpGrace = 0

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

-- Насколько ввод уходит вбок относительно камеры: для наклона камеры.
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

local function describeState(current: Motor.State, grounded: boolean, sprinting: boolean): string
	if current.proneTime > 0 then
		return "PRONE"
	end
	if current.diving then
		return "DIVE"
	end
	if current.sliding then
		return "SLIDE"
	end
	if not grounded then
		return "AIR"
	end
	if current.tacSprintTime > 0 then
		return "TAC SPRINT"
	end
	if current.crouching then
		return "CROUCH"
	end
	if sprinting then
		return "SPRINT"
	end
	if horizontalSpeed(current.velocity) > 1 then
		return "RUN"
	end
	return "IDLE"
end

local function applyView()
	CameraFx.setThirdPerson(thirdPerson)

	local currentViewmodel = viewmodel
	if currentViewmodel then
		currentViewmodel.setVisible(not thirdPerson)
	end
end

local function onCharacter(character: Model)
	local newBody = HumanoidBody.new(character)

	body = newBody
	animations = Animations.new(character, newBody.humanoid)
	state = Motor.newState()
	facingYaw = yawOf(newBody:getRootCFrame())
	wasGrounded = true

	CameraFx.setHumanoid(newBody.humanoid)
end

local function step(dt: number)
	if Input.consumeViewToggle() then
		if Tuning.AllowThirdPerson then
			thirdPerson = not thirdPerson
		else
			thirdPerson = false
		end
		applyView()
	end

	local currentHud = hud
	if currentHud and Input.consumeHudToggle() then
		currentHud.toggle()
	end

	local currentBody = body
	if not currentBody or not currentBody:isAlive() then
		return
	end

	local direction = Input.getDirection()
	local grounded = currentBody:isGrounded()

	local sprintForward = false
	local currentCamera = Workspace.CurrentCamera
	if currentCamera and direction.Magnitude > 0.01 then
		local look = currentCamera.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude > 1e-3 then
			sprintForward = direction:Dot(flatLook.Unit) > 0.7
		end
	end

	local input: Motor.Input = {
		direction = direction,
		sprint = Input.isSprinting(),
		sprintForward = sprintForward,
		tacSprint = Input.consumeTacSprint(),
		crouch = Input.isCrouching(),
		slide = Input.consumeSlidePress(),
		dive = Input.consumeDivePress(),
		jump = Input.consumeJumpPress(),
	}

	local result = Motor.step(state, input, { grounded = grounded }, dt)
	state = result.state

	currentBody:applyHorizontal(state.velocity)

	if result.verticalImpulse > 0 then
		currentBody:setVerticalVelocity(result.verticalImpulse)
	end

	-- Держим тело вертикально всегда, а направление меняем только на земле.
	if grounded and direction.Magnitude > 0.01 and not state.sliding and not state.diving then
		local targetYaw = math.atan2(-direction.X, -direction.Z)
		facingYaw = lerpAngle(facingYaw, targetYaw, 1 - math.exp(-16 * dt))
	end

	currentBody:setOrientation(facingYaw)

	local vertical = currentBody:getVerticalVelocity()
	local speed = horizontalSpeed(state.velocity)

	-- Гасим любой вертикальный bounce на земле. После прыжка/дайва даём
	-- короткое окно, чтобы не занулить сам импульс.
	if result.verticalImpulse > 0 then
		jumpGrace = 0.15
	end
	jumpGrace = math.max(jumpGrace - dt, 0)

	local canSnap = grounded
		and result.verticalImpulse <= 0
		and jumpGrace <= 0
		and not state.diving
		and not state.sliding
	if canSnap and (not wasGrounded or math.abs(vertical) > 0.1) then
		currentBody:setVerticalVelocity(0)
	end
	if grounded and not wasGrounded and vertical < -20 then
		CameraFx.impulse(math.clamp(-vertical * Tuning.LandingKickScale, 0, Tuning.LandingKickMax))
	end
	wasGrounded = grounded

	local currentAnimations = animations
	if currentAnimations then
		currentAnimations.update({
			grounded = grounded,
			speed = speed,
			sliding = state.sliding or state.diving or state.proneTime > 0,
			verticalVelocity = vertical,
		})
	end

	-- Камера: FOV на разгон, просадка и наклон на слайде.
	local lateral = lateralInput(direction)
	local fovAdd = 0
	local drop = 0
	local roll = -lateral * Tuning.StrafeRoll

	if state.proneTime > 0 then
		drop = Tuning.ProneCameraDrop
		roll = 0
	elseif state.diving then
		fovAdd = Tuning.DiveFovAdd
		drop = Tuning.DiveCameraDrop
		roll = 0
	elseif state.sliding then
		fovAdd = Tuning.SlideFovAdd
		drop = Tuning.SlideCameraDrop
		roll = -lateral * Tuning.SlideRoll
	elseif state.crouching then
		drop = Tuning.CrouchCameraDrop
		roll = 0
	elseif input.sprint and speed > Tuning.WalkSpeed + 0.5 then
		fovAdd = if state.tacSprintTime > 0 then Tuning.TacSprintFovAdd else Tuning.SprintFovAdd
	end

	CameraFx.setTarget(Tuning.BaseFov + fovAdd, drop, roll)

	local currentViewmodel = viewmodel
	if currentViewmodel then
		currentViewmodel.setState({
			speed = speed,
			grounded = grounded,
			sprinting = input.sprint,
			sliding = state.sliding,
			crouching = state.crouching,
			diving = state.diving,
			prone = state.proneTime > 0,
			verticalVelocity = vertical,
		})
	end

	-- Панель обновляем 10 раз в секунду, чтобы не сыпать строками каждый кадр.
	if currentHud then
		hudTimer += dt
		if hudTimer >= 0.1 then
			hudTimer = 0
			currentHud.set(
				string.format(
					"%-10s %5.1f  %-6s  %s   tac %.1f  slide %.1f",
					describeState(state, grounded, input.sprint),
					speed,
					if grounded then "ground" else "air",
					if thirdPerson then "3rd" else "1st",
					state.tacSprintCooldown,
					state.slideCooldown
				)
			)
		end
	end
end

function Controller.start()
	CameraFx.start(player)
	viewmodel = Viewmodel.start()
	hud = Hud.start()

	applyView()

	if player.Character then
		onCharacter(player.Character)
	end

	player.CharacterAdded:Connect(onCharacter)
	RunService.RenderStepped:Connect(step)

	Logger.info("Movement", "controller started")
end

return Controller
