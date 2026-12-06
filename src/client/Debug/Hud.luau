--!strict
-- Отладочная панель: состояние движения, скорость, вид.
-- Нужна для точной настройки: «слайд 12 студов» вместо «кажется коротким».

local Players = game:GetService("Players")

export type Handle = {
	set: (text: string) -> (),
	toggle: () -> (),
}

local Hud = {}

local player = Players.LocalPlayer

local function makeLabel(parent: Instance, position: UDim2, size: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = Enum.Font.Code
	label.TextSize = textSize
	label.TextColor3 = Color3.fromRGB(235, 235, 240)
	label.TextStrokeTransparency = 0.35
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Text = ""
	label.Parent = parent

	return label
end

function Hud.start(): Handle
	local gui = Instance.new("ScreenGui")
	gui.Name = "MovementHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.BackgroundColor3 = Color3.fromRGB(12, 13, 16)
	panel.BackgroundTransparency = 0.35
	panel.BorderSizePixel = 0
	panel.Position = UDim2.fromOffset(16, 104)
	panel.Size = UDim2.fromOffset(540, 74)
	panel.Parent = gui

	local stats = makeLabel(panel, UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 26), 16)
	local hint = makeLabel(panel, UDim2.fromOffset(12, 38), UDim2.new(1, -24, 0, 30), 13)
	hint.TextColor3 = Color3.fromRGB(160, 163, 172)
	hint.Text =
		"WASD / Shift sprint (hold any dir, release sticky forward) / F5 auto tac / double Shift manual tac\nLMB fire / C slide / X prone / Z dive / Space jump + mantle / F3 FOV / F2 panel"

	gui.Parent = player:WaitForChild("PlayerGui")

	local visible = true

	return {
		set = function(text: string)
			stats.Text = text
		end,
		toggle = function()
			visible = not visible
			gui.Enabled = visible
		end,
	}
end

return Hud
