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
local modes = { "HIP", "ADS", "ARMS" }
local modeIndex = 1

local function mode(): string
	return modes[modeIndex]
end

local function isAim(): boolean
	return mode() == "ADS"
end

local function isArms(): boolean
	return mode() == "ARMS"
end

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
		local current = mode()
		local o = if isArms()
			then WeaponViewConfig.ArmOffset
			elseif isAim() then WeaponViewConfig.AimPointFine
			else WeaponViewConfig.Offset
		local r = if isArms()
			then WeaponViewConfig.ArmRotation
			elseif isAim() then WeaponViewConfig.AimRotation
			else WeaponViewConfig.Rotation
		return string.format(
			"VIEWMODEL  F4 hide  F6 mode\n"
				.. "MODE: %s  (hold RMB to preview)\n"
				.. "offset  x %.3f  y %.3f  z %.3f\n"
				.. "rot     x %.1f  y %.1f  z %.1f\n"
				.. "back    %.2f   thick %.2f\n"
				.. "scale   %.2f (HIP)\n"
				.. "arrows X/Y  PgUp/PgDn Z\n"
				.. "I/K X  J/L Y  U/O Z  [ ] scale/thick\n"
				.. "Shift fine  Ctrl coarse\n"
				.. "F8 export to Output",
			current,
			o.X,
			o.Y,
			o.Z,
			math.deg(r.X),
			math.deg(r.Y),
			math.deg(r.Z),
			WeaponViewConfig.ArmBack,
			WeaponViewConfig.ArmThickness,
			WeaponViewConfig.Scale
		)
	end
	local function getOffset(): Vector3
		if isArms() then
			return WeaponViewConfig.ArmOffset
		elseif isAim() then
			return WeaponViewConfig.AimPointFine
		end
		return WeaponViewConfig.Offset
	end

	local function setOffset(value: Vector3)
		if isArms() then
			WeaponViewConfig.ArmOffset = value
		elseif isAim() then
			WeaponViewConfig.AimPointFine = value
		else
			WeaponViewConfig.Offset = value
		end
	end

	local function getRotation(): Vector3
		if isArms() then
			return WeaponViewConfig.ArmRotation
		elseif isAim() then
			return WeaponViewConfig.AimRotation
		end
		return WeaponViewConfig.Rotation
	end

	local function setRotation(value: Vector3)
		if isArms() then
			WeaponViewConfig.ArmRotation = value
		elseif isAim() then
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
		print(string.format("\tArmBack = %.3f,", WeaponViewConfig.ArmBack))
		print(string.format("\tArmThickness = %.3f,", WeaponViewConfig.ArmThickness))
		print(string.format("\tArmLengthScale = %.3f,", WeaponViewConfig.ArmLengthScale))
		local armOffset = WeaponViewConfig.ArmOffset
		print(string.format("\tArmOffset = Vector3.new(%.3f, %.3f, %.3f),", armOffset.X, armOffset.Y, armOffset.Z))
		local armRotation = WeaponViewConfig.ArmRotation
		print(
			string.format(
				"\tArmRotation = Vector3.new(math.rad(%.1f), math.rad(%.1f), math.rad(%.1f)),",
				math.deg(armRotation.X),
				math.deg(armRotation.Y),
				math.deg(armRotation.Z)
			)
		)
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
			modeIndex = (modeIndex % #modes) + 1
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
			if isArms() then
				WeaponViewConfig.ArmBack = math.max(0, WeaponViewConfig.ArmBack - step)
			else
				setOffset(getOffset() + Vector3.new(0, 0, -step))
			end
		elseif key == Enum.KeyCode.PageDown then
			if isArms() then
				WeaponViewConfig.ArmBack = math.min(2, WeaponViewConfig.ArmBack + step)
			else
				setOffset(getOffset() + Vector3.new(0, 0, step))
			end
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
		elseif key == Enum.KeyCode.LeftBracket then
			if isArms() then
				WeaponViewConfig.ArmThickness = math.max(0.03, WeaponViewConfig.ArmThickness - 0.01)
			elseif not isAim() then
				WeaponViewConfig.Scale = math.max(0.3, WeaponViewConfig.Scale - 0.05)
			end
		elseif key == Enum.KeyCode.RightBracket then
			if isArms() then
				WeaponViewConfig.ArmThickness = math.min(0.4, WeaponViewConfig.ArmThickness + 0.01)
			elseif not isAim() then
				WeaponViewConfig.Scale = math.min(2, WeaponViewConfig.Scale + 0.05)
			end
		else
			return
		end

		label.Text = format()
	end)
end

return GunTuner
