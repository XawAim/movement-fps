--!strict
-- Серверный сандбокс-бой: FireRequest -> raycast -> урон -> ShotResult.
-- Патроны и перезарядка клиентские; сервер решает только попадание и урон.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Logger = require(Shared:WaitForChild("Logger"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Weapons = require(Shared:WaitForChild("Weapons"):WaitForChild("Definitions"))
local Feel = require(Shared:WaitForChild("Weapons"):WaitForChild("Feel"))
local Penetration = require(Shared:WaitForChild("Weapons"):WaitForChild("Penetration"))
local LagCompensation = require(script.Parent:WaitForChild("LagCompensation"))
local Ballistics = require(Shared:WaitForChild("Weapons"):WaitForChild("Ballistics"))

local CombatService = {}
local started = false

local lastShot: { [Player]: number } = {}
local shotStates: { [Player]: { bloom: number, lastTime: number } } = {}
local activeBullets: { any } = {}

local function sendResult(player: Player, payload: any)
	local result = {
		version = Contracts.VERSION,
		sequence = payload.sequence,
		hit = payload.hit,
		damage = payload.damage,
		hitPart = payload.hitPart,
		point = payload.point,
		distance = payload.distance,
		headshot = payload.headshot,
	}
	local remote = Remotes.get("ShotResult") :: any
	remote:FireClient(player, result)
end

local function sendDamage(
	player: Player,
	weapon: any,
	victim: Player,
	damage: number,
	headshot: boolean,
	hitPart: string,
	remainingHealth: number,
	point: Vector3
)
	local attackerRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local sourcePosition = if attackerRoot and attackerRoot:IsA("BasePart") then attackerRoot.Position else Vector3.zero
	Remotes.get("DamageEvent"):FireClient(victim, {
		version = Contracts.VERSION,
		eventId = string.format("%d-%d-%d", player.UserId, victim.UserId, os.clock() * 1000),
		serverTime = os.clock(),
		attackerUserId = player.UserId,
		victimUserId = victim.UserId,
		weaponId = weapon.id,
		amount = damage,
		hitPart = hitPart,
		headshot = headshot,
		point = { x = point.X, y = point.Y, z = point.Z },
		sourcePosition = { x = sourcePosition.X, y = sourcePosition.Y, z = sourcePosition.Z },
		remainingHealth = remainingHealth,
	})
end

local function downTarget(model: Model)
	if model:GetAttribute("TargetDown") == true then
		return
	end

	model:SetAttribute("TargetDown", true)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = 1
			descendant.CanCollide = false
			descendant.CanQuery = false
		end
	end

	local respawnSeconds = tonumber(model:GetAttribute("TargetRespawnSeconds")) or 3
	task.delay(respawnSeconds, function()
		if not model.Parent then
			return
		end
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Transparency = 0
				descendant.CanCollide = true
				descendant.CanQuery = true
			end
		end
		model:SetAttribute("TargetHealth", model:GetAttribute("TargetMaxHealth"))
		model:SetAttribute("TargetDown", false)
	end)
end

local function resolveBulletHit(bullet: any, hit: RaycastResult)
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	local hitHumanoid = model and model:FindFirstChildOfClass("Humanoid")
	local hitPartName = hit.Instance.Name
	local lowerPartName = string.lower(hitPartName)
	local headshot = hitPartName == "Head"
	local isLimb = string.find(lowerPartName, "arm", 1, true) ~= nil
		or string.find(lowerPartName, "hand", 1, true) ~= nil
		or string.find(lowerPartName, "leg", 1, true) ~= nil
		or string.find(lowerPartName, "foot", 1, true) ~= nil
	local multiplier = if headshot
		then bullet.weapon.headshotMultiplier
		elseif isLimb then bullet.feel.limbMultiplier
		else 1
	local damage = bullet.weapon.damage * multiplier * bullet.damageScale
	local victim = model and Players:GetPlayerFromCharacter(model)
	local distance = (hit.Position - bullet.origin).Magnitude

	local targetHealth = model and model:GetAttribute("TargetHealth")
	if targetHealth ~= nil then
		local health = tonumber(targetHealth) or 0
		local nextHealth = math.max(0, health - damage)
		model:SetAttribute("TargetHealth", nextHealth)
		if nextHealth <= 0 then
			damage = health
			downTarget(model)
		end
	elseif hitHumanoid and victim and victim ~= bullet.player and hitHumanoid.Health > 0 then
		hitHumanoid:TakeDamage(damage)
		sendDamage(
			bullet.player,
			bullet.weapon,
			victim,
			damage,
			headshot,
			hitPartName,
			hitHumanoid.Health,
			hit.Position
		)
	else
		damage = 0
	end

	bullet.active = false
	sendResult(bullet.player, {
		sequence = bullet.payload.sequence,
		hit = true,
		damage = damage,
		hitPart = hitPartName,
		point = { x = hit.Position.X, y = hit.Position.Y, z = hit.Position.Z },
		distance = distance,
		headshot = headshot,
	})
end

local function stepBullets(dt: number)
	for index = #activeBullets, 1, -1 do
		local bullet = activeBullets[index]
		if not bullet.active then
			table.remove(activeBullets, index)
			continue
		end

		bullet.life += dt
		local remaining = dt
		while remaining > 0 and bullet.active do
			local step = math.min(remaining, Ballistics.Step)
			remaining -= step
			bullet.velocity += Vector3.new(0, -Ballistics.Gravity * step, 0)
			local move = bullet.velocity * step
			local result = Workspace:Raycast(bullet.position, move, bullet.params)
			if result then
				local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
				if hitModel and Players:GetPlayerFromCharacter(hitModel) then
					-- Для живых игроков перепроверяем сегмент на их позициях
					-- в момент, который видел стрелок.
					local restore = LagCompensation.rewind(bullet.player)
					if restore then
						local rewound = Workspace:Raycast(bullet.position, move, bullet.params)
						restore()
						if rewound then
							result = rewound
						end
					end
				end
				local part = result.Instance
				local penetrable = part:GetAttribute("Penetrable") == true
				local depth = tonumber(part:GetAttribute("PenetrationDepth")) or 0
				if
					penetrable
					and bullet.penetrations < bullet.maxWalls
					and depth > 0
					and depth <= bullet.remainingDepth
				then
					bullet.penetrations += 1
					bullet.remainingDepth -= depth
					bullet.damageScale *= bullet.damageMultiplier
					bullet.position = result.Position + bullet.velocity.Unit * (depth + 0.05)
					bullet.traveled += result.Distance + depth + 0.05
				else
					resolveBulletHit(bullet, result)
				end
			else
				bullet.position += move
				bullet.traveled += move.Magnitude
			end

			if bullet.traveled >= bullet.range or bullet.life >= Ballistics.MaxLifetime then
				bullet.active = false
				sendResult(bullet.player, {
					sequence = bullet.payload.sequence,
					hit = false,
					damage = 0,
					headshot = false,
				})
			end
		end

		if not bullet.active then
			table.remove(activeBullets, index)
		end
	end
end

local function onFireRequest(player: Player, payload: any)
	local weapon = Weapons[payload.weaponId]
	if not weapon then
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	local interval = 60 / weapon.rpm
	local previous = lastShot[player]
	if previous and now - previous < interval - 0.005 then
		return
	end
	lastShot[player] = now

	local origin = Vector3.new(payload.origin.x, payload.origin.y, payload.origin.z)
	local aimDirection = Vector3.new(payload.direction.x, payload.direction.y, payload.direction.z)
	local reference = root.Position + Vector3.new(0, 1.5, 0)
	if (origin - reference).Magnitude > 10 then
		Logger.warn("CombatService", string.format("%s fire origin rejected", player.Name))
		return
	end

	local feel = Feel[weapon.id]
	if not feel then
		return
	end

	local shotState = shotStates[player]
	if not shotState then
		shotState = { bloom = 0, lastTime = now }
	end
	if now - shotState.lastTime > feel.bloomReset then
		shotState.bloom = 0
	end
	shotState.lastTime = now

	local ads = payload.ads == true
	local adsBlend = math.clamp(tonumber(payload.adsBlend) or 0, 0, 1)
	local landingPenalty = math.clamp(tonumber(payload.landingPenalty) or 0, 0, 1)
	local airborne = payload.airborne == true
	local stanceScale = if payload.prone == true
		then feel.proneSpreadMultiplier
		elseif payload.crouching == true then feel.crouchSpreadMultiplier
		else 1
	local speed = if root and root:IsA("BasePart")
		then Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
		else 0
	local moving = speed > 2

	local function scatter(spread: number): Vector3
		local rng = Random.new(payload.sequence * 7919 + player.UserId)
		local right = aimDirection:Cross(Vector3.yAxis)
		if right.Magnitude < 1e-4 then
			right = aimDirection:Cross(Vector3.xAxis)
		end
		right = right.Unit
		local up = right:Cross(aimDirection).Unit
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = spread * math.sqrt(rng:NextNumber(0, 1))
		return (aimDirection + right * math.cos(angle) * radius + up * math.sin(angle) * radius).Unit
	end

	local direction = aimDirection
	local baseSpread = math.rad(weapon.spreadDeg) * stanceScale
	if ads then
		-- Вскидка не даёт лазер сразу: точность растёт вместе с adsBlend.
		shotState.bloom = 0
		local spread = baseSpread * feel.adsIncompleteSpreadMultiplier * (1 - adsBlend)
		if moving then
			spread = math.max(spread, baseSpread * feel.adsMovingSpreadMultiplier)
		end
		if landingPenalty > 0 then
			spread = math.max(spread, baseSpread * feel.landingSpreadMultiplier * landingPenalty)
		end
		if airborne then
			spread = math.max(spread, baseSpread * feel.airSpreadMultiplier)
		end
		if spread > 1e-5 then
			direction = scatter(spread)
		end
	else
		if moving then
			baseSpread *= feel.hipMovingSpreadMultiplier
		end
		if landingPenalty > 0 then
			baseSpread = math.max(baseSpread, baseSpread * feel.landingSpreadMultiplier * landingPenalty)
		end
		if airborne then
			baseSpread *= feel.airSpreadMultiplier
		end
		local maxBloom = feel.maxBloom * stanceScale
		local spread = baseSpread + math.min(maxBloom, shotState.bloom * stanceScale)
		direction = scatter(spread)
		shotState.bloom = math.min(feel.maxBloom, shotState.bloom + feel.bloomPerShot)
	end

	shotStates[player] = shotState

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local penetration = Penetration[weapon.id] or {
		maxDepth = 0,
		maxWalls = 0,
		damageMultiplier = 1,
	}
	local bulletSpeed = Ballistics.bulletSpeedStuds(weapon)
	Remotes.get("ShotTrace"):FireClient(player, {
		origin = { x = origin.X, y = origin.Y, z = origin.Z },
		direction = { x = direction.X, y = direction.Y, z = direction.Z },
		speed = bulletSpeed,
	})

	local function makeBullet()
		return {
			player = player,
			weapon = weapon,
			feel = feel,
			payload = payload,
			origin = origin,
			position = origin,
			velocity = direction * bulletSpeed,
			traveled = 0,
			life = 0,
			range = weapon.rangeStuds,
			remainingDepth = penetration.maxDepth,
			maxWalls = penetration.maxWalls,
			damageMultiplier = penetration.damageMultiplier,
			damageScale = 1,
			penetrations = 0,
			params = params,
			active = true,
		}
	end

	-- Ближняя зона: мгновенный hitscan, как в BO6.
	local hitscanRange = tonumber(Ballistics.HitscanRange[weapon.id]) or 0
	if hitscanRange > 0 then
		local restore = LagCompensation.rewind(player)
		local result = Workspace:Raycast(origin, direction * math.min(hitscanRange, weapon.rangeStuds), params)
		if restore then
			restore()
		end
		if result then
			local part = result.Instance
			local penetrable = part:GetAttribute("Penetrable") == true
			if not penetrable then
				local bullet = makeBullet()
				bullet.damageScale = 1
				resolveBulletHit(bullet, result)
				return
			end
		end
	end

	table.insert(activeBullets, makeBullet())
end

function CombatService.start()
	if started then
		return
	end
	started = true

	Remotes.onServer("FireRequest", onFireRequest)
	LagCompensation.start()
	RunService.Heartbeat:Connect(stepBullets)
	Players.RespawnTime = Config.Match.RespawnSeconds

	local function applyPlayerHealth(character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.MaxHealth = Config.Match.PlayerHealth
			humanoid.Health = Config.Match.PlayerHealth
		end
	end

	local function watchPlayer(player: Player)
		player.CharacterAdded:Connect(applyPlayerHealth)
		if player.Character then
			applyPlayerHealth(player.Character)
		end
	end

	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastShot[player] = nil
		shotStates[player] = nil
		LagCompensation.clearPlayer(player)
	end)

	Logger.info("CombatService", "sandbox combat started")
end

return CombatService
