--!strict
-- Стимулятор: Q, применение 0.9 с, затем разово +60% HP, обновление такспринта
-- и +15% скорости на 4 секунды. Заряд один и возвращается на респавне.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Controller = require(script.Parent.Parent:WaitForChild("Movement"):WaitForChild("Controller"))
local StimViewModel = require(script.Parent.Parent:WaitForChild("View"):WaitForChild("StimViewModel"))
local WeaponController = require(script.Parent:WaitForChild("WeaponController"))

local StimController = {}
local started = false

function StimController.start()
	if started then
		return
	end
	started = true

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "StimHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	local label = Instance.new("TextButton")
	label.Name = "Stim"
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 20, 1, -116)
	label.Size = UDim2.fromOffset(220, 30)
	label.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
	label.BackgroundTransparency = 0.25
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextColor3 = Color3.fromRGB(235, 220, 160)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutoButtonColor = true
	label.Text = "STIM [Q]  ×1"
	label.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label

	local stimView = StimViewModel.start(Config.Match.StimUseSeconds)

	local charge = 1
	local using = false
	local doneFlashUntil = 0

	local function render()
		if os.clock() < doneFlashUntil then
			label.Text = "STIM  +60 HP  ·  TAC  ·  +15% SPEED"
			label.TextColor3 = Color3.fromRGB(120, 220, 150)
		elseif using then
			label.Text = "STIM  USING..."
			label.TextColor3 = Color3.fromRGB(140, 235, 170)
		elseif charge <= 0 then
			label.Text = "STIM [Q]  EMPTY"
			label.TextColor3 = Color3.fromRGB(130, 136, 148)
		else
			label.Text = string.format("STIM [Q]  ×%d", charge)
			label.TextColor3 = Color3.fromRGB(235, 220, 160)
		end
	end

	local useRemote = Remotes.get("UseStim") :: any
	local eventRemote = Remotes.get("StimEvent") :: any

	eventRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or payload.version ~= Contracts.VERSION then
			return
		end

		charge = tonumber(payload.charge) or charge
		if payload.phase == "reset" or payload.phase == "denied" then
			using = false
			if stimView then
				stimView.stop()
			end
			WeaponController.setAdsBlocked(false)
		elseif payload.phase == "start" then
			using = true
			if stimView then
				stimView.play()
			end
			WeaponController.setAdsBlocked(true)
		elseif payload.phase == "done" then
			using = false
			WeaponController.setAdsBlocked(false)
			Controller.refreshTacSprint()
			Controller.applySpeedBoost(
				tonumber(payload.multiplier) or Config.Match.StimSpeedMultiplier,
				tonumber(payload.duration) or Config.Match.StimSpeedSeconds
			)
			doneFlashUntil = os.clock() + 1.2
			task.delay(1.21, render)
		end
		render()
	end)

	local function useStim()
		if using or charge <= 0 then
			return
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end

		using = true
		charge -= 1
		render()
		if stimView then
			stimView.play()
		end
		WeaponController.setAdsBlocked(true)
		useRemote:FireServer({ version = Contracts.VERSION })
	end

	label.Activated:Connect(useStim)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode ~= Enum.KeyCode.Q then
			return
		end
		useStim()
	end)

	player.CharacterAdded:Connect(function()
		using = false
		charge = 1
		doneFlashUntil = 0
		if stimView then
			stimView.stop()
		end
		WeaponController.setAdsBlocked(false)
		render()
	end)

	render()
end

return StimController
