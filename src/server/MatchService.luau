--!strict
-- TDM: лобби, выбор команды, спавны, таймер, счёт, статистика и kill feed.
-- Сервер — источник истины; клиенты получают MatchState, Roster и KillFeed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Logger = require(Shared:WaitForChild("Logger"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local MatchLogic = require(Shared:WaitForChild("Match"):WaitForChild("MatchLogic"))
local MapCatalog = require(Shared:WaitForChild("MapCatalog"))
local MovementGuard = require(script.Parent:WaitForChild("MovementGuard"))

type Side = "A" | "B"
type Stat = { kills: number, deaths: number }

local MatchService = {}
local started = false

local teamA: Team
local teamB: Team
local spawnA: SpawnLocation
local spawnB: SpawnLocation
local spawnFolder: Folder

local state: MatchLogic.State = MatchLogic.new(1, Config.Match.DurationSeconds, Config.Match.ScoreLimit)
local activeMapId: string = Config.Match.MapId
local nextMatchNumber = 2
local endToken = 0
local broadcastAccumulator = 0
local lobbyRemaining = Config.Match.LobbySeconds
local endRemaining = 0
local emptySince = 0
local stats: { [Player]: Stat } = {}
local protectedUntil: { [Player]: number } = {}
local botCounts: { A: number, B: number } = { A = 0, B = 0 }

local function sideOf(player: Player): Side?
	if player.Team == teamA then
		return "A"
	end
	if player.Team == teamB then
		return "B"
	end
	return nil
end

local function teamOfSide(side: string): Team?
	if side == "A" then
		return teamA
	end
	if side == "B" then
		return teamB
	end
	return nil
end

local function spawnFor(player: Player): SpawnLocation?
	if player.Team == teamA then
		return spawnA
	end
	if player.Team == teamB then
		return spawnB
	end
	return nil
end

local function statFor(player: Player): Stat
	local stat = stats[player]
	if not stat then
		stat = { kills = 0, deaths = 0 }
		stats[player] = stat
	end
	return stat
end

local function clearSpawnProtection(player: Player)
	protectedUntil[player] = nil
	local character = player.Character
	local forcefield = character and character:FindFirstChild("SpawnProtection")
	if forcefield then
		forcefield:Destroy()
	end
end

local function grantSpawnProtection(player: Player)
	local character = player.Character
	if not character then
		return
	end

	local seconds = Config.Match.SpawnProtectionSeconds
	protectedUntil[player] = os.clock() + seconds
	local existing = character:FindFirstChild("SpawnProtection")
	if existing then
		existing:Destroy()
	end

	local forcefield = Instance.new("ForceField")
	forcefield.Name = "SpawnProtection"
	forcefield.Visible = true
	forcefield.Parent = character
	task.delay(seconds, function()
		if forcefield.Parent then
			forcefield:Destroy()
		end
	end)
end

local function sendTeleportCorrection(player: Player, position: Vector3)
	local remote = Remotes.get("MovementCorrection") :: any
	remote:FireClient(player, {
		version = Contracts.VERSION,
		sequence = math.floor(os.clock() * 1000),
		position = { x = position.X, y = position.Y, z = position.Z },
		hard = true,
		reason = "teleport",
	})
end

local function moveCharacter(player: Player, target: CFrame)
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end

	MovementGuard.resetPlayer(player, 1.5)
	character:PivotTo(target)
	-- Серверный PivotTo не гарантирует, что клиент с network ownership
	-- примет позицию. Дублируем жёсткой коррекцией, иначе античит
	-- возвращает игрока на старую точку.
	sendTeleportCorrection(player, target.Position)
	grantSpawnProtection(player)
end

local function teleportToSpawn(player: Player)
	local spawn = spawnFor(player)
	if not spawn then
		return
	end
	moveCharacter(player, spawn.CFrame + Vector3.new(0, 3, 0))
end

local function matchSnapshot(): { [string]: any }
	return MatchLogic.toContract(state, Contracts.VERSION)
end

local function playerEntries(team: Team): { { [string]: any } }
	local entries = {}
	for _, player in team:GetPlayers() do
		local stat = statFor(player)
		table.insert(entries, {
			userId = player.UserId,
			name = player.Name,
			kills = stat.kills,
			deaths = stat.deaths,
		})
	end
	table.sort(entries, function(a, b)
		if a.kills == b.kills then
			return a.name < b.name
		end
		return a.kills > b.kills
	end)
	return entries
end

local function rosterSnapshot(): { [string]: any }
	return {
		version = Contracts.VERSION,
		phase = state.phase,
		lobbyTimeRemaining = math.max(lobbyRemaining, 0),
		endTimeRemaining = math.max(endRemaining, 0),
		teams = {
			A = { name = teamA.Name, players = playerEntries(teamA), botCount = botCounts.A },
			B = { name = teamB.Name, players = playerEntries(teamB), botCount = botCounts.B },
		},
	}
end

local function broadcast()
	local matchRemote = Remotes.get("MatchState") :: any
	matchRemote:FireAllClients(matchSnapshot())
	local rosterRemote = Remotes.get("Roster") :: any
	rosterRemote:FireAllClients(rosterSnapshot())
end

local function pushKillFeed(
	killer: Player,
	victimName: string,
	victimTeam: string?,
	weaponId: string,
	headshot: boolean,
	target: boolean
)
	local remote = Remotes.get("KillFeed") :: any
	remote:FireAllClients({
		version = Contracts.VERSION,
		killerName = killer.Name,
		killerUserId = killer.UserId,
		killerTeam = sideOf(killer),
		victimName = victimName,
		victimTeam = victimTeam,
		weaponId = weaponId,
		headshot = headshot,
		target = target,
	})
end

local function onMatchEnded()
	endRemaining = Config.Match.EndDelaySeconds
	emptySince = 0
	broadcast()
	endToken += 1
	local token = endToken

	task.delay(Config.Match.EndDelaySeconds, function()
		if token ~= endToken then
			return
		end
		state = MatchLogic.new(nextMatchNumber, Config.Match.DurationSeconds, Config.Match.ScoreLimit)
		nextMatchNumber += 1
		lobbyRemaining = Config.Match.LobbySeconds
		endRemaining = 0
		emptySince = 0
		broadcast()
	end)
end

local function ensureTeam(name: string, color: BrickColor): Team
	local existing = Teams:FindFirstChild(name)
	local team: Team
	if existing and existing:IsA("Team") then
		team = existing
	else
		team = Instance.new("Team")
		team.Name = name
		team.Parent = Teams
	end
	team.TeamColor = color
	team.AutoAssignable = false
	return team
end

local function ensureSpawn(
	name: string,
	point: { x: number, y: number, z: number },
	color: BrickColor,
	lookAt: Vector3
): SpawnLocation
	local existing = spawnFolder:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = name
	spawn.Size = Vector3.new(14, 0.2, 14)
	spawn.CFrame = CFrame.lookAt(Vector3.new(point.x, point.y, point.z), lookAt)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Transparency = 0.35
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.BottomSurface = Enum.SurfaceType.Smooth
	spawn.Neutral = false
	spawn.AllowTeamChangeOnTouch = false
	spawn.TeamColor = color
	spawn.Duration = 0
	spawn.Enabled = true
	spawn.Parent = spawnFolder
	return spawn
end

-- Применяет карту: пересоздаёт TDM-спавны и при необходимости переносит игроков.
local function applyMap(mapId: string, teleportPlayers: boolean): boolean
	local map = MapCatalog.get(mapId)
	if not map then
		warn(string.format("[MatchService] unknown map '%s'", mapId))
		return false
	end
	local ok, err = Contracts.MapMetadata.validate(map)
	if not ok then
		warn(string.format("[MatchService] invalid map '%s': %s", mapId, tostring(err)))
		return false
	end

	local centerX = (map.bounds.min.x + map.bounds.max.x) * 0.5
	local centerZ = (map.bounds.min.z + map.bounds.max.z) * 0.5
	local function teamSpawn(team: string)
		for _, entry in map.spawns do
			if entry.team == team then
				return entry.point
			end
		end
		error(string.format("[MatchService] map '%s' has no spawn for team %s", mapId, team))
	end

	local pointA = teamSpawn("A")
	local pointB = teamSpawn("B")
	spawnA = ensureSpawn("SpawnALPHA", pointA, teamA.TeamColor, Vector3.new(centerX, pointA.y, centerZ))
	spawnB = ensureSpawn("SpawnBRAVO", pointB, teamB.TeamColor, Vector3.new(centerX, pointB.y, centerZ))
	activeMapId = map.id
	Workspace:SetAttribute("TdmMapId", map.id)

	if teleportPlayers then
		for _, player in Players:GetPlayers() do
			if sideOf(player) then
				player.RespawnLocation = spawnFor(player)
				teleportToSpawn(player)
			end
		end
	end

	Logger.info("MatchService", string.format("map: %s (%s)", map.id, tostring(map.displayName or map.id)))
	return true
end

local function assignTeam(player: Player)
	if player.Team == teamA or player.Team == teamB then
		return
	end

	local countA = #(teamA:GetPlayers())
	local countB = #(teamB:GetPlayers())
	local team: Team
	if countA < Config.Match.TeamSize and countA <= countB then
		team = teamA
	elseif countB < Config.Match.TeamSize then
		team = teamB
	else
		team = if countA <= countB then teamA else teamB
	end
	player.Team = team
	player.RespawnLocation = spawnFor(player)
end

local function onPlayerDied(player: Player)
	clearSpawnProtection(player)
	local stat = stats[player]
	if not stat then
		return
	end
	stat.deaths += 1
	broadcast()
end

local function applyTeamHighlight(player: Player, character: Model)
	local team = player.Team
	if team ~= teamA and team ~= teamB then
		return
	end

	local highlight = character:FindFirstChild("TDMTeamHighlight")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "TDMTeamHighlight"
		highlight.FillTransparency = 0.72
		highlight.OutlineTransparency = 0.25
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = character
	end

	highlight.FillColor = team.TeamColor.Color
	highlight.OutlineColor = team.TeamColor.Color
end

local function onCharacterAdded(player: Player, character: Model)
	MovementGuard.resetPlayer(player)
	local spawn = spawnFor(player)
	if spawn then
		player.RespawnLocation = spawn
		task.defer(function()
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - spawn.Position).Magnitude > 40 then
				moveCharacter(player, spawn.CFrame + Vector3.new(0, 3, 0))
			end
		end)
	end

	applyTeamHighlight(player, character)
	if spawn then
		grantSpawnProtection(player)
	end

	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			onPlayerDied(player)
		end)
	end
end

local function onPlayerAdded(player: Player)
	statFor(player)
	if state.phase ~= "waiting" then
		assignTeam(player)
		if player.Character then
			onCharacterAdded(player, player.Character)
		end
	end
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	broadcast()
end

local function onPlayerRemoving(player: Player)
	stats[player] = nil
	protectedUntil[player] = nil
	broadcast()
end

local function sideCount(side: Side): number
	local team = teamOfSide(side)
	return (if team then #team:GetPlayers() else 0) + botCounts[side]
end

local function lobbyReady(): boolean
	local countA = sideCount("A")
	local countB = sideCount("B")
	return countA >= 1 and countB >= 1 and countA + countB >= Config.Match.MinPlayersToStart
end

local function resetStats()
	for player in stats do
		stats[player] = { kills = 0, deaths = 0 }
	end
end

local function startMatch()
	resetStats()
	state = MatchLogic.start(state)
	lobbyRemaining = Config.Match.LobbySeconds
	endRemaining = 0
	emptySince = 0
	for _, player in Players:GetPlayers() do
		if not sideOf(player) then
			assignTeam(player)
		end
		if sideOf(player) then
			player.RespawnLocation = spawnFor(player)
			teleportToSpawn(player)
			if player.Character then
				applyTeamHighlight(player, player.Character)
			end
		end
	end
	broadcast()
	Logger.info("MatchService", string.format("match %s started", state.matchId))
end

-- Dev-каталог: переключение карты без перезапуска сервера.
local function onMapSelect(player: Player, payload: any)
	if not Config.ShowDevTools then
		return
	end
	local mapId = payload.mapId
	if type(mapId) ~= "string" or mapId == "" then
		return
	end

	if mapId == activeMapId then
		if sideOf(player) then
			teleportToSpawn(player)
		elseif spawnA then
			moveCharacter(player, spawnA.CFrame + Vector3.new(0, 3, 0))
		end
		return
	end

	if not applyMap(mapId, true) then
		return
	end

	-- Игрок без команды тоже должен увидеть выбранную карту.
	if not sideOf(player) and spawnA then
		moveCharacter(player, spawnA.CFrame + Vector3.new(0, 3, 0))
	end
	Logger.info("MatchService", string.format("%s selected map %s", player.Name, mapId))
end

local function onTeamChoice(player: Player, payload: any)
	if state.phase ~= "waiting" then
		return
	end

	local target = teamOfSide(payload.team)
	if not target or player.Team == target then
		return
	end
	if #(target:GetPlayers()) >= Config.Match.TeamSize then
		return
	end

	player.Team = target
	player.RespawnLocation = spawnFor(player)
	teleportToSpawn(player)
	if player.Character then
		applyTeamHighlight(player, player.Character)
	end
	broadcast()
end

function MatchService.start()
	if started then
		return
	end
	started = true

	teamA = ensureTeam("ALPHA", BrickColor.new("Bright red"))
	teamB = ensureTeam("BRAVO", BrickColor.new("Bright blue"))

	local existingFolder = Workspace:FindFirstChild("TDM")
	if existingFolder then
		existingFolder:Destroy()
	end
	spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "TDM"
	spawnFolder.Parent = Workspace

	local mapOk = applyMap(Config.Match.MapId, false)
	assert(mapOk, string.format("[MatchService] could not load map '%s'", Config.Match.MapId))

	Remotes.onServer("TeamChoice", onTeamChoice)
	Remotes.onServer("MapSelect", onMapSelect)

	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	RunService.Heartbeat:Connect(function(dt: number)
		if state.phase == "waiting" then
			if lobbyReady() then
				lobbyRemaining = math.max(lobbyRemaining - dt, 0)
				if lobbyRemaining <= 0 then
					startMatch()
				end
			else
				lobbyRemaining = Config.Match.LobbySeconds
			end
		elseif state.phase == "active" then
			local ended
			state, ended = MatchLogic.tick(state, dt)
			if ended then
				onMatchEnded()
			else
				local countA = sideCount("A")
				local countB = sideCount("B")
				if countA == 0 or countB == 0 then
					if emptySince == 0 then
						emptySince = os.clock()
					end
					if os.clock() - emptySince >= Config.Match.ForfeitSeconds then
						local winner: Side? = if countA > countB then "A" elseif countB > countA then "B" else nil
						state = MatchLogic.finish(state, winner)
						onMatchEnded()
					end
				else
					emptySince = 0
				end
			end
		elseif state.phase == "ended" then
			endRemaining = math.max(endRemaining - dt, 0)
		end

		broadcastAccumulator += dt
		if broadcastAccumulator >= 0.25 then
			broadcastAccumulator = 0
			broadcast()
		end
	end)

	broadcast()
	Logger.info("MatchService", "TDM started")
end

function MatchService.isFriendly(first: Player, second: Player): boolean
	local team = first.Team
	return team ~= nil and team == second.Team
end

function MatchService.registerKill(killer: Player, victim: Player, weaponId: string, headshot: boolean)
	if not started or state.phase ~= "active" or killer == victim then
		return
	end

	local killerSide = sideOf(killer)
	local victimSide = sideOf(victim)
	if not killerSide or not victimSide or killerSide == victimSide then
		return
	end

	local killerStat = statFor(killer)
	killerStat.kills += 1
	pushKillFeed(killer, victim.Name, victimSide, weaponId, headshot, false)

	local ended
	state, ended = MatchLogic.addScore(state, killerSide, 1)
	Logger.info(
		"MatchService",
		string.format(
			"%s killed %s (%s%s) — %d:%d",
			killer.Name,
			victim.Name,
			weaponId,
			if headshot then " headshot" else "",
			state.scoreA,
			state.scoreB
		)
	)
	if ended then
		onMatchEnded()
	else
		broadcast()
	end
end

-- Убийство тестовой мишени: счёт не меняется, но kill feed нужен для проверки.
function MatchService.registerTargetKill(player: Player, targetName: string, weaponId: string, headshot: boolean)
	if not started then
		return
	end
	pushKillFeed(player, targetName, nil, weaponId, headshot, true)
end

-- Убийство бота-болванчика: идёт в счёт и личную статистику, как обычный
-- фраг, но без записи в Roster (боты не являются Player).
function MatchService.registerBotKill(
	killer: Player,
	botName: string,
	botSide: string?,
	weaponId: string,
	headshot: boolean
)
	if not started or state.phase ~= "active" then
		return
	end
	local killerSide = sideOf(killer)
	if not killerSide or botSide == killerSide then
		return
	end

	local killerStat = statFor(killer)
	killerStat.kills += 1
	pushKillFeed(killer, botName, botSide, weaponId, headshot, false)

	local ended
	state, ended = MatchLogic.addScore(state, killerSide, 1)
	Logger.info(
		"MatchService",
		string.format(
			"%s killed bot %s (%s%s) — %d:%d",
			killer.Name,
			botName,
			weaponId,
			if headshot then " headshot" else "",
			state.scoreA,
			state.scoreB
		)
	)
	if ended then
		onMatchEnded()
	else
		broadcast()
	end
end

-- BotService сообщает, сколько ботов сейчас в команде, чтобы лобби и
-- форфейт считали их наравне с игроками.
function MatchService.setBotCount(side: string, count: number)
	if side ~= "A" and side ~= "B" then
		return
	end
	botCounts[side] = math.max(0, math.floor(count))
end

function MatchService.isSpawnProtected(player: Player): boolean
	local untilTime = protectedUntil[player]
	return untilTime ~= nil and os.clock() < untilTime
end

-- Классика: защита спавна снимается, как только игрок стреляет.
function MatchService.onPlayerFired(player: Player)
	clearSpawnProtection(player)
end

function MatchService.getState(): MatchLogic.State
	return state
end

return MatchService
