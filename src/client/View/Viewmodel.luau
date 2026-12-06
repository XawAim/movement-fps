--!strict
-- Оружие в руках от первого лица: модель, инерция, позы под движение.
-- Модель собирает HeldWeapon, здесь — только анимация камеры/рук.
-- Живёт на клиенте, другие игроки его не видят.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Movement = Shared:WaitForChild("Movement")

local Tuning = require(Movement:WaitForChild("Tuning"))
local HeldWeapon = require(script.Parent:WaitForChild("HeldWeapon"))
local WeaponViewConfig = require(script.Parent:WaitForChild("WeaponViewConfig"))
local WeaponAnimations = require(script.Parent:WaitForChild("WeaponAnimations"))
local Camos = require(Shared:WaitForChild("Weapons"):WaitForChild("Camos"))
local GunTuner = require(script.Parent.Parent:WaitForChild("Debug"):WaitForChild("GunTuner"))

export type Info = {
	speed: number,
	grounded: boolean,
	sprinting: boolean,
	tacSprint: boolean,
	sliding: boolean,
	crouching: boolean,
	diving: boolean,
	prone: boolean,
	mantling: boolean,
	verticalVelocity: number,
	lateral: number,
}

export type Handle = {
	setState: (info: Info) -> (),
	setVisible: (visible: boolean) -> (),
	setAiming: (value: boolean) -> (),
	setAdsTime: (seconds: number) -> (),
	setReloading: (value: boolean) -> (),
	getMuzzle: () -> BasePart,
	kick: (amount: number) -> (),
	shake: (pitch: number, yaw: number, back: number) -> (),
	playReload: (duration: number) -> (),
	stopAction: () -> (),
	cycleCamo: () -> string?,
}

local Viewmodel = {}

local function configPose(): CFrame
	local config = WeaponViewConfig
	return CFrame.new(config.Offset) * CFrame.Angles(config.Rotation.X, config.Rotation.Y, config.Rotation.Z)
end

function Viewmodel.start(): Handle
	if Config.Environment == "dev" then
		local c = WeaponViewConfig
		print(
			string.format(
				"[Viewmodel] scale %.2f | hip %.3f/%.3f/%.3f rot %.1f/%.1f/%.1f | ADS %.3f/%.3f/%.3f rot %.1f/%.1f/%.1f",
				c.Scale,
				c.Offset.X,
				c.Offset.Y,
				c.Offset.Z,
				math.deg(c.Rotation.X),
				math.deg(c.Rotation.Y),
				math.deg(c.Rotation.Z),
				c.AimOffset.X,
				c.AimOffset.Y,
				c.AimOffset.Z,
				math.deg(c.AimRotation.X),
				math.deg(c.AimRotation.Y),
				math.deg(c.AimRotation.Z)
			)
		)
	end

	local built = HeldWeapon.build("BerettaARX")
	if not built then
		warn("[Viewmodel] BerettaARX asset not found; weapon viewmodel disabled")
		local placeholder = Instance.new("Part")
		placeholder.Name = "MuzzlePoint"
		placeholder.Transparency = 1
		return {
			setState = function() end,
			setVisible = function() end,
			setAiming = function(_value: boolean) end,
			setAdsTime = function(_seconds: number) end,
			setReloading = function(_value: boolean) end,
			getMuzzle = function(): BasePart
				return placeholder
			end,
			kick = function(_amount: number) end,
			shake = function(_pitch: number, _yaw: number, _back: number) end,
			playReload = function(_duration: number) end,
			stopAction = function() end,
			cycleCamo = function(): string?
				return nil
			end,
		}
	end

	local model = built.model
	local muzzle = built.muzzle
	local camoSurfaces: { { surface: SurfaceAppearance, part: MeshPart, folder: Folder } } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("MeshPart") then
			local folder = descendant:FindFirstChild("Camos")
			if folder and folder:IsA("Folder") then
				for _, child in folder:GetChildren() do
					if child:IsA("SurfaceAppearance") then
						table.insert(camoSurfaces, { surface = child, part = descendant, folder = folder })
					end
				end
			end
		end
	end
	local camoIndex = if WeaponViewConfig.CamoDefault then 1 else 0

	local function setCamo(index: number)
		for _, entry in camoSurfaces do
			entry.surface.Parent = entry.folder
		end
		if index <= 0 then
			return
		end
		local camo = Camos[index]
		if not camo then
			return
		end
		for _, entry in camoSurfaces do
			if entry.surface.Name == camo.surface then
				entry.surface.Parent = entry.part
			end
		end
	end

	setCamo(camoIndex)
	local currentScale = WeaponViewConfig.Scale
	model:ScaleTo(model:GetScale() * currentScale)
	local aimLocal: CFrame? = nil
	local frontLocal: CFrame? = nil
	if built.aimPoint then
		aimLocal = model:GetPivot():ToObjectSpace(built.aimPoint.CFrame)
	end
	if built.frontSight then
		frontLocal = model:GetPivot():ToObjectSpace(built.frontSight.CFrame)
	end

	-- Временные R6-руки. Если персонаж R6 — клонируем его настоящие руки
	-- с цветами/материалами аватара; для R15 собираем R6-блоки из BodyColors.
	local function avatarArmColor(property: string): Color3
		local character = Players.LocalPlayer.Character
		local bodyColors = character and character:FindFirstChildOfClass("BodyColors")
		if bodyColors then
			local value = bodyColors[property]
			if value ~= nil then
				return value
			end
		end
		return Color3.fromRGB(255, 216, 0)
	end

	local armRig: { { part: BasePart, hand: Vector3, side: Vector3 } } = {}
	local armBackVector = Vector3.zero

	local function updateArm(entry: { part: BasePart, hand: Vector3, side: Vector3 })
		local hand = entry.hand + WeaponViewConfig.ArmOffset
		local shoulder = hand + armBackVector * WeaponViewConfig.ArmBack + entry.side
		local center = (hand + shoulder) * 0.5
		local length = (hand - shoulder).Magnitude
		entry.part.Size = Vector3.new(
			WeaponViewConfig.ArmThickness,
			WeaponViewConfig.ArmThickness,
			length * WeaponViewConfig.ArmLengthScale
		)
		entry.part.CFrame = CFrame.lookAt(center, hand)
			* CFrame.Angles(
				WeaponViewConfig.ArmRotation.X,
				WeaponViewConfig.ArmRotation.Y,
				WeaponViewConfig.ArmRotation.Z
			)
	end

	local function updateArms()
		for _, entry in armRig do
			updateArm(entry)
		end
	end

	local function makeArm(name: string, partName: string, hand: Vector3, side: Vector3, fallbackColor: Color3)
		local character = Players.LocalPlayer.Character
		local source = character and character:FindFirstChild(partName)
		local arm: BasePart
		if source and source:IsA("BasePart") then
			arm = source:Clone()
		else
			local block = Instance.new("Part")
			block.Color = fallbackColor
			arm = block
		end
		arm.Name = name
		arm.Transparency = 0
		arm.LocalTransparencyModifier = 0
		arm.Anchored = true
		arm.CanCollide = false
		arm.CanQuery = false
		arm.CanTouch = false
		arm.CastShadow = false
		arm.Material = Enum.Material.SmoothPlastic
		arm.Parent = model
		local entry = { part = arm, hand = hand, side = side }
		table.insert(armRig, entry)
		updateArm(entry)
	end

	if aimLocal then
		local rear = aimLocal.Position
		local muzzleLocal = model:GetPivot():ToObjectSpace(built.muzzle.CFrame).Position
		-- Правая — на заднюю рукоять, левая — на цевьё.
		-- Локальный X зеркалится из-за разворота оружия: правая рука
		-- визуально справа идёт к задней рукояти, левая — к цевью.
		armBackVector = (rear - muzzleLocal).Unit
		local rightHand = rear:Lerp(muzzleLocal, 0.14) + Vector3.new(-0.05, -0.5, 0)
		local leftHand = rear:Lerp(muzzleLocal, 0.56) + Vector3.new(0.05, -0.44, 0)
		makeArm("ViewmodelLeftArm", "Left Arm", leftHand, Vector3.new(0.42, 0.28, 0), avatarArmColor("LeftArmColor3"))
		makeArm(
			"ViewmodelRightArm",
			"Right Arm",
			rightHand,
			Vector3.new(-0.42, 0.28, 0),
			avatarArmColor("RightArmColor3")
		)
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
		tacSprint = false,
		sliding = false,
		crouching = false,
		diving = false,
		prone = false,
		mantling = false,
		verticalVelocity = 0,
		lateral = 0,
	}

	local slidePose = CFrame.new(0, -0.055, 0.06) * CFrame.Angles(math.rad(2), 0, math.rad(14))
	-- Спринт отводит приклад вниз/вперёд, а не в лицо.
	local sprintPose = CFrame.new(-0.06, -0.07, -0.12) * CFrame.Angles(math.rad(2), math.rad(16), math.rad(2))
	local tacSprintPose = CFrame.new(-0.03, -0.04, -0.06) * CFrame.Angles(math.rad(1), math.rad(8), 0)
	local crouchPose = CFrame.new(0, -0.035, 0.02) * CFrame.Angles(math.rad(2), 0, 0)
	local divePose = CFrame.new(0, -0.14, 0.14) * CFrame.Angles(math.rad(-22), 0, math.rad(11))
	local pronePose = CFrame.new(0, -0.11, 0.08) * CFrame.Angles(math.rad(-10), 0, 0)
	local mantlePose = CFrame.new(0, -0.025, 0.06) * CFrame.Angles(math.rad(6), 0, 0)

	local function catmullRom(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: number): Vector3
		local t2 = t * t
		local t3 = t2 * t
		return 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3)
	end

	local sway = CFrame.new()
	local swayPitch = 0
	local swayYaw = 0
	local swayRoll = 0
	local swayVelPitch = 0
	local swayVelYaw = 0
	local swayVelRoll = 0
	local lateralSmooth = 0
	local phase = 0
	local landDip = 0
	local jumpKick = 0
	local kick = 0
	local shakePitch = 0
	local shakeYaw = 0
	local shakeBack = 0
	local slideBlend = 0
	local sprintBlend = 0
	local tacSprintBlend = 0
	local crouchBlend = 0
	local diveBlend = 0
	local proneBlend = 0
	local mantleBlend = 0
	local wasGrounded = true
	local visible = true
	local player = Players.LocalPlayer

	-- Простое оружие-действие: перезарядка и осмотр.
	local actionKind: string? = nil
	local aimBlend = 0
	local reloading = false
	local actionTime = 0
	local actionSpeed = 1

	local function startAction(kind: string, duration: number?)
		local clip = WeaponAnimations[kind]
		if not clip then
			return
		end
		actionKind = kind
		actionTime = 0
		actionSpeed = if duration and duration > 0 then clip.duration / duration else 1
	end

	local function stopAction()
		actionKind = nil
		actionTime = 0
		actionSpeed = 1
	end

	local aiming = false
	local adsLerp = Tuning.AimLerp

	local function setAiming(value: boolean)
		aiming = value
	end

	local function setAdsTime(seconds: number)
		if seconds > 0 then
			adsLerp = -math.log(0.05) / seconds
		end
	end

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
	weaponLabel.Text = "BERETTA ARX"
	weaponLabel.Parent = weaponGui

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
		if input.KeyCode == Enum.KeyCode.F then
			if reloading then
				return
			end
			startAction("inspect")
		end
	end)

	local function hideCharacter(hidden: boolean)
		local character = Players.LocalPlayer.Character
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

			-- Дыхание/свей от мыши. В ADS он почти полностью гасится,
			-- иначе мушка уезжает с центра, а хитмаркер остаётся в центре.
			aimBlend += ((if aiming then 1 else 0) - aimBlend) * (1 - math.exp(-adsLerp * dt))
			local swayScale = 1 - aimBlend
			local delta = UserInputService:GetMouseDelta()
			local targetPitch = math.clamp(-delta.Y * 0.002, -0.09, 0.09) * swayScale
			local targetYaw = math.clamp(-delta.X * 0.002, -0.09, 0.09) * swayScale
			local targetRoll = math.clamp(-delta.X * 0.0014, -0.07, 0.07) * swayScale

			-- Пружина вместо мгновенного Lerp: мышь даёт импульс, оружие
			-- догоняет и мягко возвращается, не дёргая прицел.
			local function spring(value: number, velocity: number, target: number): (number, number)
				local nextVelocity = (velocity + (target - value) * Tuning.ViewmodelSwayStiffness * dt)
					* math.exp(-Tuning.ViewmodelSwayDamping * dt)
				return value + nextVelocity * dt, nextVelocity
			end
			swayPitch, swayVelPitch = spring(swayPitch, swayVelPitch, targetPitch)
			swayYaw, swayVelYaw = spring(swayYaw, swayVelYaw, targetYaw)
			swayRoll, swayVelRoll = spring(swayRoll, swayVelRoll, targetRoll)
			sway = CFrame.Angles(swayPitch, swayYaw, swayRoll)

			-- Плавные переходы поз.
			local groundedSprint = state.grounded
				and state.sprinting
				and state.speed > Tuning.WalkSpeed + 1
				and not state.sliding
				and not state.prone
				and not state.mantling

			slideBlend += ((if state.sliding then 1 else 0) - slideBlend) * (1 - math.exp(-12 * dt))
			sprintBlend += ((if groundedSprint then 1 else 0) - sprintBlend) * (1 - math.exp(-9 * dt))
			tacSprintBlend += ((if groundedSprint and state.tacSprint then 1 else 0) - tacSprintBlend) * (1 - math.exp(
				-9 * dt
			))
			crouchBlend += ((if state.crouching then 1 else 0) - crouchBlend) * (1 - math.exp(-9 * dt))
			diveBlend += ((if state.diving then 1 else 0) - diveBlend) * (1 - math.exp(-10 * dt))
			proneBlend += ((if state.prone then 1 else 0) - proneBlend) * (1 - math.exp(-10 * dt))
			mantleBlend += ((if state.mantling then 1 else 0) - mantleBlend) * (1 - math.exp(-12 * dt))

			-- Просадка при приземлении.
			if state.grounded and not wasGrounded then
				landDip = math.clamp(
					state.verticalVelocity * Tuning.ViewmodelLandingDipScale,
					-Tuning.ViewmodelLandingDipMax,
					0
				)
			end
			if not state.grounded and wasGrounded then
				jumpKick = Tuning.ViewmodelJumpKick
			end
			wasGrounded = state.grounded
			landDip += (0 - landDip) * (1 - math.exp(-14 * dt))
			jumpKick += (0 - jumpKick) * (1 - math.exp(-Tuning.ViewmodelJumpKickRecovery * dt))
			kick += (0 - kick) * (1 - math.exp(-16 * dt))
			local shakeDecay = math.exp(-22 * dt)
			shakePitch *= shakeDecay
			shakeYaw *= shakeDecay
			shakeBack *= shakeDecay

			-- Покачивание при беге.
			local speedFactor = math.clamp(state.speed / Tuning.SprintSpeed, 0, 1.25)
			phase += dt * (if state.grounded then 6 + state.speed * 0.4 else 2.5)

			local bobX = math.cos(phase) * 0.007 * speedFactor
			local bobY = math.sin(phase * 2) * 0.004 * speedFactor
			local walkFactor = if state.grounded and not state.sliding and not state.diving then speedFactor else 0
			local walkSway = math.sin(phase) * Tuning.ViewmodelWalkSwayRoll * walkFactor
			local walkShift = math.sin(phase) * Tuning.ViewmodelWalkSwayPosition * walkFactor
			local airTilt = math.clamp(-state.verticalVelocity * 0.0018, -0.09, 0.09)
			lateralSmooth += (state.lateral - lateralSmooth) * (1 - math.exp(-Tuning.ViewmodelStrafeLerp * dt))
			local lateralLean = -lateralSmooth * Tuning.ViewmodelStrafeRoll

			if WeaponViewConfig.Scale ~= currentScale then
				model:ScaleTo(model:GetScale() * (WeaponViewConfig.Scale / currentScale))
				currentScale = WeaponViewConfig.Scale
				if built.aimPoint then
					aimLocal = model:GetPivot():ToObjectSpace(built.aimPoint.CFrame)
				end
				if built.frontSight then
					frontLocal = model:GetPivot():ToObjectSpace(built.frontSight.CFrame)
				end
			end

			local actionPose = CFrame.new()
			if actionKind then
				actionTime += dt * actionSpeed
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
					local keyIndex = 1
					for index = 2, #keys do
						keyIndex = index - 1
						if actionTime <= keys[index][1] then
							break
						end
					end
					local key0 = keys[math.max(keyIndex - 1, 1)]
					local key1 = keys[keyIndex]
					local key2 = keys[math.min(keyIndex + 1, #keys)]
					local key3 = keys[math.min(keyIndex + 2, #keys)]
					local offset = catmullRom(
						key0[2] :: Vector3,
						key1[2] :: Vector3,
						key2[2] :: Vector3,
						key3[2] :: Vector3,
						alpha
					)
					local rotation = catmullRom(
						key0[3] :: Vector3,
						key1[3] :: Vector3,
						key2[3] :: Vector3,
						key3[3] :: Vector3,
						alpha
					)
					actionPose = CFrame.new(offset) * CFrame.fromEulerAnglesXYZ(rotation.X, rotation.Y, rotation.Z)
				end
			end

			local moveScale = 1 - aimBlend
			local bobScale = 1 - aimBlend
			local tiltScale = 1 - aimBlend
			local aimPose
			if aimLocal and frontLocal and (frontLocal.Position - aimLocal.Position).Magnitude > 1e-4 then
				-- Выравниваем оружие не по одной точке, а по линии
				-- задний прицел → мушка. Тогда обе части смотрят
				-- в центр камеры, а не расходятся.
				local rear = aimLocal.Position
				local sight = (frontLocal.Position - rear).Unit
				local targetPos = Vector3.new(
					WeaponViewConfig.AimPointFine.X,
					WeaponViewConfig.AimPointFine.Y,
					-WeaponViewConfig.AimPointBack + WeaponViewConfig.AimPointFine.Z
				)
				local align = CFrame.lookAt(Vector3.zero, sight):Inverse()
				local aimAbsolute = CFrame.new(targetPos) * align * CFrame.new(-rear)
				aimPose = configPose():Inverse() * aimAbsolute
			elseif aimLocal then
				local target = CFrame.new(0, 0, -WeaponViewConfig.AimPointBack)
					* CFrame.Angles(
						WeaponViewConfig.AimRotation.X,
						WeaponViewConfig.AimRotation.Y,
						WeaponViewConfig.AimRotation.Z
					)
					* CFrame.new(WeaponViewConfig.AimPointFine)
				aimPose = configPose():Inverse() * target * aimLocal:Inverse()
			else
				aimPose = CFrame.new(WeaponViewConfig.AimOffset)
					* CFrame.Angles(
						WeaponViewConfig.AimRotation.X,
						WeaponViewConfig.AimRotation.Y,
						WeaponViewConfig.AimRotation.Z
					)
			end
			-- Дыхание в ADS: плавное, не зависит от ввода и не дёргается при стрейфе.
			local swayClock = os.clock()
			local adsSway = CFrame.new(math.sin(swayClock * 1.3) * 0.0015, math.cos(swayClock * 1.7) * 0.001, 0)

			local kickPose = CFrame.new(0, 0, kick + shakeBack) * CFrame.Angles(-kick * 1.2 + shakePitch, shakeYaw, 0)
			local pose = configPose()
				* sway
				* CFrame.new(
					bobX * bobScale + walkShift * moveScale + lateralSmooth * Tuning.ViewmodelStrafePosition * moveScale,
					bobY * bobScale + landDip * (1 - aimBlend * 0.45) - jumpKick * moveScale,
					0
				)
				* CFrame.Angles(airTilt * tiltScale + jumpKick * 2 * moveScale, 0, (lateralLean + walkSway) * tiltScale)
				* kickPose
			pose = pose * CFrame.new():Lerp(slidePose, slideBlend * moveScale)
			pose = pose * CFrame.new():Lerp(sprintPose, sprintBlend * moveScale)
			pose = pose * CFrame.new():Lerp(tacSprintPose, tacSprintBlend * moveScale)
			pose = pose * CFrame.new():Lerp(crouchPose, crouchBlend * moveScale)
			pose = pose * CFrame.new():Lerp(divePose, diveBlend * moveScale)
			pose = pose * CFrame.new():Lerp(pronePose, proneBlend * moveScale)
			pose = pose * CFrame.new():Lerp(mantlePose, mantleBlend * moveScale)
			pose = pose * CFrame.new():Lerp(adsSway, aimBlend)
			pose = pose * CFrame.new():Lerp(aimPose, aimBlend)
			pose = pose * actionPose

			updateArms()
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
			end
			hideCharacter(value)
		end,
		setAiming = setAiming,
		setAdsTime = setAdsTime,
		setReloading = function(value: boolean)
			reloading = value
		end,
		getMuzzle = function(): BasePart
			return muzzle
		end,
		kick = function(amount: number)
			kick = math.clamp(kick + amount, 0, 0.14)
		end,
		shake = function(pitch: number, yaw: number, back: number)
			shakePitch = math.clamp(shakePitch + pitch, -0.09, 0.09)
			shakeYaw = math.clamp(shakeYaw + yaw, -0.09, 0.09)
			shakeBack = math.clamp(shakeBack + back, -0.03, 0.05)
		end,
		playReload = function(duration: number)
			startAction("reload", duration)
		end,
		stopAction = stopAction,
		cycleCamo = function(): string?
			camoIndex += 1
			if camoIndex > #Camos then
				camoIndex = 0
			end
			setCamo(camoIndex)
			if camoIndex == 0 then
				return "CAMO OFF"
			end
			return Camos[camoIndex].label
		end,
	}
end

return Viewmodel
