--!strict
-- Ввод. Пока минимальный набор без переназначения клавиш.
-- WASD, Shift — залипающий спринт, повторный Shift — тактический спринт,
-- Ctrl/C — присед и слайд, Space — прыжок, Z — дайв,
-- V — вид от первого/третьего лица, F2 — отладочная панель.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

local Input = {}
local player = Players.LocalPlayer

local jumpPressed = false
local slidePressed = false
local divePressed = false
local tacSprintPressed = false
local viewTogglePressed = false
local hudTogglePressed = false
local sprintLatched = false
local sprintLastMove = 0

-- В чате и текстовых полях клавиши не должны двигать персонажа.
local function isTyping(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil
end

local function hasMoveInput(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.W)
		or UserInputService:IsKeyDown(Enum.KeyCode.A)
		or UserInputService:IsKeyDown(Enum.KeyCode.S)
		or UserInputService:IsKeyDown(Enum.KeyCode.D)
end

local function horizontalSpeed(): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local velocity = root.AssemblyLinearVelocity
		return Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	end
	return 0
end

UserInputService.InputBegan:Connect(function(input: InputObject, _processed: boolean)
	if isTyping() then
		return
	end

	local key = input.KeyCode

	if key == Enum.KeyCode.Space then
		jumpPressed = true
	elseif key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.C then
		slidePressed = true
	elseif key == Enum.KeyCode.Z then
		divePressed = true
	elseif key == Enum.KeyCode.LeftShift then
		if not sprintLatched then
			sprintLatched = true
			sprintLastMove = os.clock()
		elseif hasMoveInput() or horizontalSpeed() >= Tuning.WalkSpeed - 1 then
			tacSprintPressed = true
		end
		sprintLastMove = os.clock()
	elseif key == Enum.KeyCode.V then
		viewTogglePressed = true
	elseif key == Enum.KeyCode.F2 then
		hudTogglePressed = true
	end
end)

function Input.getDirection(): Vector3
	if isTyping() then
		return Vector3.zero
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return Vector3.zero
	end

	local forward = 0
	local right = 0

	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		forward += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then
		forward -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		right += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		right -= 1
	end

	if forward == 0 and right == 0 then
		return Vector3.zero
	end

	local look = camera.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)

	if flatLook.Magnitude < 1e-3 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	local flatRight = flatLook:Cross(Vector3.yAxis).Unit
	local direction = flatLook * forward + flatRight * right

	if direction.Magnitude > 1 then
		direction = direction.Unit
	end

	return direction
end

function Input.isSprinting(): boolean
	if isTyping() then
		return false
	end

	if not sprintLatched then
		return false
	end

	if not hasMoveInput() then
		if horizontalSpeed() < 1 and os.clock() - sprintLastMove > 0.25 then
			sprintLatched = false
			return false
		end
	else
		sprintLastMove = os.clock()
	end

	return true
end

function Input.isCrouching(): boolean
	if isTyping() then
		return false
	end

	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C)
end

-- Дальше — разовые события: возвращают true один раз на нажатие.
-- Буферы (прыжок, слайд) живут в моторе.

function Input.consumeJumpPress(): boolean
	if jumpPressed then
		jumpPressed = false
		return true
	end

	return false
end

function Input.consumeSlidePress(): boolean
	if slidePressed then
		slidePressed = false
		return true
	end

	return false
end

function Input.consumeDivePress(): boolean
	if divePressed then
		divePressed = false
		return true
	end

	return false
end

function Input.consumeTacSprint(): boolean
	if tacSprintPressed then
		tacSprintPressed = false
		return true
	end

	return false
end

function Input.consumeViewToggle(): boolean
	if viewTogglePressed then
		viewTogglePressed = false
		return true
	end

	return false
end

function Input.consumeHudToggle(): boolean
	if hudTogglePressed then
		hudTogglePressed = false
		return true
	end

	return false
end

return Input
