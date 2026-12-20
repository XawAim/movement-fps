--!strict
-- Лобби TDM: выбор команды и обратный отсчёт до старта.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiMouse = require(script.Parent:WaitForChild("UiMouse"))

local Lobby = {}

function Lobby.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "TdmLobby"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Enabled = false
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.58)
	panel.Size = UDim2.fromOffset(380, 210)
	panel.BackgroundColor3 = Color3.fromRGB(14, 16, 21)
	panel.BackgroundTransparency = 0.12
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(64, 70, 82)
	stroke.Thickness = 1
	stroke.Transparency = 0.35
	stroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 12)
	title.Size = UDim2.new(1, -24, 0, 26)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextColor3 = Color3.fromRGB(238, 241, 247)
	title.Text = "TDM LOBBY"
	title.Parent = panel

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 0, 36)
	hint.Size = UDim2.new(1, -24, 0, 18)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.GothamMedium
	hint.TextSize = 12
	hint.TextColor3 = Color3.fromRGB(150, 157, 170)
	hint.Text = "CLICK A TEAM  ·  M MENU  ·  H LOADOUTS  ·  R-SHIFT MAPS"
	hint.Parent = panel

	local function makeButton(side: "A" | "B", x: number, color: Color3): (TextButton, UIStroke)
		local button = Instance.new("TextButton")
		button.Name = if side == "A" then "Alpha" else "Bravo"
		button.Position = UDim2.fromOffset(x, 66)
		button.Size = UDim2.fromOffset(170, 78)
		button.BackgroundColor3 = color
		button.BackgroundTransparency = 0.35
		button.BorderSizePixel = 0
		button.AutoButtonColor = true
		button.Font = Enum.Font.GothamBold
		button.TextSize = 15
		button.TextColor3 = Color3.fromRGB(245, 247, 250)
		button.Text = ""
		button.Parent = panel

		local buttonCorner = Instance.new("UICorner")
		buttonCorner.CornerRadius = UDim.new(0, 8)
		buttonCorner.Parent = button

		local buttonStroke = Instance.new("UIStroke")
		buttonStroke.Color = Color3.fromRGB(255, 255, 255)
		buttonStroke.Thickness = 2
		buttonStroke.Transparency = 1
		buttonStroke.Parent = button

		return button, buttonStroke
	end

	local alpha, alphaStroke = makeButton("A", 16, Color3.fromRGB(122, 34, 40))
	local bravo, bravoStroke = makeButton("B", 194, Color3.fromRGB(32, 72, 128))

	local status = Instance.new("TextLabel")
	status.AnchorPoint = Vector2.new(0.5, 0)
	status.Position = UDim2.new(0.5, 0, 0, 158)
	status.Size = UDim2.new(1, -24, 0, 30)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.GothamMedium
	status.TextSize = 14
	status.TextColor3 = Color3.fromRGB(235, 220, 160)
	status.Text = "WAITING FOR PLAYERS"
	status.Parent = panel

	local hidden = false
	local currentPhase = "waiting"
	local lastTeamName: string? = if player.Team then player.Team.Name else nil
	local function hideMenu()
		hidden = true
		gui.Enabled = false
		UiMouse.release("lobby")
	end

	local teamRemote = Remotes.get("TeamChoice") :: any
	alpha.Activated:Connect(function()
		teamRemote:FireServer({ team = "A" })
	end)
	bravo.Activated:Connect(function()
		teamRemote:FireServer({ team = "B" })
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.M and currentPhase == "waiting" then
			hidden = not hidden
			gui.Enabled = not hidden
			if hidden then
				UiMouse.release("lobby")
			else
				UiMouse.acquire("lobby")
			end
		end
	end)

	local function teamNameOfLocal(): string?
		local team = player.Team
		return if team then team.Name else nil
	end

	local function setSelected(button: TextButton, buttonStroke: UIStroke, selected: boolean, base: Color3)
		button.BackgroundColor3 = if selected then base:Lerp(Color3.new(1, 1, 1), 0.18) else base
		buttonStroke.Transparency = if selected then 0 else 1
	end

	local function render(payload: any)
		if payload.version ~= Contracts.VERSION then
			return
		end
		local previousPhase = currentPhase
		currentPhase = payload.phase
		if payload.phase == "waiting" and previousPhase ~= "waiting" then
			hidden = false
		end

		-- После фактической смены команды меню закрывается само.
		local localTeamName = teamNameOfLocal()
		if localTeamName ~= lastTeamName then
			lastTeamName = localTeamName
			if localTeamName ~= nil then
				hideMenu()
				return
			end
		end
		if payload.phase ~= "waiting" then
			UiMouse.release("lobby")
			gui.Enabled = false
			return
		end

		if hidden then
			UiMouse.release("lobby")
			gui.Enabled = false
			return
		end

		UiMouse.acquire("lobby")
		gui.Enabled = true
		local teams = payload.teams or {}
		local alphaPlayers = teams.A and teams.A.players or {}
		local bravoPlayers = teams.B and teams.B.players or {}
		local countA = #alphaPlayers + (tonumber(teams.A and teams.A.botCount) or 0)
		local countB = #bravoPlayers + (tonumber(teams.B and teams.B.botCount) or 0)

		alpha.Text = string.format("ALPHA\n%d / %d", countA, Config.Match.TeamSize)
		bravo.Text = string.format("BRAVO\n%d / %d", countB, Config.Match.TeamSize)

		local localTeam = teamNameOfLocal()
		setSelected(alpha, alphaStroke, localTeam == "ALPHA", Color3.fromRGB(122, 34, 40))
		setSelected(bravo, bravoStroke, localTeam == "BRAVO", Color3.fromRGB(32, 72, 128))

		local lobbyTime = tonumber(payload.lobbyTimeRemaining) or 0
		if countA > 0 and countB > 0 then
			status.Text = string.format("STARTING IN %d", math.max(1, math.ceil(lobbyTime)))
			status.TextColor3 = Color3.fromRGB(140, 235, 170)
		else
			status.Text = "WAITING FOR PLAYERS"
			status.TextColor3 = Color3.fromRGB(235, 220, 160)
		end
	end

	local rosterRemote = Remotes.get("Roster") :: any
	rosterRemote.OnClientEvent:Connect(render)
end

return Lobby
