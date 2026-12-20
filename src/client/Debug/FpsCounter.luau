--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local FpsCounter = {}

function FpsCounter.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "FpsCounter"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local label = Instance.new("TextLabel")
	label.Name = "FPS"
	label.AnchorPoint = Vector2.new(1, 0)
	label.Position = UDim2.new(1, -12, 0, 12)
	label.Size = UDim2.fromOffset(90, 22)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextSize = 14
	label.TextColor3 = Color3.fromRGB(180, 255, 180)
	label.TextXAlignment = Enum.TextXAlignment.Right
	label.Text = "FPS --"
	label.Parent = gui

	local frames = 0
	local elapsed = 0

	RunService.RenderStepped:Connect(function(dt: number)
		frames += 1
		elapsed += dt
		if elapsed >= 0.25 then
			local fps = math.round(frames / elapsed)
			label.Text = string.format("FPS %d", fps)
			label.TextColor3 = if fps >= 55
				then Color3.fromRGB(180, 255, 180)
				elseif fps >= 35 then Color3.fromRGB(255, 220, 120)
				else Color3.fromRGB(255, 120, 120)
			frames = 0
			elapsed = 0
		end
	end)
end

return FpsCounter
