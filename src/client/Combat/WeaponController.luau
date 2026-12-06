--!strict
-- Клиентский сандбокс-бой: LMB -> FireRequest, ShotResult -> трассер и хитмаркер.
-- Патроны пока бесконечные; это первый боевой срез.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Weapons = require(Shared:WaitForChild("Weapons"):WaitForChild("Definitions"))
local Feel = require(Shared:WaitForChild("Weapons"):WaitForChild("Feel"))

local CameraFx = require(script.Parent.Parent:WaitForChild("Camera"):WaitForChild("CameraFx"))
local Controller = require(script.Parent.Parent:WaitForChild("Movement"):WaitForChild("Controller"))

local WeaponController = {}
local started = false
local sequence = 0
local firing = false
local aiming = false
local adsFromSlide = false
local sprintRestoreOnUnzoom = false
local accumulator = 0
local shotIndex = 0
local lastShotAt = 0
local wasSprinting = false
local sprintBlockUntil = 0

local WEAPON_ID = "beretta_arx"

local function makeCrosshair(parent: Instance)
	local center = Instance.new("Frame")
	center.Name = "Crosshair"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromOffset(1, 1)
	center.BackgroundTransparency = 1
	center.Parent = parent

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(2, 2)
	dot.BackgroundColor3 = Color3.fromRGB(240, 244, 250)
	dot.BorderSizePixel = 0
	dot.Parent = center

	local lines: { { frame: Frame, direction: Vector2 } } = {}
	local crosshair = {
		gap = 8,
		baseGap = 8,
		maxGap = 24,
	}

	local function apply()
		for _, entry in lines do
			entry.frame.Position =
				UDim2.new(0.5, entry.direction.X * crosshair.gap, 0.5, entry.direction.Y * crosshair.gap)
		end
	end

	for _, direction in { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) } do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Size = if direction.X == 0 then UDim2.fromOffset(2, 6) else UDim2.fromOffset(6, 2)
		line.BackgroundColor3 = Color3.fromRGB(240, 244, 250)
		line.BackgroundTransparency = 0.15
		line.BorderSizePixel = 0
		line.Parent = center
		table.insert(lines, { frame = line, direction = direction })
	end

	return {
		setVisible = function(visible: boolean)
			center.Visible = visible
		end,
		kick = function(amount: number)
			crosshair.gap = math.min(crosshair.maxGap, crosshair.gap + amount)
			apply()
		end,
		update = function(dt: number)
			crosshair.gap = math.max(crosshair.baseGap, crosshair.gap - 30 * dt)
			apply()
		end,
		apply = apply,
	}
end

function WeaponController.start()
	if started then
		return
	end
	started = true

	local weapon = Weapons[WEAPON_ID]
	local feel = Feel[WEAPON_ID]
	if not weapon or not feel then
		warn("[WeaponController] missing weapon definition or feel " .. WEAPON_ID)
		return
	end

	Controller.setAdsTime(weapon.adsTime)

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	local crosshair = makeCrosshair(gui)

	local patternFolder = Instance.new("Folder")
	patternFolder.Name = "PatternMarks"
	patternFolder.Parent = Workspace

	local patternMarks: { BasePart } = {}

	local function addPatternMark(point: Vector3)
		local mark = Instance.new("Part")
		mark.Name = "PatternMark"
		mark.Anchored = true
		mark.CanCollide = false
		mark.CanQuery = false
		mark.CanTouch = false
		mark.CastShadow = false
		mark.Material = Enum.Material.Neon
		mark.Color = Color3.fromRGB(255, 190, 90)
		mark.Transparency = 0.05
		mark.Shape = Enum.PartType.Ball
		mark.Size = Vector3.new(0.09, 0.09, 0.09)
		mark.CFrame = CFrame.new(point)
		mark.Parent = patternFolder
		table.insert(patternMarks, mark)

		if #patternMarks > 250 then
			local oldest = table.remove(patternMarks, 1)
			if oldest then
				oldest:Destroy()
			end
		end
	end

	local function clearPatternMarks()
		for _, mark in patternMarks do
			mark:Destroy()
		end
		table.clear(patternMarks)
	end

	local hitmarker = Instance.new("Frame")
	hitmarker.Name = "Hitmarker"
	hitmarker.AnchorPoint = Vector2.new(0.5, 0.5)
	hitmarker.Position = UDim2.fromScale(0.5, 0.5)
	hitmarker.Size = UDim2.fromOffset(28, 28)
	hitmarker.BackgroundTransparency = 1
	hitmarker.Parent = gui

	local hitScale = Instance.new("UIScale")
	hitScale.Scale = 1
	hitScale.Parent = hitmarker

	local hitLines: { Frame } = {}
	for _, config in
		{
			{ offset = Vector2.new(-5, -5), rotation = 45 },
			{ offset = Vector2.new(5, -5), rotation = -45 },
			{ offset = Vector2.new(-5, 5), rotation = -45 },
			{ offset = Vector2.new(5, 5), rotation = 45 },
		}
	do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.new(0.5, config.offset.X, 0.5, config.offset.Y)
		line.Size = UDim2.fromOffset(2, 9)
		line.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
		line.BackgroundTransparency = 1
		line.BorderSizePixel = 0
		line.Rotation = config.rotation
		line.Parent = hitmarker
		table.insert(hitLines, line)
	end

	local fireRemote = Remotes.get("FireRequest") :: any
	local resultRemote = Remotes.get("ShotResult") :: any

	local ammo = {
		magazine = weapon.magazine,
		reserve = weapon.reserve,
		reloading = false,
	}
	local reloadToken = 0

	local reloadSound = Instance.new("Sound")
	reloadSound.SoundId = feel.reloadSoundId
	reloadSound.Volume = 0.35
	reloadSound.Parent = SoundService

	local reloadFinishSound = Instance.new("Sound")
	reloadFinishSound.SoundId = feel.reloadFinishSoundId
	reloadFinishSound.Volume = 0.3
	reloadFinishSound.Parent = SoundService

	local ammoPanel = Instance.new("Frame")
	ammoPanel.Name = "Ammo"
	ammoPanel.AnchorPoint = Vector2.new(1, 1)
	ammoPanel.Position = UDim2.new(1, -24, 1, -24)
	ammoPanel.Size = UDim2.fromOffset(176, 64)
	ammoPanel.BackgroundColor3 = Color3.fromRGB(12, 13, 17)
	ammoPanel.BackgroundTransparency = 0.25
	ammoPanel.BorderSizePixel = 0
	ammoPanel.Parent = gui

	local ammoCorner = Instance.new("UICorner")
	ammoCorner.CornerRadius = UDim.new(0, 8)
	ammoCorner.Parent = ammoPanel

	local magazineLabel = Instance.new("TextLabel")
	magazineLabel.Position = UDim2.fromOffset(12, 2)
	magazineLabel.Size = UDim2.fromOffset(92, 38)
	magazineLabel.BackgroundTransparency = 1
	magazineLabel.Font = Enum.Font.Code
	magazineLabel.TextSize = 30
	magazineLabel.TextXAlignment = Enum.TextXAlignment.Left
	magazineLabel.TextColor3 = Color3.fromRGB(240, 244, 250)
	magazineLabel.Text = tostring(ammo.magazine)
	magazineLabel.Parent = ammoPanel

	local reserveLabel = Instance.new("TextLabel")
	reserveLabel.Position = UDim2.fromOffset(96, 16)
	reserveLabel.Size = UDim2.fromOffset(68, 24)
	reserveLabel.BackgroundTransparency = 1
	reserveLabel.Font = Enum.Font.Code
	reserveLabel.TextSize = 14
	reserveLabel.TextXAlignment = Enum.TextXAlignment.Left
	reserveLabel.TextColor3 = Color3.fromRGB(150, 154, 164)
	reserveLabel.Text = "/ " .. tostring(ammo.reserve)
	reserveLabel.Parent = ammoPanel

	local reloadLabel = Instance.new("TextLabel")
	reloadLabel.Position = UDim2.fromOffset(12, 40)
	reloadLabel.Size = UDim2.fromOffset(150, 18)
	reloadLabel.BackgroundTransparency = 1
	reloadLabel.Font = Enum.Font.GothamBold
	reloadLabel.TextSize = 11
	reloadLabel.TextXAlignment = Enum.TextXAlignment.Left
	reloadLabel.TextColor3 = Color3.fromRGB(226, 98, 46)
	reloadLabel.Text = "RELOADING"
	reloadLabel.Visible = false
	reloadLabel.Parent = ammoPanel

	local function renderAmmo()
		magazineLabel.Text = tostring(ammo.magazine)
		reserveLabel.Text = "/ " .. tostring(ammo.reserve)
		magazineLabel.TextColor3 = if ammo.magazine <= 0
			then Color3.fromRGB(255, 92, 74)
			else Color3.fromRGB(240, 244, 250)
		reloadLabel.Visible = ammo.reloading
	end

	local function cancelReload()
		if not ammo.reloading then
			return
		end
		ammo.reloading = false
		reloadToken += 1
		Controller.stopAction()
		renderAmmo()
	end

	local function requestReload()
		if
			ammo.reloading
			or ammo.magazine >= weapon.magazine
			or ammo.reserve <= 0
			or Controller.isSprinting()
			or Controller.isSliding()
		then
			return
		end

		local reloadDuration = if ammo.magazine <= 0 then weapon.reloadTimeEmpty else weapon.reloadTime
		ammo.reloading = true
		reloadToken += 1
		local token = reloadToken
		renderAmmo()
		Controller.playReloadAnimation(reloadDuration)
		if reloadSound.SoundId ~= "" then
			reloadSound:Play()
		end

		task.delay(reloadDuration, function()
			if token ~= reloadToken or not ammo.reloading then
				return
			end

			local needed = weapon.magazine - ammo.magazine
			local taken = math.min(needed, ammo.reserve)
			ammo.magazine += taken
			ammo.reserve -= taken
			ammo.reloading = false
			Controller.stopAction()
			if reloadFinishSound.SoundId ~= "" then
				reloadFinishSound:Play()
			end
			renderAmmo()
		end)
	end

	renderAmmo()

	local camoLabel = Instance.new("TextLabel")
	camoLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	camoLabel.Position = UDim2.new(0.5, 0, 1, -150)
	camoLabel.Size = UDim2.fromOffset(260, 28)
	camoLabel.BackgroundColor3 = Color3.fromRGB(12, 13, 17)
	camoLabel.BackgroundTransparency = 0.35
	camoLabel.BorderSizePixel = 0
	camoLabel.Font = Enum.Font.GothamBold
	camoLabel.TextSize = 12
	camoLabel.TextColor3 = Color3.fromRGB(240, 220, 160)
	camoLabel.Visible = false
	camoLabel.Parent = gui

	local camoToken = 0
	local function showCamoLabel(text: string)
		camoToken += 1
		local token = camoToken
		camoLabel.Text = text
		camoLabel.Visible = true
		task.delay(1.2, function()
			if token == camoToken then
				camoLabel.Visible = false
			end
		end)
	end

	local hitToken = 0
	local shotSound = Instance.new("Sound")
	shotSound.SoundId = feel.shotSoundId
	shotSound.Volume = 0.35
	shotSound.Parent = SoundService

	local hitSound = Instance.new("Sound")
	hitSound.SoundId = feel.hitSoundId
	hitSound.Volume = 0.25
	hitSound.Parent = SoundService

	local function showMuzzleFlash()
		local muzzle = Controller.getMuzzle()
		if not muzzle or not muzzle.Parent then
			return
		end

		local flash = Instance.new("Part")
		flash.Name = "MuzzleFlash"
		flash.Anchored = true
		flash.CanCollide = false
		flash.CanQuery = false
		flash.CanTouch = false
		flash.CastShadow = false
		flash.Material = Enum.Material.Neon
		flash.Color = Color3.fromRGB(255, 190, 90)
		flash.Transparency = 0
		flash.Shape = Enum.PartType.Ball
		flash.Size = Vector3.new(0.35, 0.35, 0.35)
		flash.CFrame = CFrame.new(muzzle.Position)
		flash.Parent = Workspace

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 180, 80)
		light.Brightness = 8
		light.Range = 14
		light.Parent = flash

		-- Плоская вспышка поверх геометрии: 3D-шарик у самого дула
		-- легко теряется за оружием.
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "MuzzleFlashGui"
		billboard.Size = UDim2.fromOffset(64, 64)
		billboard.AlwaysOnTop = false
		billboard.LightInfluence = 0
		billboard.Adornee = muzzle
		billboard.Parent = muzzle

		local glow = Instance.new("Frame")
		glow.Size = UDim2.fromScale(1, 1)
		glow.BackgroundColor3 = Color3.fromRGB(255, 205, 120)
		glow.BackgroundTransparency = 0.05
		glow.BorderSizePixel = 0
		glow.Parent = billboard

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = glow

		Debris:AddItem(billboard, 0.07)
		Debris:AddItem(flash, 0.07)
	end

	local function showTracer(origin: Vector3, point: Vector3)
		local delta = point - origin
		local distance = delta.Magnitude
		if distance < 0.1 then
			return
		end

		local tracer = Instance.new("Part")
		tracer.Name = "Tracer"
		tracer.Anchored = true
		tracer.CanCollide = false
		tracer.CanQuery = false
		tracer.CanTouch = false
		tracer.CastShadow = false
		tracer.Material = Enum.Material.Neon
		tracer.Color = Color3.fromRGB(255, 215, 140)
		tracer.Transparency = 0.2
		tracer.Size = Vector3.new(0.035, 0.035, distance)
		tracer.CFrame = CFrame.lookAt(origin + delta * 0.5, point)
		tracer.Parent = Workspace
		Debris:AddItem(tracer, 0.055)
	end

	local function showImpact(point: Vector3, headshot: boolean)
		local impact = Instance.new("Part")
		impact.Name = "BulletImpact"
		impact.Anchored = true
		impact.CanCollide = false
		impact.CanQuery = false
		impact.CanTouch = false
		impact.CastShadow = false
		impact.Material = Enum.Material.Neon
		impact.Color = if headshot then Color3.fromRGB(255, 80, 60) else Color3.fromRGB(255, 170, 80)
		impact.Transparency = 0.1
		impact.Size = Vector3.new(0.2, 0.2, 0.2)
		impact.CFrame = CFrame.new(point)
		impact.Parent = Workspace

		local light = Instance.new("PointLight")
		light.Color = impact.Color
		light.Brightness = 3
		light.Range = 6
		light.Parent = impact

		Debris:AddItem(impact, 0.1)
	end

	local function showHitmarker(headshot: boolean)
		hitToken += 1
		local token = hitToken
		local color = if headshot then Color3.fromRGB(255, 92, 74) else Color3.fromRGB(245, 245, 245)

		hitScale.Scale = 1
		for _, line in hitLines do
			line.BackgroundColor3 = color
			line.BackgroundTransparency = 0
		end
		TweenService:Create(hitScale, TweenInfo.new(0.12), { Scale = 1.35 }):Play()

		task.delay(0.12, function()
			if token ~= hitToken then
				return
			end
			for _, line in hitLines do
				line.BackgroundTransparency = 1
			end
			hitScale.Scale = 1
		end)
	end

	resultRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or payload.hit ~= true then
			return
		end
		local damage = tonumber(payload.damage) or 0
		if damage > 0 then
			showHitmarker(payload.headshot == true)
			if hitSound.SoundId ~= "" then
				hitSound:Play()
			end
		end

		local point = payload.point
		if payload.hit == true and type(point) == "table" then
			local hitPoint = Vector3.new(point.x, point.y, point.z)
			local muzzle = Controller.getMuzzle()
			local camera = Workspace.CurrentCamera
			local origin = if muzzle and muzzle.Parent
				then muzzle.Position
				elseif camera then camera.CFrame.Position
				else Vector3.zero
			showTracer(origin, hitPoint)
			if payload.hitPart == "PatternWall" then
				addPatternMark(hitPoint)
			else
				showImpact(hitPoint, payload.headshot == true)
			end
		end
	end)

	local function fire()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		if ammo.reloading then
			return
		end
		if os.clock() < sprintBlockUntil then
			return
		end
		if ammo.magazine <= 0 then
			requestReload()
			return
		end

		if Controller.isSprinting() and not Controller.isSliding() and not Controller.isDiving() then
			Controller.suppressSprint()
			-- Спринт сбивается нажатием огня, но первый выстрел ждёт
			-- полный sprint-to-fire. Следующие уже идут по RPM.
			wasSprinting = false
			sprintBlockUntil = os.clock() + weapon.sprintToFireTime
			return
		end

		sequence += 1
		local origin = camera.CFrame.Position
		local direction = camera.CFrame.LookVector
		fireRemote:FireServer({
			version = Contracts.VERSION,
			sequence = sequence,
			clientTime = os.clock(),
			weaponId = WEAPON_ID,
			origin = { x = origin.X, y = origin.Y, z = origin.Z },
			direction = { x = direction.X, y = direction.Y, z = direction.Z },
			ads = aiming,
			adsBlend = CameraFx.getAimBlend(),
			landingPenalty = Controller.getLandingPenalty(),
			crouching = Controller.isCrouching(),
			prone = Controller.isProne(),
		})

		ammo.magazine = math.max(0, ammo.magazine - 1)
		renderAmmo()
		if ammo.magazine <= 0 then
			requestReload()
		end

		-- Отдача и визуальный фидбек сразу, не ждём сервер.
		-- В ADS — читаемый паттерн, от бедра — только тряска без подрыва.
		local now = os.clock()
		local stanceRecoilScale = if Controller.isProne()
			then feel.proneRecoilMultiplier
			elseif Controller.isCrouching() then feel.crouchRecoilMultiplier
			else 1
		if aiming then
			if now - lastShotAt > feel.recoilReset then
				shotIndex = 0
			end
			shotIndex += 1
			lastShotAt = now
			local pattern = feel.recoilPattern
			local step = pattern[((shotIndex - 1) % #pattern) + 1]
			CameraFx.addRecoil(
				math.rad(step.pitchDeg) * feel.adsRecoilMultiplier * stanceRecoilScale,
				math.rad(step.yawDeg) * feel.adsRecoilMultiplier * stanceRecoilScale,
				feel.recoilRecovery
			)
			CameraFx.addScreenShake(
				(math.random() * 2 - 1) * feel.adsScreenShake * stanceRecoilScale,
				(math.random() * 2 - 1) * feel.adsScreenShake * stanceRecoilScale,
				math.rad((math.random() * 2 - 1) * feel.adsScreenShakeRoll * stanceRecoilScale),
				feel.shakeRecovery
			)
			Controller.shakeViewmodel(
				math.rad((math.random() * 2 - 1) * feel.adsShakePitchDeg * stanceRecoilScale),
				math.rad((math.random() * 2 - 1) * feel.adsShakeYawDeg * stanceRecoilScale),
				feel.shakeBack * stanceRecoilScale
			)
			Controller.kickViewmodel(feel.viewmodelKick * 0.4 * stanceRecoilScale)
		else
			shotIndex = 0
			lastShotAt = now
			CameraFx.addScreenShake(
				(math.random() * 2 - 1) * feel.hipScreenShake,
				(math.random() * 2 - 1) * feel.hipScreenShake,
				math.rad((math.random() * 2 - 1) * feel.hipScreenShakeRoll),
				feel.shakeRecovery
			)
			Controller.shakeViewmodel(
				math.rad((math.random() * 2 - 1) * feel.hipShakePitchDeg),
				math.rad((math.random() * 2 - 1) * feel.hipShakeYawDeg),
				feel.shakeBack
			)
		end
		showMuzzleFlash()
		crosshair.kick(4)
		if shotSound.SoundId ~= "" then
			shotSound:Play()
		end
	end

	player.CharacterAdded:Connect(function()
		aiming = false
		adsFromSlide = false
		firing = false
		shotIndex = 0
		lastShotAt = 0
		reloadToken += 1
		ammo.magazine = weapon.magazine
		ammo.reserve = weapon.reserve
		ammo.reloading = false
		Controller.stopAction()
		renderAmmo()
		Controller.setAiming(false)
		crosshair.setVisible(true)
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if UserInputService:GetFocusedTextBox() then
			return
		end
		-- RMB обрабатываем до gameProcessed: прицеливание не должно
		-- зависеть от того, что Roblox посчитал клик обработанным.
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			aiming = true
			adsFromSlide = Controller.isSliding() or Controller.isDiving()
			-- Если зум начат в слайде/дайве, после выхода из него
			-- спринт возвращаем сразу, даже если действие уже кончилось.
			sprintRestoreOnUnzoom = adsFromSlide
			Controller.setAiming(true)
			crosshair.setVisible(false)
			return
		end
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			firing = true
			accumulator = 60 / weapon.rpm
		elseif input.KeyCode == Enum.KeyCode.F7 then
			clearPatternMarks()
		elseif input.KeyCode == Enum.KeyCode.B then
			local label = Controller.cycleCamo()
			if label then
				showCamoLabel(label)
			end
		elseif input.KeyCode == Enum.KeyCode.R then
			requestReload()
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			firing = false
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			local wasAiming = aiming
			aiming = false
			if wasAiming and sprintRestoreOnUnzoom then
				Controller.restoreSprint()
			end
			adsFromSlide = false
			sprintRestoreOnUnzoom = false
			Controller.setAiming(false)
			crosshair.setVisible(true)
		end
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		crosshair.update(dt)

		local slidingOrDiving = Controller.isSliding() or Controller.isDiving()
		-- Если зум начался в слайде/дайве, на выходе из действия Shift
		-- сбрасывается в ран, а ADS остаётся. Новое нажатие Shift уже
		-- снимает ADS обычным правилом.
		if aiming and adsFromSlide and not slidingOrDiving then
			Controller.suppressSprint()
			wasSprinting = false
			adsFromSlide = false
			-- sprintRestoreOnUnzoom остаётся: при отпускании RMB вернём спринт.
		end
		local sprinting = Controller.isSprinting()
		if aiming and sprinting and not slidingOrDiving then
			-- Спринт сбивает прицел, но не во время уже начатого слайда/дайва:
			-- там Shift ещё зажат, хотя действие уже не спринт.
			aiming = false
			adsFromSlide = false
			sprintRestoreOnUnzoom = false
			Controller.setAiming(false)
			crosshair.setVisible(true)
		end
		if wasSprinting and not sprinting then
			sprintBlockUntil = os.clock() + weapon.sprintToFireTime
		end
		wasSprinting = sprinting
		if ammo.reloading and (Controller.isSprinting() or Controller.isSliding()) then
			cancelReload()
		end
		if
			ammo.magazine <= 0
			and not ammo.reloading
			and not Controller.isSprinting()
			and not Controller.isSliding()
		then
			requestReload()
		end
		if not firing then
			return
		end

		local interval = 60 / weapon.rpm
		accumulator += dt
		if accumulator < interval then
			return
		end

		accumulator = math.min(accumulator - interval, interval)
		fire()
	end)
end

return WeaponController
