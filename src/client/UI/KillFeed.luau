--!strict
-- Kill feed: последние убийства, включая тестовые мишени.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local KillFeed = {}

local TEAM_COLORS: { [string]: string } = {
	A = "#ff6868",
	B = "#64aeff",
}

local function colorFor(team: string?): string
	if team and TEAM_COLORS[team] then
		return TEAM_COLORS[team]
	end
	return "#d8dce4"
end

local function weaponLabel(weaponId: string): string
	if weaponId == "" then
		return "WEAPON"
	end
	return string.upper(weaponId)
end

function KillFeed.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "TdmKillFeed"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	local feed = Instance.new("Frame")
	feed.Name = "Feed"
	feed.AnchorPoint = Vector2.new(1, 0)
	feed.Position = UDim2.new(1, -20, 0, 90)
	feed.Size = UDim2.fromOffset(360, 240)
	feed.BackgroundTransparency = 1
	feed.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Parent = feed

	local entries: { Frame } = {}

	local function removeEntry(entry: Frame)
		for index, candidate in entries do
			if candidate == entry then
				table.remove(entries, index)
				break
			end
		end
		if entry.Parent then
			entry:Destroy()
		end
	end

	local function addEntry(payload: any)
		local killer = if payload.killerUserId == player.UserId then "YOU" else payload.killerName
		local victim = if payload.target then "TARGET" else payload.victimName
		local killerColor = colorFor(payload.killerTeam)
		local victimColor = if payload.target then "#ffd166" else colorFor(payload.victimTeam)
		local suffix = if payload.headshot then '  <font color="#ffd166">HS</font>' else ""

		local entry = Instance.new("Frame")
		entry.Size = UDim2.fromOffset(360, 24)
		entry.BackgroundColor3 = Color3.fromRGB(10, 11, 15)
		entry.BackgroundTransparency = 0.35
		entry.BorderSizePixel = 0
		entry.Parent = feed

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = entry

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.RichText = true
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 14
		label.TextColor3 = Color3.fromRGB(230, 234, 241)
		label.TextXAlignment = Enum.TextXAlignment.Right
		label.Text = string.format(
			'<font color="%s">%s</font>  <font color="#9aa1ad">[%s]</font>  <font color="%s">%s</font>%s',
			killerColor,
			killer,
			weaponLabel(payload.weaponId),
			victimColor,
			victim,
			suffix
		)
		label.Parent = entry

		entries[#entries + 1] = entry
		if #entries > 5 then
			removeEntry(entries[1])
		end

		task.delay(5, function()
			removeEntry(entry)
		end)
	end

	local remote = Remotes.get("KillFeed") :: any
	remote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or payload.version ~= Contracts.VERSION then
			return
		end
		addEntry(payload)
	end)
end

return KillFeed
