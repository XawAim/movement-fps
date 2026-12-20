--!strict
-- Лоадауты: 10 сборок на игрока, активная сборка, правка и выбор.
-- Сервер — источник истины: клиент присылает пожелание, сервер проверяет его
-- по каталогу и возвращает игроку актуальное состояние (LoadoutState).
-- Хранение пока в памяти сервера (живёт до выхода игрока).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared:WaitForChild("Contracts"))
local Logger = require(Shared:WaitForChild("Logger"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local LoadoutFolder = Shared:WaitForChild("Loadout")
local Loadouts = require(LoadoutFolder:WaitForChild("Loadouts"))
local Catalog = require(LoadoutFolder:WaitForChild("Catalog"))

export type Profile = {
	activeIndex: number,
	loadouts: { Loadouts.Loadout },
}

local LoadoutService = {}
local started = false
local profiles: { [Player]: Profile } = {}

local function newProfile(): Profile
	return {
		activeIndex = 1,
		loadouts = Loadouts.defaults(Catalog, Loadouts.MAX_LOADOUTS, Contracts.VERSION),
	}
end

local function profileOf(player: Player): Profile
	local profile = profiles[player]
	if not profile then
		profile = newProfile()
		profiles[player] = profile
	end
	return profile
end

local function snapshot(profile: Profile): any
	local loadouts = {}
	for index, loadout in profile.loadouts do
		loadouts[index] = Loadouts.clone(loadout)
	end
	return {
		version = Contracts.VERSION,
		activeIndex = profile.activeIndex,
		maxLoadouts = Loadouts.MAX_LOADOUTS,
		maxAttachments = Loadouts.MAX_ATTACHMENTS,
		maxPerks = Loadouts.MAX_PERKS,
		loadouts = loadouts,
	}
end

local function sendState(player: Player)
	local remote = Remotes.get("LoadoutState") :: any
	remote:FireClient(player, snapshot(profileOf(player)))
end

local function validIndex(index: any): boolean
	return type(index) == "number" and index % 1 == 0 and index >= 1 and index <= Loadouts.MAX_LOADOUTS
end

local function onSet(player: Player, payload: any)
	local profile = profileOf(player)

	if payload.action == "request" then
		sendState(player)
		return
	end

	if not validIndex(payload.index) then
		return
	end

	if payload.action == "select" then
		if profile.activeIndex ~= payload.index then
			profile.activeIndex = payload.index
			Logger.info("LoadoutService", string.format("%s selected loadout %d", player.Name, payload.index))
		end
		sendState(player)
		return
	end

	if payload.action == "update" then
		local ok, reason = Loadouts.validate(payload.loadout, Catalog)
		if not ok then
			Logger.warn(
				"LoadoutService",
				string.format("%s loadout %d rejected: %s", player.Name, payload.index, tostring(reason))
			)
			-- Возвращаем клиенту правду, чтобы меню не показывало отклонённое.
			sendState(player)
			return
		end

		profile.loadouts[payload.index] = Loadouts.clone(payload.loadout)
		sendState(player)
	end
end

local function onPlayerAdded(player: Player)
	profileOf(player)
	-- Первый кадр клиент может не успеть подписаться; клиент также шлёт request.
	task.delay(1, function()
		if player.Parent == Players then
			sendState(player)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	profiles[player] = nil
end

function LoadoutService.start()
	if started then
		return
	end
	started = true

	Remotes.onServer("LoadoutSet", onSet)

	for _, player in Players:GetPlayers() do
		profileOf(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	Logger.info(
		"LoadoutService",
		string.format("ready, %d loadouts, %d attachment slots", Loadouts.MAX_LOADOUTS, Loadouts.MAX_ATTACHMENTS)
	)
end

function LoadoutService.getActiveLoadout(player: Player): Loadouts.Loadout
	local profile = profileOf(player)
	return profile.loadouts[profile.activeIndex]
end

function LoadoutService.isWeaponAllowed(player: Player, weaponId: string): boolean
	return Loadouts.isWeaponAllowed(LoadoutService.getActiveLoadout(player), weaponId)
end

function LoadoutService.getSnapshot(player: Player): any
	return snapshot(profileOf(player))
end

return LoadoutService
