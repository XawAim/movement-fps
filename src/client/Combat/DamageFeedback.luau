--!strict
-- Фидбек получения урона: флинч, индикатор направления, HP и низкое здоровье.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Feel = require(Shared:WaitForChild("Weapons"):WaitForChild("Feel"))

local CameraFx = require(script.Parent.Parent:WaitForChild("Camera"):WaitForChild("CameraFx"))
local Controller = require(script.Parent.Parent:WaitForChild("Movement"):WaitForChild("Controller"))

local DamageFeedback = {}
local started = false
local player = Players.LocalPlayer

local function healthGui(): (Frame, Frame, TextLabel, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "DamageFeedback"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local bar = Instance.new("Frame")
	bar.Name = "HealthBar"
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.new(0, 24, 1, -28)
	bar.Size = UDim2.fromOffset(260, 12)
	bar.BackgroundColor3 = Color3.fromRGB(18, 20, 24)
	bar.BackgroundTransparency = 0.2
	bar.BorderSizePixel = 0
	bar.Parent = gui

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(220, 65, 55)
	fill.BorderSizePixel = 0
	fill.Parent = bar

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 24, 1, -44)
	label.Size = UDim2.fromOffset(260, 18)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.TextColor3 = Color3.fromRGB(235, 235, 240)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = string.format("HP %d / %d", Config.Match.PlayerHealth, Config.Match.PlayerHealth)
	label.Parent = gui

	local low = Instance.new("Frame")
	low.Name = "LowHealth"
	low.Size = UDim2.fromScale(1, 1)
	low.BackgroundColor3 = Color3.fromRGB(150, 20, 15)
	low.BackgroundTransparency = 1
	low.BorderSizePixel = 0
	low.Parent = gui

	return gui, fill, label, low
end

function DamageFeedback.start()
	if started then
		return
	end
	started = true

	local _, fill, label, low = healthGui()
	local maxHealth = Config.Match.PlayerHealth
	local currentHealth = maxHealth

	local function renderHealth(value: number)
		currentHealth = math.clamp(value, 0, maxHealth)
		fill.Size = UDim2.fromScale(currentHealth / maxHealth, 1)
		label.Text = string.format("HP %d / %d", math.floor(currentHealth + 0.5), maxHealth)
		local ratio = currentHealth / maxHealth
		low.BackgroundTransparency = if ratio < 0.35 then math.clamp(0.72 + ratio * 0.5, 0.8, 0.95) else 1
	end

	local function resetHealth()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			maxHealth = humanoid.MaxHealth
			renderHealth(humanoid.Health)
		else
			renderHealth(maxHealth)
		end
	end

	local function showIndicator(sourcePosition: Vector3)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local localSource = camera.CFrame:PointToObjectSpace(sourcePosition)
		local angle = math.atan2(localSource.X, -localSource.Z)
		local direction = Vector2.new(math.sin(angle), -math.cos(angle))

		local marker = Instance.new("Frame")
		marker.Name = "DamageDirection"
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Position = UDim2.new(0.5, direction.X * 150, 0.5, direction.Y * 150)
		marker.Size = UDim2.fromOffset(110, 5)
		marker.BackgroundColor3 = Color3.fromRGB(245, 55, 45)
		marker.BorderSizePixel = 0
		marker.Rotation = math.deg(angle)
		marker.Parent = low.Parent

		TweenService:Create(marker, TweenInfo.new(1.2), {
			BackgroundTransparency = 1,
		}):Play()
		task.delay(1.3, function()
			marker:Destroy()
		end)
	end

	local function onDamage(event: any)
		if type(event) ~= "table" or type(event.sourcePosition) ~= "table" then
			return
		end
		local source = Vector3.new(event.sourcePosition.x, event.sourcePosition.y, event.sourcePosition.z)
		local camera = Workspace.CurrentCamera
		local horizontal = 0
		if camera then
			local localSource = camera.CFrame:PointToObjectSpace(source)
			horizontal = math.sin(math.atan2(localSource.X, -localSource.Z))
		end

		local amount = tonumber(event.amount) or 0
		local strength = math.clamp(0.35 + amount / math.max(maxHealth, 1) * 1.4, 0.35, 1.6)
		if event.headshot == true then
			strength *= 1.3
		end
		-- Hit Flinch — индивидуальный параметр оружия (100% = ×1.0).
		local weaponFeel = if type(event.weaponId) == "string" then Feel[event.weaponId] else nil
		if weaponFeel then
			strength *= (tonumber(weaponFeel.hitFlinchPercent) or 100) / 100
		end
		local adsScale = if Controller.isAiming() then 0.7 else 1
		CameraFx.flinch(strength, horizontal, adsScale)
		Controller.shakeViewmodel(math.rad(0.8 * strength), math.rad(0.5 * strength * horizontal), 0.02 * strength)
		showIndicator(source)
		renderHealth(tonumber(event.remainingHealth) or currentHealth)
	end

	Remotes.get("DamageEvent").OnClientEvent:Connect(onDamage)
	player.CharacterAdded:Connect(resetHealth)
	resetHealth()
end

return DamageFeedback
