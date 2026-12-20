--!strict
-- Runtime-слой remote-сообщений. Никакой другой модуль не создаёт RemoteEvent.
-- Валидация формы и token bucket — до вызова обработчика.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RateLimiter = require(script.Parent.RateLimiter)
local RemoteSchema = require(script.Parent.RemoteSchema)

local Remotes = {}

type Handler = (player: Player, payload: any) -> ()

local folder: Folder? = nil
local events: { [string]: Instance } = {}
local handlers: { [string]: Handler } = {}
local buckets: { [string]: { [Player]: RateLimiter.Bucket } } = {}
local counts: { [string]: { [Player]: number } } = {}

local function ensureFolder(): Folder
	if folder then
		return folder
	end
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		local created = Instance.new("Folder")
		created.Name = "Remotes"
		created.Parent = ReplicatedStorage
		folder = created
	end
	return folder
end

function Remotes.get(name: string): Instance
	local event = events[name]
	if event then
		return event
	end
	local definition = RemoteSchema.get(name)
	assert(definition, string.format("unknown remote '%s'", name))
	-- На клиенте нельзя создавать свою папку Remotes: если он запросит remote
	-- раньше, чем сервер успеет её отреплицировать, локальная папка займёт имя
	-- и закроет настоящую (серверную) — клиент навсегда зависнет на WaitForChild.
	-- Клиент только ждёт папку и объект, созданные сервером.
	local root: Instance
	if RunService:IsServer() then
		root = ensureFolder()
	else
		root = ReplicatedStorage:WaitForChild("Remotes")
	end
	local instance = root:WaitForChild(name) :: Instance
	events[name] = instance
	return instance
end

function Remotes.onServer(name: string, handler: Handler)
	local definition = RemoteSchema.get(name)
	assert(definition, string.format("unknown remote '%s'", name))
	assert(handlers[name] == nil, string.format("handler for '%s' already registered", name))
	handlers[name] = handler
end

function Remotes.startServer()
	local root = ensureFolder()

	for name, definition in RemoteSchema.Definitions do
		local instance: Instance
		if definition.reliable then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = root
			instance = remote
		else
			local remote = Instance.new("UnreliableRemoteEvent")
			remote.Name = name
			remote.Parent = root
			instance = remote
		end

		events[name] = instance
		buckets[name] = {}
		counts[name] = {}

		local function onReceive(player: Player, payload: any)
			local valid, reason = definition.validate(payload)
			if not valid then
				local invalidCount = (counts[name][player] or 0) + 1
				counts[name][player] = invalidCount
				if invalidCount <= 3 then
					warn(string.format("[Remotes] %s rejected from %s: %s", name, player.Name, tostring(reason)))
				end
				return
			end

			local now = os.clock()
			local bucket = buckets[name][player]
			if not bucket then
				bucket = RateLimiter.new(now, definition.burst)
			end
			local allowed, updated = RateLimiter.tryConsume(bucket, now, definition.ratePerSecond, definition.burst)
			buckets[name][player] = updated
			if not allowed then
				return
			end

			local handler = handlers[name]
			if handler then
				handler(player, payload)
			end
		end

		if instance:IsA("RemoteEvent") or instance:IsA("UnreliableRemoteEvent") then
			local remote = instance :: any
			remote.OnServerEvent:Connect(onReceive)
		end
	end
end

function Remotes.clearPlayer(player: Player)
	for _, byPlayer in buckets do
		byPlayer[player] = nil
	end
	for _, byPlayer in counts do
		byPlayer[player] = nil
	end
end

Players.PlayerRemoving:Connect(Remotes.clearPlayer)

return Remotes
