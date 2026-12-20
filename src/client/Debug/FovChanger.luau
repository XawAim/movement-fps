--!strict
-- FOV-ченджер: ползунок внизу слева, F3 — скрыть/показать,
-- минус/равно — точная подстройка. Работает и в игре, не только в dev.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FovConfig = require(script.Parent.Parent:WaitForChild("Camera"):WaitForChild("FovConfig"))
local UiMouse = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("UiMouse"))

local FovChanger = {}
local started = false

-- На macOS быстрый тряс мышью показывает увеличенный системный курсор.
-- В игре держим курсор залоченным в центре, чтобы это не срабатывало.
local function setCursorVisible(visible: boolean)
	UserInputService.MouseIconEnabled = visible
	UserInputService.MouseBehavior = if visible then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
end

local PANEL_BG = Color3.fromRGB(12, 13, 17)
local TRACK_BG = Color3.fromRGB(38, 41, 48)
local ACCENT = Color3.fromRGB(226, 98, 46)
local TEXT = Color3.fromRGB(232, 235, 242)
local MUTED = Color3.fromRGB(150, 154, 164)

function FovChanger.start()
	if started then
		return
	end
	started = true

	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "FovChanger"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Enabled = false
	setCursorVisible(false)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0, 1)
	panel.Position = UDim2.new(0, 16, 1, -16)
	panel.Size = UDim2.fromOffset(360, 60)
	panel.BackgroundColor3 = PANEL_BG
	panel.BackgroundTransparency = 0.15
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = panel

	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromOffset(12, 7)
	title.Size = UDim2.fromOffset(38, 22)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextColor3 = TEXT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "FOV"
	title.Parent = panel

	local valueButton = Instance.new("TextButton")
	valueButton.Position = UDim2.fromOffset(52, 6)
	valueButton.Size = UDim2.fromOffset(44, 24)
	valueButton.BackgroundColor3 = Color3.fromRGB(25, 27, 33)
	valueButton.BorderSizePixel = 0
	valueButton.Font = Enum.Font.Code
	valueButton.TextSize = 13
	valueButton.TextColor3 = TEXT
	valueButton.Text = tostring(FovConfig.BaseFov)
	valueButton.Parent = panel

	local valueCorner = Instance.new("UICorner")
	valueCorner.CornerRadius = UDim.new(0, 5)
	valueCorner.Parent = valueButton

	local minus = Instance.new("TextButton")
	minus.Position = UDim2.fromOffset(102, 6)
	minus.Size = UDim2.fromOffset(28, 24)
	minus.BackgroundColor3 = Color3.fromRGB(25, 27, 33)
	minus.BorderSizePixel = 0
	minus.Font = Enum.Font.GothamBold
	minus.TextSize = 15
	minus.TextColor3 = TEXT
	minus.Text = "-"
	minus.Parent = panel

	local plus = Instance.new("TextButton")
	plus.Position = UDim2.fromOffset(318, 6)
	plus.Size = UDim2.fromOffset(28, 24)
	plus.BackgroundColor3 = Color3.fromRGB(25, 27, 33)
	plus.BorderSizePixel = 0
	plus.Font = Enum.Font.GothamBold
	plus.TextSize = 15
	plus.TextColor3 = TEXT
	plus.Text = "+"
	plus.Parent = panel

	local track = Instance.new("TextButton")
	track.Position = UDim2.fromOffset(140, 14)
	track.Size = UDim2.fromOffset(168, 10)
	track.BackgroundColor3 = TRACK_BG
	track.BorderSizePixel = 0
	track.AutoButtonColor = false
	track.Text = ""
	track.Parent = panel

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0.5, 1)
	fill.BackgroundColor3 = ACCENT
	fill.BorderSizePixel = 0
	fill.Parent = track

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.Size = UDim2.fromOffset(14, 14)
	knob.BackgroundColor3 = TEXT
	knob.BorderSizePixel = 0
	knob.Parent = track

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob

	local hint = Instance.new("TextLabel")
	hint.Position = UDim2.fromOffset(52, 36)
	hint.Size = UDim2.fromOffset(294, 16)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.GothamMedium
	hint.TextSize = 10
	hint.TextColor3 = MUTED
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Text = "F3 hide  ·  - / = adjust  ·  click the value to reset"
	hint.Parent = panel

	local function update()
		local range = FovConfig.Max - FovConfig.Min
		local alpha = if range > 0 then (FovConfig.BaseFov - FovConfig.Min) / range else 0
		valueButton.Text = tostring(FovConfig.BaseFov)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.fromScale(alpha, 0.5)
	end

	local function setFromX(screenX: number)
		local width = math.max(track.AbsoluteSize.X, 1)
		local alpha = math.clamp((screenX - track.AbsolutePosition.X) / width, 0, 1)
		FovConfig.set(FovConfig.Min + alpha * (FovConfig.Max - FovConfig.Min))
		update()
	end

	local dragging = false

	track.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			setFromX(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not dragging then
			return
		end

		if
			input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		then
			setFromX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)

	minus.Activated:Connect(function()
		FovConfig.add(-FovConfig.Step)
		update()
	end)

	plus.Activated:Connect(function()
		FovConfig.add(FovConfig.Step)
		update()
	end)

	valueButton.Activated:Connect(function()
		FovConfig.reset()
		update()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, _processed: boolean)
		if UserInputService:GetFocusedTextBox() then
			return
		end

		local key = input.KeyCode
		if key == Enum.KeyCode.F3 then
			gui.Enabled = not gui.Enabled
			setCursorVisible(gui.Enabled)
		elseif key == Enum.KeyCode.Minus then
			FovConfig.add(-FovConfig.Step)
			update()
		elseif key == Enum.KeyCode.Equals then
			FovConfig.add(FovConfig.Step)
			update()
		end
	end)

	-- Чат и другие текстовые поля должны возвращать обычный курсор.
	UserInputService.TextBoxFocused:Connect(function()
		setCursorVisible(true)
	end)
	UserInputService.TextBoxFocusReleased:Connect(function()
		if not gui.Enabled then
			setCursorVisible(false)
		end
	end)

	update()
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Курсор может сброситься после респавна, выхода из меню Roblox или
	-- смены фокуса окна. Держим его залоченным, пока не открыта FOV-панель
	-- и не введён текст. Last priority — чтобы перебить камеру и CoreGui.
	local textFocused = false

	local function refreshCursor()
		local showCursor = gui.Enabled or textFocused or UiMouse.isOpen()
		local wantedBehavior = if showCursor then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
		if UserInputService.MouseIconEnabled ~= showCursor then
			UserInputService.MouseIconEnabled = showCursor
		end
		if UserInputService.MouseBehavior ~= wantedBehavior then
			UserInputService.MouseBehavior = wantedBehavior
		end
	end

	UserInputService.TextBoxFocused:Connect(function()
		textFocused = true
		refreshCursor()
	end)
	UserInputService.TextBoxFocusReleased:Connect(function()
		textFocused = false
		refreshCursor()
	end)
	UserInputService.WindowFocused:Connect(function()
		refreshCursor()
	end)
	player.CharacterAdded:Connect(function()
		refreshCursor()
	end)

	RunService:BindToRenderStep("CursorLock", Enum.RenderPriority.Last.Value, refreshCursor)
	refreshCursor()
end

return FovChanger
