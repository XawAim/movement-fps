--!strict
-- Метательный нож: зажми G (или кнопку HUD) — нож в правой руке, оружие убрано;
-- отпусти — бросок. Сервер считает полёт, попадание и заряд.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ThrowingKnifeConfig = require(Shared:WaitForChild("Weapons"):WaitForChild("ThrowingKnifeConfig"))

local Controller = require(script.Parent.Parent:WaitForChild("Movement"):WaitForChild("Controller"))
local KnifeViewModel = require(script.Parent.Parent:WaitForChild("View"):WaitForChild("KnifeViewModel"))

local ThrowingKnifeController = {}
local started = false

function ThrowingKnifeController.start()
	if started then
		return
	end
	started = true

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "KnifeHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	local button = Instance.new("TextButton")
	button.Name = "Knife"
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new(0, 20, 1, -154)
	button.Size = UDim2.fromOffset(250, 30)
	button.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
	button.BackgroundTransparency = 0.25
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = Color3.fromRGB(220, 225, 235)
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.AutoButtonColor = true
	button.Text = "KNIFE [G]  HOLD / RELEASE  ×1"
	button.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = button

	local knifeView = KnifeViewModel.start()

	local charge = ThrowingKnifeConfig.Charges
	local cooldownUntil = 0
	local sequence = 0
	local holding = false
	local flashText: string? = nil
	local flashColor = Color3.fromRGB(220, 225, 235)
	local flashUntil = 0

	local function render()
		if os.clock() < flashUntil and flashText then
			button.Text = flashText
			button.TextColor3 = flashColor
		elseif holding then
			button.Text = "KNIFE  READY — RELEASE TO THROW"
			button.TextColor3 = Color3.fromRGB(255, 220, 140)
		elseif charge <= 0 then
			button.Text = "KNIFE [G]  EMPTY"
			button.TextColor3 = Color3.fromRGB(130, 136, 148)
		else
			button.Text = string.format("KNIFE [G]  HOLD / RELEASE  ×%d", charge)
			button.TextColor3 = Color3.fromRGB(220, 225, 235)
		end
	end

	local function flash(text: string, color: Color3, seconds: number)
		flashText = text
		flashColor = color
		flashUntil = os.clock() + seconds
		render()
		task.delay(seconds + 0.01, render)
	end

	local throwRemote = Remotes.get("ThrowKnife") :: any
	local eventRemote = Remotes.get("KnifeEvent") :: any

	eventRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or payload.version ~= Contracts.VERSION then
			return
		end
		charge = tonumber(payload.charge) or charge
		if payload.phase == "hit" then
			if payload.hit == true then
				flash(
					if payload.headshot == true then "KNIFE  HEADSHOT!" else "KNIFE  HIT!",
					Color3.fromRGB(120, 220, 150),
					0.6
				)
			end
		elseif payload.phase == "pickup" then
			flash("KNIFE  PICKED UP", Color3.fromRGB(120, 220, 150), 0.8)
			render()
		elseif payload.phase == "denied" then
			flash("KNIFE  EMPTY", Color3.fromRGB(130, 136, 148), 0.6)
		else
			render()
		end
	end)

	local function startHold()
		if holding then
			return
		end
		local now = os.clock()
		if now < cooldownUntil then
			return
		end
		if charge <= 0 then
			flash("KNIFE  EMPTY", Color3.fromRGB(130, 136, 148), 0.6)
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end

		holding = true
		if knifeView then
			knifeView.hold()
		end
		Controller.setWeaponHidden(true)
		render()
	end

	local function releaseThrow()
		if not holding then
			return
		end
		holding = false

		local now = os.clock()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local camera = Workspace.CurrentCamera

		local direction: Vector3? = nil
		if camera then
			local look = camera.CFrame.LookVector
			if look.Magnitude >= 1e-3 then
				direction = look.Unit
			end
		end
		local canThrow = humanoid
			and humanoid.Health > 0
			and root
			and root:IsA("BasePart")
			and camera
			and direction ~= nil

		local function restoreWeapon()
			Controller.setWeaponHidden(false)
		end

		if not canThrow or not direction then
			if knifeView then
				knifeView.stop()
			end
			restoreWeapon()
			render()
			return
		end

		local origin = root.Position + Vector3.new(0, 1.5, 0)
		cooldownUntil = now + ThrowingKnifeConfig.Cooldown
		sequence += 1
		charge = math.max(0, charge - 1)
		render()

		if knifeView then
			knifeView.release(function()
				task.delay(ThrowingKnifeConfig.RecoverSeconds, restoreWeapon)
			end)
		else
			task.delay(ThrowingKnifeConfig.RecoverSeconds, restoreWeapon)
		end

		Controller.shakeViewmodel(math.rad(-9), math.rad(5), 0.035)
		Controller.kickViewmodel(0.06)
		throwRemote:FireServer({
			version = Contracts.VERSION,
			sequence = sequence,
			clientTime = now,
			origin = { x = origin.X, y = origin.Y, z = origin.Z },
			direction = { x = direction.X, y = direction.Y, z = direction.Z },
		})
	end

	button.MouseButton1Down:Connect(function()
		if UserInputService:GetFocusedTextBox() then
			return
		end
		startHold()
	end)

	button.MouseButton1Up:Connect(function()
		releaseThrow()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode ~= Enum.KeyCode.G then
			return
		end
		startHold()
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode ~= Enum.KeyCode.G then
			return
		end
		releaseThrow()
	end)

	player.CharacterAdded:Connect(function()
		holding = false
		if knifeView then
			knifeView.stop()
		end
		Controller.setWeaponHidden(false)
		charge = ThrowingKnifeConfig.Charges
		cooldownUntil = 0
		flashUntil = 0
		render()
	end)

	render()
end

return ThrowingKnifeController
