--!strict
-- Клиентское состояние лоадаутов: держит последний LoadoutState с сервера,
-- отправляет запросы и оповещает подписчиков (меню, оружие в руках).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Loadouts = require(Shared:WaitForChild("Loadout"):WaitForChild("Loadouts"))

local LoadoutClient = {}
local started = false
local state: any = nil
local listeners: { (any) -> () } = {}

local function notify()
	for _, listener in listeners do
		listener(state)
	end
end

function LoadoutClient.start()
	if started then
		return
	end
	started = true

	local stateRemote = Remotes.get("LoadoutState") :: any
	stateRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or payload.version ~= Contracts.VERSION then
			return
		end
		state = payload
		notify()
	end)

	LoadoutClient.request()
end

function LoadoutClient.request()
	local setRemote = Remotes.get("LoadoutSet") :: any
	setRemote:FireServer({ version = Contracts.VERSION, action = "request" })
end

function LoadoutClient.getState(): any
	return state
end

function LoadoutClient.getActiveIndex(): number
	if state then
		return state.activeIndex
	end
	return 1
end

function LoadoutClient.getActive(): Loadouts.Loadout?
	if state and state.loadouts then
		local loadout = state.loadouts[state.activeIndex]
		if loadout then
			return loadout
		end
	end
	return nil
end

function LoadoutClient.select(index: number)
	local setRemote = Remotes.get("LoadoutSet") :: any
	setRemote:FireServer({ version = Contracts.VERSION, action = "select", index = index })
end

function LoadoutClient.update(index: number, loadout: Loadouts.Loadout)
	local setRemote = Remotes.get("LoadoutSet") :: any
	setRemote:FireServer({
		version = Contracts.VERSION,
		action = "update",
		index = index,
		loadout = Loadouts.clone(loadout),
	})
end

-- Подписка на обновления состояния. Возвращает функцию отписки.
function LoadoutClient.subscribe(listener: (any) -> ()): () -> ()
	table.insert(listeners, listener)
	return function()
		local index = table.find(listeners, listener)
		if index then
			table.remove(listeners, index)
		end
	end
end

return LoadoutClient
