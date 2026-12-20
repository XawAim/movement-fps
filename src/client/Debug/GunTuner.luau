--!strict
-- Панель подгонки viewmodel. Только dev.
-- F4 — скрыть/показать. F6 — режим HIP / ADS. F8 — печать конфига в Output.
-- Стрелки X/Y, PageUp/PageDown Z, I/K X, J/L Y, U/O Z, [ ] масштаб (HIP Scale / ADS AimScale).
--
-- Панель всегда правит конфиг того ствола, что сейчас в руках (свой файл на
-- каждый ствол: WeaponViewConfig*.luau). Каждое изменение печатает строку
-- "GUNTUNER {...}" с полем weapon; tools/tuner/tuner_save.py раскладывает
-- её в файл нужного оружия.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ViewFolder = script.Parent.Parent:WaitForChild("View")
local WeaponViewConfig = require(ViewFolder:WaitForChild("WeaponViewConfig"))

local GunTuner = {}
local started = false
local modes = { "HIP", "ADS", "HANDS" }
local modeIndex = 1
local aimModeProvider: (() -> string)? = nil
local configProvider: (() -> (string, any))? = nil
local refreshUi: (() -> ())? = nil
local saveToken = 0

local SAVE_LINE = "GUNTUNER "
local SAVE_DEBOUNCE = 0.35

local function mode(): string
	return modes[modeIndex]
end

local function isAim(): boolean
	return mode() == "ADS"
end

local function isHands(): boolean
	return mode() == "HANDS"
end

local function currentWeapon(): (string, any)
	if configProvider then
		local ok, weaponId, config = pcall(configProvider)
		if ok and type(weaponId) == "string" and type(config) == "table" then
			return weaponId, config
		end
	end
	return "kilo_141", WeaponViewConfig
end

-- Как реально считается ADS: LINE (линия целик → мушка), PIVOT (один маркер)
-- или BLOCK (маркеров нет, работает AimOffset/AimRotation).
function GunTuner.setAimModeProvider(provider: () -> string)
	aimModeProvider = provider
end

-- Откуда брать текущий конфиг: Viewmodel отдаёт id ствола и таблицу его позы.
function GunTuner.setConfigProvider(provider: () -> (string, any))
	configProvider = provider
end

function GunTuner.refresh()
	if refreshUi then
		refreshUi()
	end
end

local function vec(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end

local function degrees(v: Vector3): { number }
	return { math.deg(v.X), math.deg(v.Y), math.deg(v.Z) }
end

-- JSONEncode только сериализует, в сеть не ходит; клиенту это разрешено.
-- Сервис берём лениво и под pcall: если его нет, тюнер просто не сохраняет.
local function encode(value: { [string]: any }): string?
	local ok, encoded = pcall(function()
		return game:GetService("HttpService"):JSONEncode(value)
	end)
	return if ok then encoded :: string else nil
end

local function payload(c: any, weaponId: string): { [string]: any }
	return {
		version = 3,
		weapon = weaponId,
		offset = vec(c.Offset),
		rotation = degrees(c.Rotation),
		scale = c.Scale,
		aimScale = c.AimScale or c.Scale,
		aimOffset = vec(c.AimOffset),
		aimRotation = degrees(c.AimRotation),
		aimPointBack = c.AimPointBack,
		aimPointFine = vec(c.AimPointFine),
		grip = vec(c.Grip),
		gripRotation = degrees(c.GripRotation),
		camo = if c.CamoDefault and c.CamoDefaultName then c.CamoDefaultName else false,
	}
end

-- Дебаунс: во время стрелок не печатаем каждый шаг, только итог.
local function queueSave()
	saveToken += 1
	local token = saveToken
	local weaponId, c = currentWeapon()
	local snapshot = payload(c, weaponId)
	task.delay(SAVE_DEBOUNCE, function()
		if token ~= saveToken then
			return
		end
		local encoded = encode(snapshot)
		if encoded then
			print(SAVE_LINE .. encoded)
		end
	end)
end

function GunTuner.start()
	if started or not Config.ShowDevTools then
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
	panel.Size = UDim2.fromOffset(370, 190)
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

	local function aimMode(): string
		if aimModeProvider then
			local ok, value = pcall(aimModeProvider)
			if ok then
				return value
			end
		end
		return "?"
	end

	local function format(): string
		local weaponId, c = currentWeapon()
		local lines: { string } = {
			"VIEWMODEL  F4 hide  F6 mode  F8 print",
			string.format("WEAPON: %s   MODE: %s   ads: %s", weaponId, mode(), aimMode()),
		}
		if isHands() then
			local grip = c.Grip or Vector3.new(0.3, -0.5, -0.7)
			local rotation = c.GripRotation or Vector3.new(0, 0, 0)
			table.insert(lines, "HANDS  точка хвата правой кисти")
			table.insert(lines, string.format("grip    x %.3f  y %.3f  z %.3f", grip.X, grip.Y, grip.Z))
			table.insert(
				lines,
				string.format(
					"rot     x %.1f  y %.1f  z %.1f",
					math.deg(rotation.X),
					math.deg(rotation.Y),
					math.deg(rotation.Z)
				)
			)
		elseif isAim() then
			if aimMode() == "BLOCK" then
				local offset = c.AimOffset
				local rotation = c.AimRotation
				table.insert(lines, string.format("offset  x %.3f  y %.3f  z %.3f", offset.X, offset.Y, offset.Z))
				table.insert(
					lines,
					string.format(
						"rot     x %.1f  y %.1f  z %.1f",
						math.deg(rotation.X),
						math.deg(rotation.Y),
						math.deg(rotation.Z)
					)
				)
				table.insert(lines, string.format("scale   %.2f", c.AimScale or c.Scale))
			else
				local fine = c.AimPointFine
				table.insert(lines, string.format("fine    x %.3f  y %.3f  z %.3f", fine.X, fine.Y, fine.Z))
				table.insert(lines, string.format("back    %.3f", c.AimPointBack))
				table.insert(lines, string.format("scale   %.2f", c.AimScale or c.Scale))
				if aimMode() == "PIVOT" then
					local rotation = c.AimRotation
					table.insert(
						lines,
						string.format(
							"rot     x %.1f  y %.1f  z %.1f",
							math.deg(rotation.X),
							math.deg(rotation.Y),
							math.deg(rotation.Z)
						)
					)
				end
			end
		else
			local offset = c.Offset
			local rotation = c.Rotation
			table.insert(lines, string.format("offset  x %.3f  y %.3f  z %.3f", offset.X, offset.Y, offset.Z))
			table.insert(
				lines,
				string.format(
					"rot     x %.1f  y %.1f  z %.1f",
					math.deg(rotation.X),
					math.deg(rotation.Y),
					math.deg(rotation.Z)
				)
			)
			table.insert(lines, string.format("scale   %.2f", c.Scale))
		end
		table.insert(lines, "arrows X/Y  PgUp/PgDn Z  [ ] scale")
		table.insert(lines, "I/K J/L U/O rot")
		table.insert(lines, "Shift fine  Ctrl coarse")
		table.insert(lines, "autosave: GUNTUNER -> свой файл")
		return table.concat(lines, "\n")
	end

	local function getOffset(): Vector3
		local _, c = currentWeapon()
		if isHands() then
			return c.Grip or Vector3.new(0.3, -0.5, -0.7)
		end
		if isAim() then
			if aimMode() == "BLOCK" then
				return c.AimOffset
			end
			return c.AimPointFine
		end
		return c.Offset
	end

	local function setOffset(value: Vector3)
		local _, c = currentWeapon()
		if isHands() then
			c.Grip = value
		elseif isAim() then
			if aimMode() == "BLOCK" then
				c.AimOffset = value
			else
				c.AimPointFine = value
			end
		else
			c.Offset = value
		end
	end

	local function getRotation(): Vector3
		local _, c = currentWeapon()
		if isHands() then
			return c.GripRotation or Vector3.new(0, 0, 0)
		end
		if isAim() then
			return c.AimRotation
		end
		return c.Rotation
	end

	local function setRotation(value: Vector3)
		local _, c = currentWeapon()
		if isHands() then
			c.GripRotation = value
		elseif isAim() then
			c.AimRotation = value
		else
			c.Rotation = value
		end
	end

	local function export()
		local weaponId, c = currentWeapon()
		local o = c.Offset
		local r = c.Rotation
		local ao = c.AimOffset
		local ar = c.AimRotation
		local af = c.AimPointFine
		print("-- " .. weaponId)
		print("{")
		print(string.format('\tAsset = "%s",', c.Asset))
		print(string.format('\tDisplayName = "%s",', c.DisplayName))
		print(string.format("\tLength = %.2f,", c.Length))
		print(string.format("\tOffset = Vector3.new(%.3f, %.3f, %.3f),", o.X, o.Y, o.Z))
		print(
			string.format(
				"\tRotation = Vector3.new(math.rad(%.1f), math.rad(%.1f), math.rad(%.1f)),",
				math.deg(r.X),
				math.deg(r.Y),
				math.deg(r.Z)
			)
		)
		print(string.format("\tScale = %.2f,", c.Scale))
		print(string.format("\tAimScale = %.2f,", c.AimScale or c.Scale))
		print(string.format("\tAimOffset = Vector3.new(%.3f, %.3f, %.3f),", ao.X, ao.Y, ao.Z))
		print(string.format("\tAimPointFine = Vector3.new(%.3f, %.3f, %.3f),", af.X, af.Y, af.Z))
		print(string.format("\tAimPointBack = %.3f,", c.AimPointBack))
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

	local function refresh()
		label.Text = format()
	end
	refreshUi = refresh

	refresh()
	-- Строка на старте: watcher сразу видит актуальные значения текущего ствола.
	queueSave()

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
			refresh()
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
		elseif key == Enum.KeyCode.LeftBracket then
			local _, c = currentWeapon()
			if isAim() then
				c.AimScale = math.max(0.3, (c.AimScale or c.Scale) - 0.05)
			elseif not isHands() then
				c.Scale = math.max(0.3, c.Scale - 0.05)
			end
		elseif key == Enum.KeyCode.RightBracket then
			local _, c = currentWeapon()
			if isAim() then
				c.AimScale = math.min(3, (c.AimScale or c.Scale) + 0.05)
			elseif not isHands() then
				c.Scale = math.min(3, c.Scale + 0.05)
			end
		else
			return
		end

		refresh()
		queueSave()
	end)
end

return GunTuner
