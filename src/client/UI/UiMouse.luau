--!strict
-- Общий курсор для меню/лобби/скорборда: пока открыт хоть один экран,
-- мышь свободная; когда все закрыты — возвращаем first-person lock.

local UserInputService = game:GetService("UserInputService")

local UiMouse = {}
local owners: { [string]: boolean } = {}

local function apply()
	local open = next(owners) ~= nil
	UserInputService.MouseBehavior = if open then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	UserInputService.MouseIconEnabled = open
end

function UiMouse.isOpen(): boolean
	return next(owners) ~= nil
end

function UiMouse.acquire(owner: string)
	owners[owner] = true
	apply()
end

function UiMouse.release(owner: string)
	owners[owner] = nil
	apply()
end

return UiMouse
