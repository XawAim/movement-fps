--!strict
-- Клиентская отправка MovementSnapshot и приём коррекций.
-- Снапшоты — 20 Гц по unreliable-каналу; коррекции — reliable.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Controller = require(script.Parent:WaitForChild("Controller"))

local MovementReplication = {}
local started = false
local sequence = 0

function MovementReplication.start()
	if started then
		return
	end
	started = true

	local snapshotRemote = Remotes.get("MovementSnapshot") :: any
	local correctionRemote = Remotes.get("MovementCorrection") :: any

	correctionRemote.OnClientEvent:Connect(function(payload: any)
		Controller.applyCorrection(payload)
	end)

	local interval = 1 / Config.Network.SnapshotHz
	local accumulator = 0

	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator < interval then
			return
		end

		-- Не копим очередь после лага: отправляем один свежий снапшот.
		accumulator = math.min(accumulator - interval, interval)

		local snapshot = Controller.getReplicationSnapshot()
		if not snapshot then
			return
		end

		sequence += 1
		snapshot.version = Contracts.VERSION
		snapshot.sequence = sequence
		snapshot.tick = math.floor(os.clock() * 1000)

		snapshotRemote:FireServer(snapshot)
	end)
end

return MovementReplication
