--!strict
-- Ввод. Пока минимальный набор без переназначения клавиш.
-- WASD, Shift — спринт (залипает после отпускания), повторный Shift — тактический спринт,
-- Ctrl/C — присед и слайд, X — лежание, Space — прыжок (и мантл у уступа),
-- Z — дайв, V — вид, F2 — отладка, F3 — FOV, F5 — авто-тактический спринт.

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
local pronePressed = false
local tacSprintPressed = false
local viewTogglePressed = false
local hudTogglePressed = false
local sprintLatched = false
local sprintHeld = false
local sprintSuppressed = false
local sprintResumeAfterMantle = false
local autoTacSprint = true
local lastSprintRelease = -math.huge

-- В чате и текстовых полях клавиши не должны двигать персонажа.
local function isTyping(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil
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

local function hasMoveInput(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.W)
		or UserInputService:IsKeyDown(Enum.KeyCode.A)
		or UserInputService:IsKeyDown(Enum.KeyCode.S)
		or UserInputService:IsKeyDown(Enum.KeyCode.D)
end

local function isForwardOnly(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.W)
		and not UserInputService:IsKeyDown(Enum.KeyCode.S)
		and not UserInputService:IsKeyDown(Enum.KeyCode.A)
		and not UserInputService:IsKeyDown(Enum.KeyCode.D)
end

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprintHeld = false
		sprintSuppressed = false
		lastSprintRelease = os.clock()
	end
end)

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
	elseif key == Enum.KeyCode.X then
		pronePressed = true
	elseif key == Enum.KeyCode.LeftShift then
		local now = os.clock()
		local speed = horizontalSpeed()
		sprintSuppressed = false
		if now - lastSprintRelease <= 0.35 or speed >= Tuning.SprintSpeed * 0.8 then
			tacSprintPressed = true
		end
		sprintHeld = true
		sprintLatched = true
	elseif key == Enum.KeyCode.F5 then
		autoTacSprint = not autoTacSprint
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

function Input.getLocalMove(): Vector3
	if isTyping() then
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

	-- Локальные оси клавиш: не зависят от поворота камеры.
	return Vector3.new(right, 0, forward)
end

function Input.isSprinting(): boolean
	if isTyping() or sprintSuppressed then
		return false
	end

	-- Пока Shift зажат, спринт не скидывается ни на стрейфе, ни назад.
	if sprintHeld then
		sprintLatched = true
		return true
	end

	-- Shift отпущен: залипание остаётся только на бегу вперёд.
	-- Любой стрейф/назад или полная остановка сбрасывает на обычный бег.
	if sprintLatched and hasMoveInput() and not isForwardOnly() then
		sprintLatched = false
	end
	if sprintLatched and not hasMoveInput() and horizontalSpeed() < 1 then
		sprintLatched = false
	end

	return sprintLatched
end

function Input.isAutoTacSprint(): boolean
	return autoTacSprint
end

function Input.resetSprint()
	sprintLatched = false
	sprintHeld = false
	sprintSuppressed = false
	sprintResumeAfterMantle = false
	lastSprintRelease = -math.huge
end

-- Мантл забирает спринт на время подъёма, но запоминает, что игрок бежал.
-- Возврат делает resumeSprintAfterMantle по приземлению, без повторного Shift.
function Input.suspendSprintForMantle()
	sprintResumeAfterMantle = sprintLatched or sprintHeld
	sprintLatched = false
	sprintHeld = false
	sprintSuppressed = false
	lastSprintRelease = -math.huge
end

-- Возвращает спринт после мантла. Зажат ли Shift сейчас — не важно:
-- если игрок бежал до уступа, он продолжает бежать и после приземления.
function Input.resumeSprintAfterMantle()
	if not sprintResumeAfterMantle then
		return
	end

	sprintResumeAfterMantle = false
	sprintHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	sprintLatched = true
end

-- Выстрел сбивает спринт/такспринт в обычный ран. Пока Shift не отпущен
-- и не нажат заново, спринт не возвращается.
function Input.suppressSprint()
	sprintSuppressed = true
	sprintLatched = false
	sprintHeld = false
	lastSprintRelease = -math.huge
end

-- Вернуть спринт, если Shift всё ещё физически зажат.
function Input.restoreSprint()
	sprintSuppressed = false
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
		sprintHeld = true
		sprintLatched = true
	end
end

function Input.isCrouching(): boolean
	if isTyping() then
		return false
	end

	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C)
end

-- Держится ли прыжок. Нужно для автоматического мантла в полёте.
function Input.isJumpHeld(): boolean
	if isTyping() then
		return false
	end

	return UserInputService:IsKeyDown(Enum.KeyCode.Space)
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

function Input.consumeProneToggle(): boolean
	if pronePressed then
		pronePressed = false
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
