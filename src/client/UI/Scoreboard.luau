--!strict
-- Базовый scoreboard TDM: счёт, таймер, состав команд и K/D.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiMouse = require(script.Parent:WaitForChild("UiMouse"))

local Scoreboard = {}

local function formatTime(seconds: number): string
	local safe = math.max(seconds, 0)
	local minutes = math.floor(safe / 60)
	local rest = math.ceil(safe - minutes * 60)
	if rest >= 60 then
		minutes += 1
		rest = 0
	end
	return string.format("%02d:%02d", minutes, rest)
end

function Scoreboard.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	-- Свой scoreboard на Tab вместо стандартного списка игроков.
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "TdmScoreboard"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Enabled = false
	gui.Parent = playerGui

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.Active = true
	shade.Parent = gui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(760, 470)
	panel.BackgroundColor3 = Color3.fromRGB(14, 16, 21)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Parent = shade

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(70, 76, 90)
	stroke.Thickness = 1
	stroke.Transparency = 0.25
	stroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 16)
	title.Size = UDim2.new(1, -32, 0, 30)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 22
	title.TextColor3 = Color3.fromRGB(240, 243, 248)
	title.Text = "TDM"
	title.Parent = panel

	local score = Instance.new("TextLabel")
	score.AnchorPoint = Vector2.new(0.5, 0)
	score.Position = UDim2.new(0.5, 0, 0, 52)
	score.Size = UDim2.new(1, -32, 0, 34)
	score.BackgroundTransparency = 1
	score.RichText = true
	score.Font = Enum.Font.GothamBold
	score.TextSize = 25
	score.TextColor3 = Color3.fromRGB(240, 243, 248)
	score.Text = ""
	score.Parent = panel

	local timer = Instance.new("TextLabel")
	timer.AnchorPoint = Vector2.new(0.5, 0)
	timer.Position = UDim2.new(0.5, 0, 0, 88)
	timer.Size = UDim2.new(1, -32, 0, 22)
	timer.BackgroundTransparency = 1
	timer.Font = Enum.Font.GothamMedium
	timer.TextSize = 16
	timer.TextColor3 = Color3.fromRGB(155, 162, 176)
	timer.Text = ""
	timer.Parent = panel

	local function makeColumn(titleText: string, x: number, color: Color3): (TextLabel, Frame)
		local header = Instance.new("TextLabel")
		header.Position = UDim2.fromOffset(x, 124)
		header.Size = UDim2.fromOffset(348, 26)
		header.BackgroundTransparency = 1
		header.Font = Enum.Font.GothamBold
		header.TextSize = 17
		header.TextColor3 = color
		header.TextXAlignment = Enum.TextXAlignment.Left
		header.Text = titleText
		header.Parent = panel

		local column = Instance.new("Frame")
		column.Position = UDim2.fromOffset(x, 154)
		column.Size = UDim2.fromOffset(348, 260)
		column.BackgroundTransparency = 1
		column.Parent = panel

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = column

		return header, column
	end

	local _, alphaColumn = makeColumn("ALPHA", 24, Color3.fromRGB(255, 104, 104))
	local _, bravoColumn = makeColumn("BRAVO", 388, Color3.fromRGB(100, 174, 255))

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -12)
	hint.Size = UDim2.new(1, -32, 0, 20)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.GothamMedium
	hint.TextSize = 12
	hint.TextColor3 = Color3.fromRGB(135, 142, 155)
	hint.Text = "TAB — CLOSE"
	hint.Parent = panel

	local latestMatch: any = nil
	local latestRoster: any = nil
	local visible = false

	local function clear(column: Frame)
		for _, child in column:GetChildren() do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end
	end

	local function fill(column: Frame, players: { any }, color: Color3)
		clear(column)
		if #players == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 22)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamMedium
			empty.TextSize = 14
			empty.TextColor3 = Color3.fromRGB(120, 126, 138)
			empty.TextXAlignment = Enum.TextXAlignment.Left
			empty.Text = "NO PLAYERS"
			empty.Parent = column
			return
		end

		for index, entry in players do
			local row = Instance.new("TextLabel")
			row.Size = UDim2.new(1, 0, 0, 22)
			row.BackgroundTransparency = 1
			row.Font = Enum.Font.GothamMedium
			row.TextSize = 14
			row.LayoutOrder = index
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.TextColor3 = if entry.userId == player.UserId then Color3.fromRGB(255, 224, 140) else color
			row.Text = string.format("%s   %d / %d", entry.name, entry.kills, entry.deaths)
			row.Parent = column
		end
	end

	local function render()
		if not visible then
			return
		end

		local scoreA = if latestMatch then latestMatch.scoreA else 0
		local scoreB = if latestMatch then latestMatch.scoreB else 0
		score.Text = string.format(
			'<font color="#ff6868">ALPHA</font>   %d  :  %d   <font color="#64aeff">BRAVO</font>',
			scoreA,
			scoreB
		)

		if latestMatch then
			if latestMatch.phase == "active" then
				timer.Text = formatTime(latestMatch.timeRemaining)
			elseif latestMatch.phase == "ended" then
				timer.Text = "MATCH OVER"
			else
				timer.Text = "LOBBY"
			end
		end

		if latestRoster then
			local teams = latestRoster.teams or {}
			fill(alphaColumn, teams.A and teams.A.players or {}, Color3.fromRGB(255, 160, 160))
			fill(bravoColumn, teams.B and teams.B.players or {}, Color3.fromRGB(150, 200, 255))
		end
	end

	local function setVisible(value: boolean)
		visible = value
		gui.Enabled = value
		if value then
			UiMouse.acquire("scoreboard")
			render()
		else
			UiMouse.release("scoreboard")
		end
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, _gameProcessed: boolean)
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Tab then
			setVisible(not visible)
		end
	end)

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

return Scoreboard
