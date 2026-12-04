--!strict
-- Связывает ввод, мотор и тело. Один цикл на кадр.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Logger = require(Shared:WaitForChild("Logger"))
local Tuning = require(Movement:WaitForChild("Tuning"))
local Motor = require(Movement:WaitForChild("Motor"))

local Input = require(script.Parent.Input)
local HumanoidBody = require(script.Parent.HumanoidBody)

local Controller = {}

local player = Players.LocalPlayer
local body: HumanoidBody.Body? = nil
local state: Motor.State = { velocity = Vector3.zero, jumpBuffer = 0 }

local function onCharacter(character: Model)
	body = HumanoidBody.new(character)
	state = { velocity = Vector3.zero, jumpBuffer = 0 }
end

local function step(dt: number)
	local currentBody = body

	if not currentBody or not currentBody:isAlive() then
		return
	end

	local direction = Input.getDirection()

	local input: Motor.Input = {
		direction = direction,
		sprint = Input.isSprinting(),
		jump = Input.consumeJumpPress(),
	}

	local grounded = currentBody:isGrounded()
	local result = Motor.step(state, input, { grounded = grounded }, dt)

	state = { velocity = result.velocity, jumpBuffer = result.jumpBuffer }

	currentBody:applyHorizontal(result.velocity)

	-- В воздухе не разворачиваем: сохраняем направление прыжка.
	if grounded and direction.Magnitude > 0.01 then
		currentBody:faceDirection(direction)
	end

	if result.jump then
		currentBody:jump(Tuning.JumpVelocity)
	end
end

function Controller.start()
	if player.Character then
		onCharacter(player.Character)
	end

	player.CharacterAdded:Connect(onCharacter)
	RunService.RenderStepped:Connect(step)

	Logger.info("Movement", "controller started")
end

return Controller
