--!strict
-- Клиентский сандбокс-бой: LMB -> FireRequest, ShotResult -> трассер и хитмаркер.
-- Патроны пока бесконечные; это первый боевой срез.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Weapons = require(Shared:WaitForChild("Weapons"):WaitForChild("Definitions"))

local WeaponController = {}
local started = false
local sequence = 0
local firing = false
local accumulator = 0

local WEAPON_ID = "honey_badger"

local function makeCrosshair(parent: Instance)
	local center = Instance.new("Frame")
	center.Name = "Crosshair"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromOffset(18, 18)
	center.BackgroundTransparency = 1
	center.Parent = parent

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(2, 2)
	dot.BackgroundColor3 = Color3.fromRGB(240, 244, 250)
	dot.BorderSizePixel = 0
	dot.Parent = center

	for _, offset in { Vector2.new(0, -7), Vector2.new(0, 7), Vector2.new(-7, 0), Vector2.new(7, 0) } do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)
		line.Size = if offset.X == 0 then UDim2.fromOffset(2, 5) else UDim2.fromOffset(5, 2)
		line.BackgroundColor3 = Color3.fromRGB(240, 244, 250)
		line.BackgroundTransparency = 0.2
		line.BorderSizePixel = 0
		line.Parent = center
	end
end

function WeaponController.start()
	if started then
		return
	end
	started = true

	local weapon = Weapons[WEAPON_ID]
	if not weapon then
		warn("[WeaponController] missing weapon definition " .. WEAPON_ID)
		return
	end

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	makeCrosshair(gui)

	local hitmarker = Instance.new("TextLabel")
	hitmarker.Name = "Hitmarker"
	hitmarker.AnchorPoint = Vector2.new(0.5, 0.5)
	hitmarker.Position = UDim2.fromScale(0.5, 0.5)
	hitmarker.Size = UDim2.fromOffset(40, 40)
	hitmarker.BackgroundTransparency = 1
	hitmarker.Font = Enum.Font.GothamBold
	hitmarker.TextSize = 28
	hitmarker.Text = "×"
	hitmarker.TextColor3 = Color3.fromRGB(245, 245, 245)
	hitmarker.TextTransparency = 1
	hitmarker.Parent = gui

	local fireRemote = Remotes.get("FireRequest") :: any
	local resultRemote = Remotes.get("ShotResult") :: any

	local function showHitmarker(headshot: boolean)
		hitmarker.TextColor3 = if headshot then Color3.fromRGB(255, 92, 74) else Color3.fromRGB(245, 245, 245)
		hitmarker.TextTransparency = 0
		task.delay(0.12, function()
			hitmarker.TextTransparency = 1
		end)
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
		tracer.Color = Color3.fromRGB(255, 210, 120)
		tracer.Transparency = 0.25
		tracer.Size = Vector3.new(0.05, 0.05, distance)
		tracer.CFrame = CFrame.lookAt(origin + delta * 0.5, point)
		tracer.Parent = Workspace
		Debris:AddItem(tracer, 0.06)
	end

	resultRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or payload.hit ~= true then
			return
		end
		if (tonumber(payload.damage) or 0) > 0 then
			showHitmarker(payload.headshot == true)
		end
		local point = payload.point
		if type(point) == "table" then
			local camera = Workspace.CurrentCamera
			if camera then
				showTracer(camera.CFrame.Position, Vector3.new(point.x, point.y, point.z))
			end
		end
	end)

	local function fire()
		local camera = Workspace.CurrentCamera
		if not camera then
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
		})
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			firing = true
			accumulator = 60 / weapon.rpm
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			firing = false
		end
	end)

	RunService.Heartbeat:Connect(function(dt: number)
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
