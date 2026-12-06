--!strict
-- Переносит импортированные стволы из Workspace в ReplicatedStorage,
-- чтобы клиент гарантированно видел их при StreamingEnabled.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TestGuns = require(Shared:WaitForChild("Weapons"):WaitForChild("TestGuns"))

local Assets = ReplicatedStorage:WaitForChild("Assets")
local gunsFolder = Assets:FindFirstChild("Guns")
if not gunsFolder then
	gunsFolder = Instance.new("Folder")
	gunsFolder.Name = "Guns"
	gunsFolder.Parent = Assets
end

local names: { string } = {}
for _, gun in TestGuns do
	table.insert(names, gun.asset)
	for _, alias in gun.aliases do
		table.insert(names, alias)
	end
end

local moved = 0
for _, candidate in Workspace:GetDescendants() do
	if candidate:IsA("Model") then
		local lower = string.lower(candidate.Name)
		for _, name in names do
			if lower == string.lower(name) then
				candidate.Parent = gunsFolder
				moved += 1
				print("[GunRegistry] moved " .. candidate.Name)
				break
			end
		end
	end
end

print(string.format("[GunRegistry] ready, %d guns in Assets.Guns", moved))
