-- Скрывает стандартные части тела локального игрока, оставляя только CustomVisual.
-- Клиент сам применяет внешность персонажа и сбрасывает Transparency, поэтому прячем на клиенте.

local Players = game:GetService("Players")

local function hideDefault(character: Model)
	local visual = character:FindFirstChild("CustomVisual")
	if not visual then
		return
	end
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsDescendantOf(visual) then
			if d.Transparency ~= 1 then
				d.Transparency = 1
			end
			if d.CastShadow then
				d.CastShadow = false
			end
		end
	end
end

local function watch(character: Model)
	local visual = character:WaitForChild("CustomVisual", 20)
	if not visual then
		return
	end
	task.spawn(function()
		while character.Parent do
			hideDefault(character)
			task.wait(0.1)
		end
	end)
end

local player = Players.LocalPlayer
player.CharacterAdded:Connect(watch)
if player.Character then
	watch(player.Character)
end
