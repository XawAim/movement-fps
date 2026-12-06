--!strict
-- История позиций персонажей для серверной компенсации задержки.
-- Храним только части персонажей; перед raycast откатываем чужие модели
-- на момент выстрела и сразу возвращаем обратно.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LagCompensation = {}
local started = false
local histories: { [Player]: { { time: number, parts: { [BasePart]: CFrame } } } } = {}
local MAX_HISTORY = 1.2
local SAMPLE_INTERVAL = 1 / 20
local nextSample = 0

local function capture()
	local now = os.clock()
	if now < nextSample then
		return
	end
	nextSample = now + SAMPLE_INTERVAL

	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then
			continue
		end
		local parts: { [BasePart]: CFrame } = {}
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("BasePart") then
				parts[descendant] = descendant.CFrame
			end
		end
		local history = histories[player]
		if not history then
			history = {}
			histories[player] = history
		end
		table.insert(history, { time = now, parts = parts })
		while #history > 0 and now - history[1].time > MAX_HISTORY do
			table.remove(history, 1)
		end
	end
end

function LagCompensation.start()
	if started then
		return
	end
	started = true
	RunService.Heartbeat:Connect(capture)
end

local function pingSeconds(player: Player): number
	local ok, value = pcall(function()
		return player:GetNetworkPing()
	end)
	if not ok or type(value) ~= "number" then
		return 0
	end
	-- В Roblox это секунды; некоторые API-обёртки отдают миллисекунды.
	if value > 1 then
		return value / 1000
	end
	return value
end

-- Возвращает restore() или nil. Вызывать перед raycast и restore сразу после.
function LagCompensation.rewind(shooter: Player): (() -> ())?
	local target = os.clock() - math.clamp(pingSeconds(shooter) * 0.5, 0, 0.15)
	local saved: { [BasePart]: CFrame } = {}
	local found = false

	for player, history in histories do
		if player == shooter then
			continue
		end
		local snapshot = nil
		for index = #history, 1, -1 do
			if history[index].time <= target then
				snapshot = history[index]
				break
			end
		end
		if snapshot then
			found = true
			for part, cframe in snapshot.parts do
				if part.Parent then
					saved[part] = part.CFrame
					part.CFrame = cframe
				end
			end
		end
	end

	if not found then
		return nil
	end

	return function()
		for part, cframe in saved do
			if part.Parent then
				part.CFrame = cframe
			end
		end
	end
end

function LagCompensation.clearPlayer(player: Player)
	histories[player] = nil
end

return LagCompensation
