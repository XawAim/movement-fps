--!strict
-- Dev-каталог карт: Right Shift — открыть/закрыть, клик по карте — переключить.
-- Left Shift занят спринтом, Right Shift свободен.
-- Список и метаданные берутся из replicated MapCatalog, текущая карта —
-- из атрибута Workspace.TdmMapId, который выставляет MatchService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local MapCatalog = require(Shared:WaitForChild("MapCatalog"))
local UiMouse = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("UiMouse"))

local MapCatalogUi = {}
local started = false

local PANEL_BG = Color3.fromRGB(12, 13, 17)
local CARD_BG = Color3.fromRGB(24, 26, 32)
local TEXT = Color3.fromRGB(238, 241, 247)
local MUTED = Color3.fromRGB(150, 156, 170)
local ACCENT = Color3.fromRGB(226, 98, 46)

local function corner(parent: Instance, radius: number)
	local instance = Instance.new("UICorner")
	instance.CornerRadius = UDim.new(0, radius)
	instance.Parent = parent
end

local function label(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	font: Enum.Font,
	textSize: number
): TextLabel
	local instance = Instance.new("TextLabel")
	instance.BackgroundTransparency = 1
	instance.Size = size
	instance.Position = position
	instance.Font = font
	instance.TextSize = textSize
	instance.TextColor3 = TEXT
	instance.Text = text
	instance.TextXAlignment = Enum.TextXAlignment.Left
	instance.TextYAlignment = Enum.TextYAlignment.Top
	instance.Parent = parent
	return instance
end

function MapCatalogUi.start()
	if started or not Config.ShowDevTools then
		return
	end
	started = true

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local mapRemote = Remotes.get("MapSelect") :: any

	local maps: { any } = {}
	for _, map in MapCatalog.all() do
		table.insert(maps, map)
	end
	table.sort(maps, function(a, b)
		return tostring(a.id) < tostring(b.id)
	end)

	local hintGui = Instance.new("ScreenGui")
	hintGui.Name = "MapCatalogHint"
	hintGui.ResetOnSpawn = false
	hintGui.IgnoreGuiInset = true
	hintGui.DisplayOrder = 4

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0, 0)
	hint.Position = UDim2.fromOffset(12, 48)
	hint.Size = UDim2.fromOffset(210, 18)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Code
	hint.TextSize = 12
	hint.TextColor3 = MUTED
	hint.Text = "R-SHIFT  ·  MAP CATALOG"
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Parent = hintGui
	hintGui.Parent = playerGui

	local gui = Instance.new("ScreenGui")
	gui.Name = "MapCatalog"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Enabled = false
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(650, 500)
	panel.BackgroundColor3 = PANEL_BG
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Parent = gui

	corner(panel, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(70, 76, 90)
	stroke.Transparency = 0.25
	stroke.Thickness = 1
	stroke.Parent = panel

	local title =
		label(panel, "MAP CATALOG", UDim2.fromOffset(300, 28), UDim2.fromOffset(18, 14), Enum.Font.GothamBold, 24)
	title.TextColor3 = TEXT

	local subtitle = label(
		panel,
		"DEV  ·  CHOOSE A MAP TO LOAD",
		UDim2.fromOffset(420, 18),
		UDim2.fromOffset(18, 44),
		Enum.Font.GothamMedium,
		12
	)
	subtitle.TextColor3 = MUTED

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -16, 0, 14)
	close.Size = UDim2.fromOffset(104, 28)
	close.BackgroundColor3 = Color3.fromRGB(32, 35, 43)
	close.BorderSizePixel = 0
	close.AutoButtonColor = true
	close.Font = Enum.Font.GothamBold
	close.TextSize = 11
	close.TextColor3 = MUTED
	close.Text = "CLOSE  [RSHIFT]"
	close.Parent = panel
	corner(close, 6)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(18, 78)
	scroll.Size = UDim2.new(1, -36, 1, -140)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = ACCENT
	scroll.CanvasSize = UDim2.fromOffset(0, #maps * 106 + 2)
	scroll.Parent = panel

	local status = label(panel, "", UDim2.new(1, -36, 0, 20), UDim2.new(0, 18, 1, -38), Enum.Font.GothamMedium, 12)
	status.TextColor3 = MUTED

	local hintBottom = label(
		panel,
		"Click a map to load it. Works in dev only.",
		UDim2.new(1, -36, 0, 16),
		UDim2.new(0, 18, 1, -18),
		Enum.Font.GothamMedium,
		11
	)
	hintBottom.TextColor3 = Color3.fromRGB(110, 116, 130)

	type Card = {
		map: any,
		button: TextButton,
		stroke: UIStroke,
		badge: TextLabel,
	}
	local cards: { Card } = {}

	local function currentMapId(): string
		local attribute = Workspace:GetAttribute("TdmMapId")
		if type(attribute) == "string" then
			return attribute
		end
		return Config.Match.MapId
	end

	local function updateSelection()
		local current = currentMapId()
		local currentName = current
		for _, card in cards do
			local selected = card.map.id == current
			card.stroke.Transparency = if selected then 0 else 1
			card.stroke.Color = ACCENT
			card.badge.Visible = selected
			if selected then
				currentName = tostring(card.map.displayName or card.map.id)
			end
		end
		status.Text = string.format("CURRENT: %s", currentName)
	end

	for index, map in maps do
		local cardButton = Instance.new("TextButton")
		cardButton.Name = tostring(map.id)
		cardButton.Position = UDim2.fromOffset(0, (index - 1) * 106)
		cardButton.Size = UDim2.new(1, -8, 0, 96)
		cardButton.BackgroundColor3 = CARD_BG
		cardButton.BackgroundTransparency = 0.08
		cardButton.BorderSizePixel = 0
		cardButton.AutoButtonColor = true
		cardButton.Text = ""
		cardButton.Parent = scroll
		corner(cardButton, 8)

		local cardStroke = Instance.new("UIStroke")
		cardStroke.Color = ACCENT
		cardStroke.Thickness = 2
		cardStroke.Transparency = 1
		cardStroke.Parent = cardButton

		local name = label(
			cardButton,
			tostring(map.displayName or map.id),
			UDim2.new(0.62, 0, 0, 26),
			UDim2.fromOffset(14, 10),
			Enum.Font.GothamBold,
			20
		)
		name.TextXAlignment = Enum.TextXAlignment.Left

		local id = label(
			cardButton,
			string.upper(tostring(map.id)),
			UDim2.new(0.5, 0, 0, 16),
			UDim2.fromOffset(15, 36),
			Enum.Font.Code,
			11
		)
		id.TextColor3 = MUTED

		local width = math.floor(math.abs(map.bounds.max.x - map.bounds.min.x) + 0.5)
		local depth = math.floor(math.abs(map.bounds.max.z - map.bounds.min.z) + 0.5)
		local stats = label(
			cardButton,
			string.format("%d × %d  ·  %d SPAWNS  ·  %d COVER", width, depth, #map.spawns, map.coverCount),
			UDim2.new(0.55, 0, 0, 16),
			UDim2.new(1, -14, 0, 12),
			Enum.Font.Code,
			11
		)
		stats.AnchorPoint = Vector2.new(1, 0)
		stats.TextXAlignment = Enum.TextXAlignment.Right
		stats.TextColor3 = MUTED

		local description = label(
			cardButton,
			tostring(map.description or ""),
			UDim2.new(1, -28, 0, 36),
			UDim2.fromOffset(15, 56),
			Enum.Font.GothamMedium,
			12
		)
		description.TextColor3 = Color3.fromRGB(178, 183, 195)
		description.TextWrapped = true

		local badge =
			label(cardButton, "CURRENT", UDim2.fromOffset(90, 16), UDim2.new(1, -14, 0, 34), Enum.Font.GothamBold, 10)
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.TextXAlignment = Enum.TextXAlignment.Right
		badge.TextColor3 = ACCENT
		badge.Visible = false

		cardButton.Activated:Connect(function()
			if map.id == currentMapId() then
				status.Text = "ALREADY CURRENT"
				return
			end
			status.Text = "REQUESTED: " .. tostring(map.displayName or map.id)
			mapRemote:FireServer({ mapId = map.id })
		end)

		table.insert(cards, {
			map = map,
			button = cardButton,
			stroke = cardStroke,
			badge = badge,
		})
	end

	local function setOpen(open: boolean)
		gui.Enabled = open
		hintGui.Enabled = not open
		if open then
			updateSelection()
			UiMouse.acquire("mapcatalog")
		else
			UiMouse.release("mapcatalog")
		end
	end

	close.Activated:Connect(function()
		setOpen(false)
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.RightShift then
			setOpen(not gui.Enabled)
		elseif gui.Enabled and input.KeyCode == Enum.KeyCode.Escape then
			setOpen(false)
		end
	end)

	Workspace:GetAttributeChangedSignal("TdmMapId"):Connect(updateSelection)
	updateSelection()
end

return MapCatalogUi
