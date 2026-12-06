--!strict
-- Оружие в руках от первого лица: модель, инерция, позы под движение.
-- Модель собирает WeaponModel, здесь — только анимация камеры/рук.
-- Живёт на клиенте, другие игроки его не видят.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))
local TestGuns = require(Shared:WaitForChild("Weapons"):WaitForChild("TestGuns"))
local HeldWeapon = require(script.Parent:WaitForChild("HeldWeapon"))
local WeaponModel = require(script.Parent:WaitForChild("WeaponModel"))
local WeaponViewConfig = require(script.Parent:WaitForChild("WeaponViewConfig"))
local WeaponAnimations = require(script.Parent:WaitForChild("WeaponAnimations"))
local CameraFx = require(script.Parent.Parent:WaitForChild("Camera"):WaitForChild("CameraFx"))
local GunTuner = require(script.Parent.Parent:WaitForChild("Debug"):WaitForChild("GunTuner"))

export type Info = {
	speed: number,
	grounded: boolean,
	sprinting: boolean,
	sliding: boolean,
	crouching: boolean,
	diving: boolean,
	prone: boolean,
	verticalVelocity: number,
}

export type Handle = {
	setState: (info: Info) -> (),
	setVisible: (visible: boolean) -> (),
	getMuzzle: () -> BasePart,
}

local Viewmodel = {}

local BASE_PROFILE = {
	Offset = Vector3.new(0.4, -0.34, -1.25),
	Rotation = Vector3.new(0, math.rad(4), 0),
	Scale = 0.5,
	AimOffset = Vector3.new(-0.2, 0.12, 0.14),
	AimRotation = Vector3.new(0, math.rad(-3), 0),
}

local WEAPON_PROFILES = {
	["colt-m4"] = {
		Offset = Vector3.new(0.27, -0.23, -0.78),
		Rotation = Vector3.new(0, math.pi, 0),
		Scale = 0.55,
		AimOffset = Vector3.new(-0.12, 0.08, 0.12),
		AimRotation = Vector3.new(0, math.pi, 0),
	},
}

local function applyProfile(assetName: string)
	local profile = WEAPON_PROFILES[assetName] or BASE_PROFILE
	WeaponViewConfig.Offset = profile.Offset
	WeaponViewConfig.Rotation = profile.Rotation
	WeaponViewConfig.Scale = profile.Scale
	WeaponViewConfig.AimOffset = profile.AimOffset
	WeaponViewConfig.AimRotation = profile.AimRotation
end

local function configPose(): CFrame
	local config = WeaponViewConfig
	return CFrame.new(config.Offset) * CFrame.Angles(config.Rotation.X, config.Rotation.Y, config.Rotation.Z)
end

function Viewmodel.start(): Handle
	local built = HeldWeapon.build() or WeaponModel.buildSMG()
	local model = built.model
	local currentScale = 1

	local weaponNames: { string } = {}
	for _, gun in TestGuns do
		table.insert(weaponNames, gun.asset)
	end

	-- Отладчик не должен валить весь viewmodel, если что-то не сошлось.
	local tunerOk, tunerErr = pcall(GunTuner.start)
	if not tunerOk then
		warn("[Viewmodel] GunTuner failed: " .. tostring(tunerErr))
	end

	local camera = Workspace.CurrentCamera
	if camera then
		model.Parent = camera
	end

	local state: Info = {
		speed = 0,
		grounded = true,
		sprinting = false,
		sliding = false,
		crouching = false,
		diving = false,
		prone = false,
		verticalVelocity = 0,
	}

	local slidePose = CFrame.new(0, -0.045, 0.05) * CFrame.Angles(math.rad(2), 0, math.rad(12))
	local sprintPose = CFrame.new(-0.02, 0.012, 0.02) * CFrame.Angles(math.rad(3), math.rad(-5), 0)
	local crouchPose = CFrame.new(0, -0.03, 0.02) * CFrame.Angles(math.rad(2), 0, 0)
	local divePose = CFrame.new(0, -0.09, 0.1) * CFrame.Angles(math.rad(-14), 0, math.rad(8))

	local sway = CFrame.new()
	local phase = 0
	local landDip = 0
	local slideBlend = 0
	local sprintBlend = 0
	local crouchBlend = 0
	local diveBlend = 0
	local wasGrounded = true
	local visible = true
	local player = Players.LocalPlayer

	-- Простое оружие-действие: перезарядка и осмотр.
	local actionKind: string? = nil
	local aimBlend = 0
	local actionTime = 0

	local function startAction(kind: string)
		local clip = WeaponAnimations[kind]
		if not clip then
			return
		end
		actionKind = kind
		actionTime = 0
	end

	local aiming = false
	CameraFx.setAiming(false)

	local playerGui = player:WaitForChild("PlayerGui")
	local weaponGui = Instance.new("ScreenGui")
	weaponGui.Name = "WeaponSelect"
	weaponGui.ResetOnSpawn = false
	weaponGui.IgnoreGuiInset = true
	weaponGui.Parent = playerGui

	local weaponLabel = Instance.new("TextLabel")
	weaponLabel.Name = "WeaponName"
	weaponLabel.AnchorPoint = Vector2.new(0.5, 1)
	weaponLabel.Position = UDim2.new(0.5, 0, 1, -76)
	weaponLabel.Size = UDim2.fromOffset(320, 24)
	weaponLabel.BackgroundTransparency = 1
	weaponLabel.Font = Enum.Font.GothamMedium
	weaponLabel.TextSize = 14
	weaponLabel.TextColor3 = Color3.fromRGB(225, 230, 238)
	weaponLabel.Text = "HONEY BADGER"
	weaponLabel.Parent = weaponGui

	local function equipWeapon(assetName: string)
		local nextBuilt = HeldWeapon.build(assetName)
		if not nextBuilt then
			warn("[Weapons] failed to build " .. assetName)
			return
		end
		print("[Weapons] equip " .. assetName)
		built.model:Destroy()
		built = nextBuilt
		model = nextBuilt.model
		currentScale = 1
		applyProfile(assetName)
		weaponLabel.Text = string.upper(string.gsub(assetName, "_", " "))
		local currentCamera = Workspace.CurrentCamera
		if currentCamera then
			model.Parent = currentCamera
		end
	end

	local weaponBar = Instance.new("Frame")
	weaponBar.Name = "WeaponBar"
	weaponBar.AnchorPoint = Vector2.new(0.5, 1)
	weaponBar.Position = UDim2.new(0.5, 0, 1, -44)
	weaponBar.Size = UDim2.fromOffset(760, 30)
	weaponBar.BackgroundTransparency = 1
	weaponBar.Parent = weaponGui

	local weaponLayout = Instance.new("UIListLayout")
	weaponLayout.FillDirection = Enum.FillDirection.Horizontal
	weaponLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	weaponLayout.Padding = UDim.new(0, 4)
	weaponLayout.Parent = weaponBar

	for index, gun in TestGuns do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(64, 26)
		button.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
		button.BackgroundTransparency = 0.2
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamMedium
		button.TextSize = 11
		button.TextColor3 = Color3.fromRGB(225, 230, 238)
		button.Text = string.format("%d %s", if index == 10 then 0 else index, gun.display)
		button.Parent = weaponBar

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 5)
		corner.Parent = button

		button.Activated:Connect(function()
			equipWeapon(gun.asset)
		end)
	end

	local actionGui = Instance.new("ScreenGui")
	actionGui.Name = "WeaponActions"
	actionGui.ResetOnSpawn = false
	actionGui.Parent = playerGui

	local actionFrame = Instance.new("Frame")
	actionFrame.Position = UDim2.new(1, -230, 1, -122)
	actionFrame.Size = UDim2.fromOffset(214, 100)
	actionFrame.BackgroundTransparency = 1
	actionFrame.Parent = actionGui

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = actionFrame

	local function makeActionButton(text: string, order: number, kind: string)
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(214, 28)
		button.LayoutOrder = order
		button.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
		button.BackgroundTransparency = 0.15
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamMedium
		button.TextSize = 13
		button.TextColor3 = Color3.fromRGB(225, 230, 238)
		button.Text = text
		button.AutoButtonColor = true
		button.Parent = actionFrame

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = button

		button.Activated:Connect(function()
			startAction(kind)
		end)
	end

	makeActionButton("RELOAD   [R]", 1, "reload")
	makeActionButton("INSPECT  [F]", 2, "inspect")

	local aimHint = Instance.new("TextLabel")
	aimHint.Size = UDim2.fromOffset(214, 20)
	aimHint.LayoutOrder = 3
	aimHint.BackgroundTransparency = 1
	aimHint.Font = Enum.Font.GothamMedium
	aimHint.TextSize = 11
	aimHint.TextColor3 = Color3.fromRGB(150, 155, 165)
	aimHint.Text = "HOLD RMB — AIM"
	aimHint.Parent = actionFrame

	UserInputService.InputBegan:Connect(function(input: InputObject, _processed: boolean)
		if UserInputService:GetFocusedTextBox() then
			return
		end
		local number = if input.KeyCode.Value >= Enum.KeyCode.One.Value
				and input.KeyCode.Value <= Enum.KeyCode.Nine.Value
			then input.KeyCode.Value - Enum.KeyCode.One.Value + 1
			elseif input.KeyCode == Enum.KeyCode.Zero then 10
			else 0
		if number > 0 and weaponNames[number] then
			equipWeapon(weaponNames[number])
		elseif input.KeyCode == Enum.KeyCode.R then
			startAction("reload")
		elseif input.KeyCode == Enum.KeyCode.F then
			startAction("inspect")
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			aiming = true
			CameraFx.setAiming(true)
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			aiming = false
			CameraFx.setAiming(false)
		end
	end)

	local function hideCharacter(hidden: boolean)
		local character = player.Character
		if not character then
			return
		end
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.LocalTransparencyModifier = if hidden then 1 else 0
				descendant.Transparency = if hidden then 1 else 0
			end
		end
	end

	hideCharacter(true)

	-- В тестовой сцене стоят гигантские статичные персонажи; в первом лице они закрывают кадр.
	for _, candidate in Workspace:GetChildren() do
		if candidate:IsA("Model") and candidate:FindFirstChildOfClass("Humanoid") then
			for _, descendant in candidate:GetDescendants() do
				if descendant:IsA("BasePart") then
					descendant.LocalTransparencyModifier = 1
					descendant.Transparency = 1
				end
			end
		end
	end

	player.CharacterAdded:Connect(function()
		task.wait(0.1)
		hideCharacter(visible)
	end)

	RunService:BindToRenderStep("Viewmodel", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
		local ok, err = pcall(function()
			local currentCamera = Workspace.CurrentCamera
			if not currentCamera then
				return
			end

			if not visible then
				if model.Parent then
					model.Parent = nil
				end
				return
			end

			-- Кастомный аватар может возвращать прозрачность каждый кадр.
			hideCharacter(true)

			if model.Parent ~= currentCamera then
				model.Parent = currentCamera
			end

			-- Покачивание от мыши.
			local delta = UserInputService:GetMouseDelta()
			local targetSway = CFrame.Angles(
				math.clamp(-delta.Y * 0.0016, -0.07, 0.07),
				math.clamp(-delta.X * 0.0016, -0.07, 0.07),
				math.clamp(-delta.X * 0.0011, -0.06, 0.06)
			)
			sway = sway:Lerp(targetSway, 1 - math.exp(-14 * dt))

			-- Плавные переходы поз.
			slideBlend += ((if state.sliding then 1 else 0) - slideBlend) * (1 - math.exp(-10 * dt))
			local sprintTarget = if state.sprinting
					and state.grounded
					and not state.sliding
					and not state.prone
				then 1
				else 0
			sprintBlend += (sprintTarget - sprintBlend) * (1 - math.exp(-8 * dt))
			crouchBlend += ((if state.crouching then 1 else 0) - crouchBlend) * (1 - math.exp(-9 * dt))
			diveBlend += ((if state.diving or state.prone then 1 else 0) - diveBlend) * (1 - math.exp(-9 * dt))

			-- Просадка при приземлении.
			if state.grounded and not wasGrounded then
				landDip = math.clamp(
					state.verticalVelocity * Tuning.ViewmodelLandingDipScale,
					-Tuning.ViewmodelLandingDipMax,
					0
				)
			end
			wasGrounded = state.grounded
			landDip += (0 - landDip) * (1 - math.exp(-12 * dt))

			-- Покачивание при беге.
			local speedFactor = math.clamp(state.speed / Tuning.WalkSpeed, 0, 1.6)
			phase += dt * (if state.grounded then 5 + state.speed * 0.45 else 2)

			local bobX = math.cos(phase) * 0.006 * speedFactor
			local bobY = math.sin(phase * 2) * 0.004 * speedFactor

			if WeaponViewConfig.Scale ~= currentScale then
				model:ScaleTo(WeaponViewConfig.Scale / currentScale)
				currentScale = WeaponViewConfig.Scale
			end

			local actionPose = CFrame.new()
			if actionKind then
				actionTime += dt
				local clip = WeaponAnimations[actionKind]
				if not clip or actionTime >= clip.duration then
					actionKind = nil
				else
					local keys = clip.keys
					local previous = keys[1]
					local nextKey = keys[#keys]
					for index = 2, #keys do
						if actionTime <= keys[index][1] then
							previous = keys[index - 1]
							nextKey = keys[index]
							break
						end
					end

					local timeStart = previous[1] :: number
					local timeEnd = nextKey[1] :: number
					local alpha = if timeEnd > timeStart
						then math.clamp((actionTime - timeStart) / (timeEnd - timeStart), 0, 1)
						else 0
					local offsetA = previous[2] :: Vector3
					local offsetB = nextKey[2] :: Vector3
					local rotationA = previous[3] :: Vector3
					local rotationB = nextKey[3] :: Vector3
					local offset = offsetA:Lerp(offsetB, alpha)
					local rotation = rotationA:Lerp(rotationB, alpha)
					actionPose = CFrame.new(offset) * CFrame.fromEulerAnglesXYZ(rotation.X, rotation.Y, rotation.Z)
				end
			end

			aimBlend += ((if aiming then 1 else 0) - aimBlend) * (1 - math.exp(-12 * dt))
			local aimPose = CFrame.new(WeaponViewConfig.AimOffset)
				* CFrame.Angles(
					WeaponViewConfig.AimRotation.X,
					WeaponViewConfig.AimRotation.Y,
					WeaponViewConfig.AimRotation.Z
				)

			local pose = configPose() * sway * CFrame.new(bobX, bobY + landDip, 0)
			pose = pose * CFrame.new():Lerp(slidePose, slideBlend)
			pose = pose * CFrame.new():Lerp(sprintPose, sprintBlend)
			pose = pose * CFrame.new():Lerp(crouchPose, crouchBlend)
			pose = pose * CFrame.new():Lerp(divePose, diveBlend)
			pose = pose * CFrame.new():Lerp(aimPose, aimBlend)
			pose = pose * actionPose

			model:PivotTo(currentCamera.CFrame * pose)
		end)
		if not ok then
			warn("[Viewmodel] " .. tostring(err))
		end
	end)

	return {
		setState = function(info: Info)
			state = info
		end,
		setVisible = function(value: boolean)
			visible = value
			actionGui.Enabled = value
			if not value then
				aiming = false
				CameraFx.setAiming(false)
			end
			hideCharacter(value)
		end,
		getMuzzle = function(): BasePart
			return built.muzzle
		end,
	}
end

return Viewmodel
