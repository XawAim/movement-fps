--!strict
-- Панель подгонки viewmodel. Только dev.
-- F4 — скрыть/показать. F6 — режим HIP / ADS.
-- Стрелки X/Y, PageUp/PageDown Z, I/K X, J/L Y, U/O Z, [ ] масштаб (HIP).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local WeaponViewConfig = require(script.Parent.Parent:WaitForChild("View"):WaitForChild("WeaponViewConfig"))

local GunTuner = {}
local started = false
local aimMode = false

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
	panel.Position = UDim2.new(1, -386, 0, 110)
	panel.Size = UDim2.fromOffset(370, 176)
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
		local o = if aimMode then WeaponViewConfig.AimPointFine else WeaponViewConfig.Offset
		local r = if aimMode then WeaponViewConfig.AimRotation else WeaponViewConfig.Rotation
		return string.format(
			"VIEWMODEL  F4 hide  F6 mode\n"
				.. "MODE: %s  (hold RMB to preview)\n"
				.. "offset  x %.3f  y %.3f  z %.3f\n"
				.. "rot     x %.1f  y %.1f  z %.1f\n"
				.. "scale   %.2f (HIP)\n"
				.. "arrows X/Y  PgUp/PgDn Z\n"
				.. "I/K X  J/L Y  U/O Z  [ ] scale\n"
				.. "Shift fine  Ctrl coarse\n"
				.. "F8 export to Output",
			if aimMode then "ADS" else "HIP",
			o.X,
			o.Y,
			o.Z,
			math.deg(r.X),
			math.deg(r.Y),
			math.deg(r.Z),
			WeaponViewConfig.Scale
		)
	end

	local function getOffset(): Vector3
		return if aimMode then WeaponViewConfig.AimPointFine else WeaponViewConfig.Offset
	end

	local function setOffset(value: Vector3)
		if aimMode then
			WeaponViewConfig.AimPointFine = value
		else
			WeaponViewConfig.Offset = value
		end
	end

	local function getRotation(): Vector3
		return if aimMode then WeaponViewConfig.AimRotation else WeaponViewConfig.Rotation
	end

	local function setRotation(value: Vector3)
		if aimMode then
			WeaponViewConfig.AimRotation = value
		else
			WeaponViewConfig.Rotation = value
		end
	end

	local function export()
		local o = WeaponViewConfig.Offset
		local r = WeaponViewConfig.Rotation
		local ao = WeaponViewConfig.AimOffset
		local ar = WeaponViewConfig.AimRotation
		print("WeaponViewConfig = {")
		print(string.format("\tOffset = Vector3.new(%.3f, %.3f, %.3f),", o.X, o.Y, o.Z))
		print(
			string.format(
				"\tRotation = Vector3.new(math.rad(%.1f), math.rad(%.1f), math.rad(%.1f)),",
				math.deg(r.X),
				math.deg(r.Y),
				math.deg(r.Z)
			)
		)
		print(string.format("\tScale = %.2f,", WeaponViewConfig.Scale))
		print(string.format("\tAimOffset = Vector3.new(%.3f, %.3f, %.3f),", ao.X, ao.Y, ao.Z))
		local af = WeaponViewConfig.AimPointFine
		print(string.format("\tAimPointFine = Vector3.new(%.3f, %.3f, %.3f),", af.X, af.Y, af.Z))
		print(
			string.format(
				"\tAimRotation = Vector3.new(math.rad(%.1f), math.rad(%.1f), math.rad(%.1f)),",
				math.deg(ar.X),
				math.deg(ar.Y),
				math.deg(ar.Z)
			)
		)
		print("}")
	end

	label.Text = format()

	UserInputService.InputBegan:Connect(function(input: InputObject, _processed: boolean)
		if UserInputService:GetFocusedTextBox() then
			return
		end

		local key = input.KeyCode
		local fine = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		local coarse = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		local step = if fine then 0.001 elseif coarse then 0.02 else 0.005
		local rotStep = math.rad(if fine then 0.1 elseif coarse then 2 else 0.5)

		if key == Enum.KeyCode.F4 then
			panel.Visible = not panel.Visible
			return
		elseif key == Enum.KeyCode.F6 then
			aimMode = not aimMode
			label.Text = format()
			return
		elseif key == Enum.KeyCode.F8 then
			export()
			return
		end

		if key == Enum.KeyCode.Left then
			setOffset(getOffset() + Vector3.new(-step, 0, 0))
		elseif key == Enum.KeyCode.Right then
			setOffset(getOffset() + Vector3.new(step, 0, 0))
		elseif key == Enum.KeyCode.Up then
			setOffset(getOffset() + Vector3.new(0, step, 0))
		elseif key == Enum.KeyCode.Down then
			setOffset(getOffset() + Vector3.new(0, -step, 0))
		elseif key == Enum.KeyCode.PageUp then
			setOffset(getOffset() + Vector3.new(0, 0, -step))
		elseif key == Enum.KeyCode.PageDown then
			setOffset(getOffset() + Vector3.new(0, 0, step))
		elseif key == Enum.KeyCode.I then
			setRotation(getRotation() + Vector3.new(rotStep, 0, 0))
		elseif key == Enum.KeyCode.K then
			setRotation(getRotation() - Vector3.new(rotStep, 0, 0))
		elseif key == Enum.KeyCode.J then
			setRotation(getRotation() + Vector3.new(0, rotStep, 0))
		elseif key == Enum.KeyCode.L then
			setRotation(getRotation() - Vector3.new(0, rotStep, 0))
		elseif key == Enum.KeyCode.U then
			setRotation(getRotation() + Vector3.new(0, 0, rotStep))
		elseif key == Enum.KeyCode.O then
			setRotation(getRotation() - Vector3.new(0, 0, rotStep))
		elseif key == Enum.KeyCode.LeftBracket and not aimMode then
			WeaponViewConfig.Scale = math.max(0.3, WeaponViewConfig.Scale - 0.05)
		elseif key == Enum.KeyCode.RightBracket and not aimMode then
			WeaponViewConfig.Scale = math.min(2, WeaponViewConfig.Scale + 0.05)
		else
			return
		end

		label.Text = format()
	end)
end

return GunTuner
