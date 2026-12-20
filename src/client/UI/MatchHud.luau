--!strict
-- TDM HUD: счёт, таймер, фаза матча, респавн и экран победы.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local MatchHud = {}

local ALPHA_COLOR = "#ff5a5a"
local BRAVO_COLOR = "#5aa8ff"
local TEXT_COLOR = Color3.fromRGB(238, 241, 247)
local MUTED_COLOR = Color3.fromRGB(158, 164, 176)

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

function MatchHud.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "MatchHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	local top = Instance.new("Frame")
	top.Name = "TopBar"
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 14)
	top.Size = UDim2.fromOffset(460, 62)
	top.BackgroundTransparency = 1
	top.Parent = gui

	local score = Instance.new("TextLabel")
	score.Name = "Score"
	score.AnchorPoint = Vector2.new(0.5, 0)
	score.Position = UDim2.fromScale(0.5, 0)
	score.Size = UDim2.fromOffset(460, 34)
	score.BackgroundTransparency = 1
	score.RichText = true
	score.Font = Enum.Font.GothamBold
	score.TextSize = 26
	score.TextColor3 = TEXT_COLOR
	score.Text = ""
	score.Parent = top

	local timer = Instance.new("TextLabel")
	timer.Name = "Timer"
	timer.AnchorPoint = Vector2.new(0.5, 0)
	timer.Position = UDim2.new(0.5, 0, 0, 34)
	timer.Size = UDim2.fromOffset(460, 24)
	timer.BackgroundTransparency = 1
	timer.Font = Enum.Font.GothamMedium
	timer.TextSize = 17
	timer.TextColor3 = MUTED_COLOR
	timer.Text = ""
	timer.Parent = top

	local respawn = Instance.new("TextLabel")
	respawn.Name = "Respawn"
	respawn.AnchorPoint = Vector2.new(0.5, 0.5)
	respawn.Position = UDim2.fromScale(0.5, 0.62)
	respawn.Size = UDim2.fromOffset(320, 34)
	respawn.BackgroundTransparency = 1
	respawn.Font = Enum.Font.GothamBold
	respawn.TextSize = 22
	respawn.TextColor3 = Color3.fromRGB(255, 215, 120)
	respawn.Text = ""
	respawn.Visible = false
	respawn.Parent = gui

	local function render(payload: any)
		local phase = payload.phase :: string
		score.Text = string.format(
			'<font color="%s">ALPHA</font>   %d  :  %d   <font color="%s">BRAVO</font>',
			ALPHA_COLOR,
			payload.scoreA,
			payload.scoreB,
			BRAVO_COLOR
		)

		if phase == "active" then
			timer.Text = formatTime(payload.timeRemaining)
		elseif phase == "ended" then
			timer.Text = ""
		else
			timer.Text = "WAITING FOR PLAYERS"
		end
	end

	local remote = Remotes.get("MatchState") :: any
	remote.OnClientEvent:Connect(function(payload: any)
		local valid = Contracts.MatchState.validate(payload)
		if not valid then
			return
		end
		render(payload)
	end)

	render({
		version = Contracts.VERSION,
		matchId = "local",
		phase = "waiting",
		timeRemaining = Config.Match.DurationSeconds,
		scoreA = 0,
		scoreB = 0,
		scoreLimit = Config.Match.ScoreLimit,
	})

	local respawnToken = 0
	local function watchCharacter(character: Model)
		respawnToken += 1
		respawn.Visible = false

		local humanoid = character:WaitForChild("Humanoid", 5)
		if not humanoid or not humanoid:IsA("Humanoid") then
			return
		end

		humanoid.Died:Connect(function()
			respawnToken += 1
			local token = respawnToken
			local remaining = Config.Match.RespawnSeconds
			respawn.Text = string.format("RESPAWN IN %d", remaining)
			respawn.Visible = true

			task.spawn(function()
				while token == respawnToken and remaining > 0 do
					task.wait(1)
					if token ~= respawnToken then
						return
					end
					remaining -= 1
					if remaining > 0 then
						respawn.Text = string.format("RESPAWN IN %d", remaining)
					else
						respawn.Text = "RESPAWNING..."
					end
				end
			end)
		end)
	end

	if player.Character then
		watchCharacter(player.Character)
	end
	player.CharacterAdded:Connect(watchCharacter)
end

return MatchHud
