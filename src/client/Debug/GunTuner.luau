--!strict
-- Панель подгонки viewmodel. Только dev.
-- F4 — скрыть/показать. Стрелки X/Y, PageUp/PageDown Z,
-- I/K поворот X, J/L Y, U/O Z, [ ] масштаб.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local WeaponViewConfig = require(script.Parent.Parent:WaitForChild("View"):WaitForChild("WeaponViewConfig"))

local GunTuner = {}
local started = false

function GunTuner.start()
	if started or Config.Environment ~= "dev" then
		return
	end
	started = true

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "GunTuner"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Position = UDim2.new(1, -360, 0, 110)
	panel.Size = UDim2.fromOffset(344, 150)
	panel.BackgroundColor3 = Color3.fromRGB(12, 13, 17)
	panel.BackgroundTransparency = 0.2
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = panel

	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(10, 6)
	label.Size = UDim2.new(1, -20, 1, -12)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextColor3 = Color3.fromRGB(220, 225, 235)
	label.Parent = panel

	local function format(): string
		local o = WeaponViewConfig.Offset
		local r = WeaponViewConfig.Rotation
		return string.format(
			"VIEWMODEL  F4 hide\n"
				.. "offset  x %.2f  y %.2f  z %.2f\n"
				.. "rot     x %.0f  y %.0f  z %.0f\n"
				.. "scale   %.2f\n"
				.. "arrows X/Y  PgUp/PgDn Z\n"
				.. "I/K X  J/L Y  U/O Z  [ ] scale\n"
				.. "R reload  F inspect",
			o.X,
			o.Y,
			o.Z,
			math.deg(r.X),
			math.deg(r.Y),
			math.deg(r.Z),
			WeaponViewConfig.Scale
		)
	end

	label.Text = format()

	UserInputService.InputBegan:Connect(function(input: InputObject, _processed: boolean)
		if UserInputService:GetFocusedTextBox() then
			return
		end

		local key = input.KeyCode
		local step = 0.02
		local rotStep = math.rad(2)

		if key == Enum.KeyCode.F4 then
			panel.Visible = not panel.Visible
			return
		end

		if key == Enum.KeyCode.Left then
			WeaponViewConfig.Offset += Vector3.new(-step, 0, 0)
		elseif key == Enum.KeyCode.Right then
			WeaponViewConfig.Offset += Vector3.new(step, 0, 0)
		elseif key == Enum.KeyCode.Up then
			WeaponViewConfig.Offset += Vector3.new(0, step, 0)
		elseif key == Enum.KeyCode.Down then
			WeaponViewConfig.Offset += Vector3.new(0, -step, 0)
		elseif key == Enum.KeyCode.PageUp then
			WeaponViewConfig.Offset += Vector3.new(0, 0, -step)
		elseif key == Enum.KeyCode.PageDown then
			WeaponViewConfig.Offset += Vector3.new(0, 0, step)
		elseif key == Enum.KeyCode.I then
			WeaponViewConfig.Rotation += Vector3.new(rotStep, 0, 0)
		elseif key == Enum.KeyCode.K then
			WeaponViewConfig.Rotation -= Vector3.new(rotStep, 0, 0)
		elseif key == Enum.KeyCode.J then
			WeaponViewConfig.Rotation += Vector3.new(0, rotStep, 0)
		elseif key == Enum.KeyCode.L then
			WeaponViewConfig.Rotation -= Vector3.new(0, rotStep, 0)
		elseif key == Enum.KeyCode.U then
			WeaponViewConfig.Rotation += Vector3.new(0, 0, rotStep)
		elseif key == Enum.KeyCode.O then
			WeaponViewConfig.Rotation -= Vector3.new(0, 0, rotStep)
		elseif key == Enum.KeyCode.LeftBracket then
			WeaponViewConfig.Scale = math.max(0.3, WeaponViewConfig.Scale - 0.05)
		elseif key == Enum.KeyCode.RightBracket then
			WeaponViewConfig.Scale = math.min(2, WeaponViewConfig.Scale + 0.05)
		else
			return
		end

		label.Text = format()
	end)
end

return GunTuner
