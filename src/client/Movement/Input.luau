--!strict
-- Ввод. Пока минимальный: WASD, Shift, Space, Ctrl/C.
-- Позже заменяется на карту действий с переназначением клавиш.

local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Input = {}

local jumpPressed = false
local slidePressed = false

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end

	if input.KeyCode == Enum.KeyCode.Space then
		jumpPressed = true
	elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.C then
		slidePressed = true
	end
end)

function Input.getDirection(): Vector3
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
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
end

-- Возвращает true один раз на каждое нажатие прыжка.
-- Буфер нажатия живёт в моторе, а не здесь.
function Input.consumeJumpPress(): boolean
	if jumpPressed then
		jumpPressed = false
		return true
	end

	return false
end

-- Возвращает true один раз на каждое нажатие слайда.
function Input.consumeSlidePress(): boolean
	if slidePressed then
		slidePressed = false
		return true
	end

	return false
end

return Input
