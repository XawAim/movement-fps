--!strict
-- Экран конца матча: победитель, финальный счёт и отсчёт до следующего матча.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local MatchEndScreen = {}

local function winnerText(scoreA: number, scoreB: number): string
	if scoreA > scoreB then
		return "ALPHA WINS"
	end
	if scoreB > scoreA then
		return "BRAVO WINS"
	end
	return "DRAW"
end

function MatchEndScreen.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "TdmMatchEnd"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Enabled = false
	gui.Parent = playerGui

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.Parent = gui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(540, 300)
	panel.BackgroundColor3 = Color3.fromRGB(14, 16, 21)
	panel.BackgroundTransparency = 0.06
	panel.BorderSizePixel = 0
	panel.Parent = shade

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(72, 78, 92)
	stroke.Thickness = 1
	stroke.Transparency = 0.2
	stroke.Parent = panel

	local over = Instance.new("TextLabel")
	over.AnchorPoint = Vector2.new(0.5, 0)
	over.Position = UDim2.new(0.5, 0, 0, 28)
	over.Size = UDim2.new(1, -32, 0, 24)
	over.BackgroundTransparency = 1
	over.Font = Enum.Font.GothamMedium
	over.TextSize = 14
	over.TextColor3 = Color3.fromRGB(150, 157, 170)
	over.Text = "MATCH OVER"
	over.Parent = panel

	local result = Instance.new("TextLabel")
	result.AnchorPoint = Vector2.new(0.5, 0)
	result.Position = UDim2.new(0.5, 0, 0, 68)
	result.Size = UDim2.new(1, -32, 0, 58)
	result.BackgroundTransparency = 1
	result.Font = Enum.Font.GothamBold
	result.TextSize = 40
	result.TextColor3 = Color3.fromRGB(240, 243, 248)
	result.Text = ""
	result.Parent = panel

	local score = Instance.new("TextLabel")
	score.AnchorPoint = Vector2.new(0.5, 0)
	score.Position = UDim2.new(0.5, 0, 0, 140)
	score.Size = UDim2.new(1, -32, 0, 44)
	score.BackgroundTransparency = 1
	score.RichText = true
	score.Font = Enum.Font.GothamBold
	score.TextSize = 30
	score.TextColor3 = Color3.fromRGB(240, 243, 248)
	score.Text = ""
	score.Parent = panel

	local countdown = Instance.new("TextLabel")
	countdown.AnchorPoint = Vector2.new(0.5, 0)
	countdown.Position = UDim2.new(0.5, 0, 0, 210)
	countdown.Size = UDim2.new(1, -32, 0, 24)
	countdown.BackgroundTransparency = 1
	countdown.Font = Enum.Font.GothamMedium
	countdown.TextSize = 16
	countdown.TextColor3 = Color3.fromRGB(235, 220, 160)
	countdown.Text = ""
	countdown.Parent = panel

	local latestMatch: any = nil
	local latestRoster: any = nil

	local function render()
		if not latestMatch or latestMatch.phase ~= "ended" then
			gui.Enabled = false
			return
		end

		local scoreA = latestMatch.scoreA
		local scoreB = latestMatch.scoreB
		gui.Enabled = true
		result.Text = winnerText(scoreA, scoreB)
		result.TextColor3 = if scoreA > scoreB
			then Color3.fromRGB(255, 110, 110)
			elseif scoreB > scoreA then Color3.fromRGB(110, 180, 255)
			else Color3.fromRGB(230, 234, 241)
		score.Text = string.format(
			'<font color="#ff6868">ALPHA</font>   %d  :  %d   <font color="#64aeff">BRAVO</font>',
			scoreA,
			scoreB
		)

		local remaining = if latestRoster then tonumber(latestRoster.endTimeRemaining) else nil
		local seconds = remaining or Config.Match.EndDelaySeconds
		countdown.Text = if seconds > 0
			then string.format("NEXT MATCH IN %d", math.max(1, math.ceil(seconds)))
			else "NEXT MATCH..."
	end

	local matchRemote = Remotes.get("MatchState") :: any
	matchRemote.OnClientEvent:Connect(function(payload: any)
		local valid = Contracts.MatchState.validate(payload)
		if not valid then
			return
		end
		latestMatch = payload
		render()
	end)

	local rosterRemote = Remotes.get("Roster") :: any
	rosterRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or payload.version ~= Contracts.VERSION then
			return
		end
		latestRoster = payload
		render()
	end)
end

return MatchEndScreen
