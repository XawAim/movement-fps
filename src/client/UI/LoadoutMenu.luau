--!strict
-- Меню лоадаутов: 10 сборок, выбор основного и вторичного ствола,
-- слоты под 5 аттачментов, 3 перка, метательное/тактическое снаряжение
-- и полевая модификация. Аттачменты, перки и снаряжение пока пустые
-- заготовки — их каталог заполнится вместе с полноценным оружием.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LoadoutFolder = Shared:WaitForChild("Loadout")
local Loadouts = require(LoadoutFolder:WaitForChild("Loadouts"))
local Catalog = require(LoadoutFolder:WaitForChild("Catalog"))
local Definitions = require(Shared:WaitForChild("Weapons"):WaitForChild("Definitions"))
local Feel = require(Shared:WaitForChild("Weapons"):WaitForChild("Feel"))
local WeaponStats = require(Shared:WaitForChild("Weapons"):WaitForChild("WeaponStats"))
local Tuning = require(Shared:WaitForChild("Movement"):WaitForChild("Tuning"))
local LoadoutClient = require(script.Parent.Parent:WaitForChild("Loadout"):WaitForChild("LoadoutClient"))
local UiMouse = require(script.Parent:WaitForChild("UiMouse"))

local LoadoutMenu = {}
local started = false

local COLORS = {
	bg = Color3.fromRGB(12, 14, 18),
	panel = Color3.fromRGB(20, 23, 30),
	panelAlt = Color3.fromRGB(28, 32, 41),
	accent = Color3.fromRGB(235, 190, 90),
	text = Color3.fromRGB(238, 241, 247),
	muted = Color3.fromRGB(145, 152, 165),
	good = Color3.fromRGB(120, 220, 150),
}

local function makeLabel(parent: Instance, text: string, size: number, color: Color3, bold: boolean?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	label.TextSize = size
	label.TextColor3 = color
	label.Text = text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function makeButton(parent: Instance, text: string): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = COLORS.panelAlt
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Font = Enum.Font.GothamBold
	button.TextSize = 12
	button.TextColor3 = COLORS.text
	button.Text = text
	button.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = button
	return button
end

function LoadoutMenu.start()
	if started then
		return
	end
	started = true

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "LoadoutMenu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Enabled = false
	gui.Parent = playerGui

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = COLORS.bg
	overlay.BackgroundTransparency = 0.25
	overlay.BorderSizePixel = 0
	overlay.Parent = gui

	local root = Instance.new("Frame")
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(980, 600)
	root.BackgroundColor3 = COLORS.panel
	root.BackgroundTransparency = 0.05
	root.BorderSizePixel = 0
	root.Parent = gui

	local rootCorner = Instance.new("UICorner")
	rootCorner.CornerRadius = UDim.new(0, 12)
	rootCorner.Parent = root

	local header = makeLabel(root, "LOADOUTS  ·  H CLOSE", 20, COLORS.text, true)
	header.Position = UDim2.fromOffset(24, 16)
	header.Size = UDim2.fromOffset(500, 28)

	local listPanel = Instance.new("Frame")
	listPanel.Position = UDim2.fromOffset(24, 58)
	listPanel.Size = UDim2.fromOffset(250, 518)
	listPanel.BackgroundColor3 = COLORS.panelAlt
	listPanel.BackgroundTransparency = 0.35
	listPanel.BorderSizePixel = 0
	listPanel.Parent = root

	local listCorner = Instance.new("UICorner")
	listCorner.CornerRadius = UDim.new(0, 8)
	listCorner.Parent = listPanel

	local editor = Instance.new("Frame")
	editor.Position = UDim2.fromOffset(294, 58)
	editor.Size = UDim2.fromOffset(662, 518)
	editor.BackgroundColor3 = COLORS.panelAlt
	editor.BackgroundTransparency = 0.35
	editor.BorderSizePixel = 0
	editor.Parent = root

	local editorCorner = Instance.new("UICorner")
	editorCorner.CornerRadius = UDim.new(0, 8)
	editorCorner.Parent = editor

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 6)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = listPanel

	local listButtons: { TextButton } = {}
	for index = 1, Loadouts.MAX_LOADOUTS do
		local button = makeButton(listPanel, "")
		button.LayoutOrder = index
		button.Size = UDim2.new(1, -16, 0, 42)
		button.Position = UDim2.fromOffset(8, 0)
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.Text = "LOADOUT " .. index
		listButtons[index] = button
	end

	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 8)
	listPad.PaddingLeft = UDim.new(0, 8)
	listPad.PaddingRight = UDim.new(0, 8)
	listPad.Parent = listPanel

	-- Состояние экрана: индекс выбранной сборки и её черновик.
	local selectedIndex = 1
	local draft: Loadouts.Loadout? = nil
	local editing = false

	local content = Instance.new("Frame")
	content.Position = UDim2.fromOffset(20, 16)
	content.Size = UDim2.new(1, -40, 1, -32)
	content.BackgroundTransparency = 1
	content.Parent = editor

	local contentLayout = Instance.new("UIListLayout")
	contentLayout.Padding = UDim.new(0, 8)
	contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
	contentLayout.Parent = content

	local nameLabel = makeLabel(content, "", 18, COLORS.text, true)
	nameLabel.Size = UDim2.new(1, 0, 0, 26)

	local primaryLabel = makeLabel(content, "PRIMARY", 12, COLORS.muted, true)
	primaryLabel.Size = UDim2.new(1, 0, 0, 18)

	local primaryRow = Instance.new("Frame")
	primaryRow.Size = UDim2.new(1, 0, 0, 34)
	primaryRow.BackgroundTransparency = 1
	primaryRow.Parent = content

	local primaryLayout = Instance.new("UIListLayout")
	primaryLayout.FillDirection = Enum.FillDirection.Horizontal
	primaryLayout.Padding = UDim.new(0, 6)
	primaryLayout.Parent = primaryRow

	local secondaryLabel = makeLabel(content, "SECONDARY", 12, COLORS.muted, true)
	secondaryLabel.Size = UDim2.new(1, 0, 0, 18)

	local secondaryRow = Instance.new("Frame")
	secondaryRow.Size = UDim2.new(1, 0, 0, 34)
	secondaryRow.BackgroundTransparency = 1
	secondaryRow.Parent = content

	local secondaryLayout = Instance.new("UIListLayout")
	secondaryLayout.FillDirection = Enum.FillDirection.Horizontal
	secondaryLayout.Padding = UDim.new(0, 6)
	secondaryLayout.Parent = secondaryRow

	local attachmentsLabel = makeLabel(content, "ATTACHMENTS  ·  SLOTS 5", 12, COLORS.muted, true)
	attachmentsLabel.Size = UDim2.new(1, 0, 0, 18)

	local attachmentRows: { TextLabel } = {}
	for slot = 1, Loadouts.MAX_ATTACHMENTS do
		local row = makeLabel(content, "", 13, COLORS.muted, false)
		row.Size = UDim2.new(1, 0, 0, 20)
		attachmentRows[slot] = row
	end

	local perksLabel = makeLabel(content, "PERKS  ·  SLOTS 3", 12, COLORS.muted, true)
	perksLabel.Size = UDim2.new(1, 0, 0, 18)

	local perkRows: { TextLabel } = {}
	for slot = 1, Loadouts.MAX_PERKS do
		local row = makeLabel(content, "", 13, COLORS.muted, false)
		row.Size = UDim2.new(1, 0, 0, 20)
		perkRows[slot] = row
	end

	local equipmentLabel = makeLabel(content, "LETHAL  ·  TACTICAL  ·  FIELD UPGRADE", 12, COLORS.muted, true)
	equipmentLabel.Size = UDim2.new(1, 0, 0, 18)

	local lethalLabel = makeLabel(content, "", 13, COLORS.muted, false)
	lethalLabel.Size = UDim2.new(1, 0, 0, 20)
	local tacticalLabel = makeLabel(content, "", 13, COLORS.muted, false)
	tacticalLabel.Size = UDim2.new(1, 0, 0, 20)
	local fieldUpgradeLabel = makeLabel(content, "", 13, COLORS.muted, false)
	fieldUpgradeLabel.Size = UDim2.new(1, 0, 0, 20)

	local statusLabel = makeLabel(content, "", 12, COLORS.muted, false)
	statusLabel.Size = UDim2.new(1, 0, 0, 22)

	local actions = Instance.new("Frame")
	actions.Size = UDim2.new(1, 0, 0, 34)
	actions.BackgroundTransparency = 1
	actions.Parent = content

	local actionsLayout = Instance.new("UIListLayout")
	actionsLayout.FillDirection = Enum.FillDirection.Horizontal
	actionsLayout.Padding = UDim.new(0, 8)
	actionsLayout.Parent = actions

	local makeActiveButton = makeButton(actions, "MAKE ACTIVE")
	makeActiveButton.Size = UDim2.fromOffset(130, 32)
	local saveButton = makeButton(actions, "SAVE")
	saveButton.Size = UDim2.fromOffset(90, 32)
	local detailsButton = makeButton(actions, "DETAILS")
	detailsButton.Size = UDim2.fromOffset(90, 32)
	local closeButton = makeButton(actions, "CLOSE [H]")
	closeButton.Size = UDim2.fromOffset(100, 32)

	-- Экран DETAILS: список параметров выбранного ствола, как в COD.
	local detailsPanel = Instance.new("Frame")
	detailsPanel.Name = "Details"
	detailsPanel.Position = UDim2.fromOffset(20, 16)
	detailsPanel.Size = UDim2.new(1, -40, 1, -32)
	detailsPanel.BackgroundColor3 = COLORS.panel
	detailsPanel.BackgroundTransparency = 0.1
	detailsPanel.BorderSizePixel = 0
	detailsPanel.Visible = false
	detailsPanel.Parent = editor

	local detailsCorner = Instance.new("UICorner")
	detailsCorner.CornerRadius = UDim.new(0, 8)
	detailsCorner.Parent = detailsPanel

	local detailsTitle = makeLabel(detailsPanel, "DETAILS", 18, COLORS.text, true)
	detailsTitle.Position = UDim2.fromOffset(16, 12)
	detailsTitle.Size = UDim2.fromOffset(220, 24)

	local detailsName = makeLabel(detailsPanel, "", 12, COLORS.muted, true)
	detailsName.Position = UDim2.fromOffset(16, 36)
	detailsName.Size = UDim2.fromOffset(360, 18)

	local primaryTab = makeButton(detailsPanel, "PRIMARY")
	primaryTab.AnchorPoint = Vector2.new(1, 0)
	primaryTab.Position = UDim2.fromOffset(-116, 12)
	primaryTab.Size = UDim2.fromOffset(100, 28)
	local secondaryTab = makeButton(detailsPanel, "SECONDARY")
	secondaryTab.AnchorPoint = Vector2.new(1, 0)
	secondaryTab.Position = UDim2.fromOffset(-8, 12)
	secondaryTab.Size = UDim2.fromOffset(100, 28)

	local detailsRowValues: { TextLabel } = {}
	local detailsRowLabels: { TextLabel } = {}
	local DETAILS_ROW_HEIGHT = 41
	for index = 1, 18 do
		local column = if index <= 9 then 0 else 1
		local row = if column == 0 then index else index - 9
		local x = 16 + column * 310
		local y = 62 + (row - 1) * DETAILS_ROW_HEIGHT
		local valueLabel = makeLabel(detailsPanel, "", 15, COLORS.text, true)
		valueLabel.Position = UDim2.fromOffset(x, y)
		valueLabel.Size = UDim2.fromOffset(280, 20)
		local captionLabel = makeLabel(detailsPanel, "", 11, COLORS.muted, false)
		captionLabel.Position = UDim2.fromOffset(x, y + 19)
		captionLabel.Size = UDim2.fromOffset(280, 16)
		local line = Instance.new("Frame")
		line.Position = UDim2.fromOffset(x, y + 39)
		line.Size = UDim2.fromOffset(280, 1)
		line.BackgroundColor3 = COLORS.muted
		line.BackgroundTransparency = 0.8
		line.BorderSizePixel = 0
		line.Parent = detailsPanel
		detailsRowValues[index] = valueLabel
		detailsRowLabels[index] = captionLabel
	end

	local detailsBack = makeButton(detailsPanel, "BACK")
	detailsBack.AnchorPoint = Vector2.new(0, 1)
	detailsBack.Position = UDim2.new(0, 16, 1, -12)
	detailsBack.Size = UDim2.fromOffset(100, 30)

	local detailsOpen = false
	local detailsSlot: "primary" | "secondary" = "primary"

	local function renderDetails()
		local state = LoadoutClient.getState()
		local source: Loadouts.Loadout? = draft
		if not source and state and state.loadouts then
			source = state.loadouts[state.activeIndex]
		end
		if not source then
			return
		end
		local weaponId = if detailsSlot == "primary" then source.primary.weaponId else source.secondary.weaponId
		local definition = Definitions[weaponId]
		local feel = Feel[weaponId]
		if not definition or not feel then
			detailsName.Text = string.upper(weaponId)
			return
		end
		detailsName.Text = string.upper(Loadouts.weaponName(Catalog, weaponId))
			.. "  ·  "
			.. string.upper(definition.class)
		local rows = WeaponStats.rows(definition, feel, Tuning)
		for index = 1, 18 do
			local row = rows[index]
			if row then
				detailsRowValues[index].Text = row.value
				detailsRowLabels[index].Text = row.label
			end
		end
		primaryTab.BackgroundColor3 = if detailsSlot == "primary" then COLORS.accent else COLORS.panelAlt
		primaryTab.TextColor3 = if detailsSlot == "primary" then Color3.fromRGB(20, 20, 20) else COLORS.text
		secondaryTab.BackgroundColor3 = if detailsSlot == "secondary" then COLORS.accent else COLORS.panelAlt
		secondaryTab.TextColor3 = if detailsSlot == "secondary" then Color3.fromRGB(20, 20, 20) else COLORS.text
	end

	-- Кнопки выбора стволов создаём один раз под текущий каталог.
	local primaryButtons: { [string]: TextButton } = {}
	for _, option in Catalog.weapons.primary do
		local button = makeButton(primaryRow, option.name)
		button.Size = UDim2.fromOffset(140, 30)
		primaryButtons[option.id] = button
	end
	local secondaryButtons: { [string]: TextButton } = {}
	for _, option in Catalog.weapons.secondary do
		local button = makeButton(secondaryRow, option.name)
		button.Size = UDim2.fromOffset(140, 30)
		secondaryButtons[option.id] = button
	end

	local function refresh()
		local state = LoadoutClient.getState()
		if not state then
			nameLabel.Text = "WAITING FOR SERVER..."
			return
		end
		if selectedIndex < 1 or selectedIndex > #state.loadouts then
			selectedIndex = state.activeIndex
		end
		if not draft then
			draft = Loadouts.clone(state.loadouts[selectedIndex])
		end
		local current = draft :: Loadouts.Loadout

		local activeIndex = state.activeIndex
		for index, button in listButtons do
			local loadout = state.loadouts[index]
			local name = if loadout then loadout.name else "Loadout " .. index
			local marker = if index == selectedIndex then "▶ " else "  "
			local suffix = if index == activeIndex then "  · ACTIVE" else ""
			button.Text = marker .. name .. suffix
			button.TextColor3 = if index == selectedIndex then COLORS.accent else COLORS.text
		end

		nameLabel.Text = current.name .. if selectedIndex == activeIndex then "  ·  ACTIVE" else ""
		statusLabel.Text = if editing then "SAVING..." else "EDITING LOADOUT " .. selectedIndex
		statusLabel.TextColor3 = if editing then COLORS.muted else COLORS.good

		for id, button in primaryButtons do
			local selected = current.primary.weaponId == id
			button.BackgroundColor3 = if selected then COLORS.accent else COLORS.panelAlt
			button.TextColor3 = if selected then Color3.fromRGB(20, 20, 20) else COLORS.text
		end
		for id, button in secondaryButtons do
			local selected = current.secondary.weaponId == id
			button.BackgroundColor3 = if selected then COLORS.accent else COLORS.panelAlt
			button.TextColor3 = if selected then Color3.fromRGB(20, 20, 20) else COLORS.text
		end

		for slot = 1, Loadouts.MAX_ATTACHMENTS do
			local id = current.primary.attachments[slot]
			local name = if id then Loadouts.weaponName(Catalog, id) else "EMPTY  ·  no attachments yet"
			attachmentRows[slot].Text = string.format("  Slot %d:  %s", slot, name)
		end
		for slot = 1, Loadouts.MAX_PERKS do
			local id = current.perks[slot]
			perkRows[slot].Text = string.format("  Perk %d:  %s", slot, id or "EMPTY  ·  perk placeholder")
		end
		lethalLabel.Text = "  Lethal:  " .. (if current.lethal then current.lethal else "EMPTY  ·  placeholder")
		tacticalLabel.Text = "  Tactical:  "
			.. (if current.tactical then current.tactical else "EMPTY  ·  placeholder")
		fieldUpgradeLabel.Text = "  Field upgrade:  "
			.. (if current.fieldUpgrade then current.fieldUpgrade else "EMPTY  ·  placeholder")

		content.Visible = not detailsOpen
		detailsPanel.Visible = detailsOpen
		if detailsOpen then
			renderDetails()
		end
	end

	local function acceptState(state: any)
		if state and selectedIndex == 1 and draft == nil then
			selectedIndex = state.activeIndex
		end
		if state and state.loadouts and state.loadouts[selectedIndex] and not editing then
			-- Если сервер вернул нашу сборку (или отклонил правку), берём её за основу.
			draft = Loadouts.clone(state.loadouts[selectedIndex])
		end
		editing = false
		refresh()
	end

	local function chooseLoadout(index: number)
		selectedIndex = index
		local state = LoadoutClient.getState()
		if state and state.loadouts[index] then
			draft = Loadouts.clone(state.loadouts[index])
		end
		editing = false
		if state and state.activeIndex ~= index then
			LoadoutClient.select(index)
		end
		refresh()
	end

	for index, button in listButtons do
		button.Activated:Connect(function()
			chooseLoadout(index)
		end)
	end

	for id, button in primaryButtons do
		button.Activated:Connect(function()
			if not draft then
				return
			end
			local nextLoadout, reason = Loadouts.setWeapon(draft, "primary", id, Catalog)
			if nextLoadout then
				draft = nextLoadout
				refresh()
			elseif reason then
				statusLabel.Text = reason
				statusLabel.TextColor3 = Color3.fromRGB(240, 110, 100)
			end
		end)
	end

	for id, button in secondaryButtons do
		button.Activated:Connect(function()
			if not draft then
				return
			end
			local nextLoadout, reason = Loadouts.setWeapon(draft, "secondary", id, Catalog)
			if nextLoadout then
				draft = nextLoadout
				refresh()
			elseif reason then
				statusLabel.Text = reason
				statusLabel.TextColor3 = Color3.fromRGB(240, 110, 100)
			end
		end)
	end

	makeActiveButton.Activated:Connect(function()
		local state = LoadoutClient.getState()
		if state and state.activeIndex ~= selectedIndex then
			LoadoutClient.select(selectedIndex)
		end
		refresh()
	end)

	saveButton.Activated:Connect(function()
		if not draft then
			return
		end
		editing = true
		refresh()
		LoadoutClient.update(selectedIndex, draft)
	end)

	local function setOpen(open: boolean)
		gui.Enabled = open
		if not open then
			detailsOpen = false
			detailsPanel.Visible = false
			content.Visible = true
		end
		if open then
			UiMouse.acquire("loadouts")
			if not draft then
				acceptState(LoadoutClient.getState())
			else
				refresh()
			end
		else
			UiMouse.release("loadouts")
		end
	end

	detailsButton.Activated:Connect(function()
		detailsOpen = not detailsOpen
		if detailsOpen then
			detailsSlot = "primary"
		end
		refresh()
	end)

	primaryTab.Activated:Connect(function()
		detailsSlot = "primary"
		renderDetails()
	end)

	secondaryTab.Activated:Connect(function()
		detailsSlot = "secondary"
		renderDetails()
	end)

	detailsBack.Activated:Connect(function()
		detailsOpen = false
		refresh()
	end)

	closeButton.Activated:Connect(function()
		setOpen(false)
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.H then
			setOpen(not gui.Enabled)
		elseif input.KeyCode == Enum.KeyCode.Escape and gui.Enabled then
			setOpen(false)
		end
	end)

	LoadoutClient.subscribe(function(state: any)
		if state and draft ~= nil then
			acceptState(state)
		end
	end)
end

return LoadoutMenu
