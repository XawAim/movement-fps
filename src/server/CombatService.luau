--!strict
-- Серверный сандбокс-бой: FireRequest -> raycast -> урон -> ShotResult.
-- Патроны и перезарядка клиентские; сервер решает только попадание и урон.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Logger = require(Shared:WaitForChild("Logger"))
local MeshRuntime = require(Shared:WaitForChild("MeshRuntime"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Weapons = require(Shared:WaitForChild("Weapons"):WaitForChild("Definitions"))
local Feel = require(Shared:WaitForChild("Weapons"):WaitForChild("Feel"))
local Penetration = require(Shared:WaitForChild("Weapons"):WaitForChild("Penetration"))
local HitZones = require(Shared:WaitForChild("Weapons"):WaitForChild("HitZones"))
local LagCompensation = require(script.Parent:WaitForChild("LagCompensation"))
local MatchService = require(script.Parent:WaitForChild("MatchService"))
local LoadoutService = require(script.Parent:WaitForChild("LoadoutService"))
local Ballistics = require(Shared:WaitForChild("Weapons"):WaitForChild("Ballistics"))
local ThrowingKnifeConfig = require(Shared:WaitForChild("Weapons"):WaitForChild("ThrowingKnifeConfig"))

local CombatService = {}
local started = false

local lastShot: { [Player]: number } = {}
local shotStates: { [Player]: { bloom: number, lastTime: number } } = {}
local activeBullets: { any } = {}
local lastDamageAt: { [Player]: number } = {}
local lastHealth: { [Player]: number } = {}
local stimCharges: { [Player]: number } = {}
local stimUsing: { [Player]: boolean } = {}
local knifeCharges: { [Player]: number } = {}
local knifeCooldownUntil: { [Player]: number } = {}
local activeKnives: { any } = {}

-- Патроны: сервер — источник истины. Ключ — weaponId, значение — запас и
-- состояние перезарядки. Клиент не списывает патроны сам.
type AmmoEntry = {
	magazine: number,
	reserve: number,
	reloading: boolean,
	token: number,
	reloadDuration: number,
}
local ammoStates: { [Player]: { [string]: AmmoEntry } } = {}

local function sendAmmoState(player: Player, weaponId: string, ammo: AmmoEntry)
	local remote = Remotes.get("AmmoState") :: any
	remote:FireClient(player, {
		version = Contracts.VERSION,
		weaponId = weaponId,
		magazine = ammo.magazine,
		reserve = ammo.reserve,
		reloading = ammo.reloading,
		reloadDuration = ammo.reloadDuration,
	})
end

local function ammoEntryOf(player: Player, weaponId: string): AmmoEntry?
	local weapon = Weapons[weaponId]
	if not weapon then
		return nil
	end
	local byWeapon = ammoStates[player]
	if not byWeapon then
		byWeapon = {}
		ammoStates[player] = byWeapon
	end
	local ammo = byWeapon[weaponId]
	if not ammo then
		ammo = {
			magazine = weapon.magazine,
			reserve = weapon.reserve,
			reloading = false,
			token = 0,
			reloadDuration = 0,
		}
		byWeapon[weaponId] = ammo
	end
	return ammo
end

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
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	local rootWasAnchored = root and root:IsA("BasePart") and root.Anchored or false
	if root and root:IsA("BasePart") then
		root.Anchored = true
	end
	local saved: { [BasePart]: { transparency: number, canCollide: boolean, canQuery: boolean } } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			saved[descendant] = {
				transparency = descendant.Transparency,
				canCollide = descendant.CanCollide,
				canQuery = descendant.CanQuery,
			}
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
		for part, props in saved do
			if part.Parent then
				part.Transparency = props.transparency
				part.CanCollide = props.canCollide
				part.CanQuery = props.canQuery
			end
		end
		if root and root.Parent and root:IsA("BasePart") then
			root.Anchored = rootWasAnchored
		end
		model:SetAttribute("TargetHealth", model:GetAttribute("TargetMaxHealth"))
		model:SetAttribute("TargetDown", false)
	end)
end

local function resolveBulletHit(bullet: any, hit: RaycastResult)
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	local hitHumanoid = model and model:FindFirstChildOfClass("Humanoid")
	local hitPartName = hit.Instance.Name
	local zone = HitZones.namedZone(hitPartName)
	if not zone then
		-- Кастомный визуал игрока (Body/Cap/Headset) не хранит имена зон
		-- R15, поэтому зону ищем по ближайшей части реального рига.
		local bestDistance = math.huge
		zone = "upperTorso"
		if model then
			for _, rigPart in model:GetDescendants() do
				if rigPart:IsA("BasePart") then
					local rigZone = HitZones.namedZone(rigPart.Name)
					if rigZone then
						local distance = (rigPart.Position - hit.Position).Magnitude
						if distance < bestDistance then
							bestDistance = distance
							zone = rigZone
						end
					end
				end
			end
		end
	end
	local headshot = zone == "head"
	local multiplier = HitZones.multiplierFor(zone, bullet.weapon, bullet.feel)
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
			if model:GetAttribute("IsBot") == true then
				MatchService.registerBotKill(
					bullet.player,
					model.Name,
					model:GetAttribute("BotTeam"),
					bullet.weapon.id,
					headshot
				)
			else
				MatchService.registerTargetKill(bullet.player, model.Name, bullet.weapon.id, headshot)
			end
		end
	elseif hitHumanoid and victim and victim ~= bullet.player and hitHumanoid.Health > 0 then
		if MatchService.isFriendly(bullet.player, victim) or MatchService.isSpawnProtected(victim) then
			damage = 0
		else
			hitHumanoid:TakeDamage(damage)
			local remainingHealth = hitHumanoid.Health
			sendDamage(
				bullet.player,
				bullet.weapon,
				victim,
				damage,
				headshot,
				hitPartName,
				remainingHealth,
				hit.Position
			)
			if remainingHealth <= 0 then
				MatchService.registerKill(bullet.player, victim, bullet.weapon.id, headshot)
			end
		end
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
	if not LoadoutService.isWeaponAllowed(player, payload.weaponId) then
		return
	end

	local ammo = ammoEntryOf(player, payload.weaponId)
	if not ammo then
		return
	end
	-- Сервер решает патроны: клиент не может стрелять без магазина.
	if ammo.reloading or ammo.magazine <= 0 then
		sendAmmoState(player, payload.weaponId, ammo)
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
	MatchService.onPlayerFired(player)

	local origin = Vector3.new(payload.origin.x, payload.origin.y, payload.origin.z)
	local aimDirection = Vector3.new(payload.direction.x, payload.direction.y, payload.direction.z)
	local reference = root.Position + Vector3.new(0, 1.5, 0)
	if (origin - reference).Magnitude > 10 then
		Logger.warn("CombatService", string.format("%s fire origin rejected", player.Name))
		return
	end

	-- Выстрел валиден: списываем патрон и сообщаем клиенту актуальный запас.
	ammo.magazine -= 1
	sendAmmoState(player, payload.weaponId, ammo)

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
		-- Сид от времени сервера: конус должен быть случайным от выстрела
		-- к выстрелу, а не повторяемым паттерном из номера выстрела.
		local rng = Random.new(math.floor(now * 1000) * 7919 + player.UserId)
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
		-- Даже в полном прицеле конус не ноль: на дистанции это не лазерган.
		local spread = math.max(
			baseSpread * feel.adsBaseSpreadMultiplier,
			baseSpread * feel.adsIncompleteSpreadMultiplier * (1 - adsBlend)
		)
		if moving then
			spread = math.max(spread, baseSpread * feel.adsMovingSpreadMultiplier)
		end
		if landingPenalty > 0 then
			spread = math.max(spread, baseSpread * feel.landingSpreadMultiplier * landingPenalty)
		end
		if airborne then
			-- В воздухе ADS не лазер, но и не стрельба от бедра: свой узкий конус.
			spread = math.max(spread, baseSpread * feel.adsAirSpreadMultiplier)
		end
		-- Потолок: в ADS конус не шире мушки, даже если штрафов набралось много.
		spread = math.min(spread, baseSpread * feel.adsMaxSpreadMultiplier)
		if spread > 1e-5 then
			direction = scatter(spread)
		end
	else
		-- Первые выстрелы от бедра точнее: стартуем от малой базы,
		-- дальше разброс растёт bloom'ом от выстрела к выстрелу.
		local maxBloom = feel.maxBloom * stanceScale
		local spread = baseSpread * feel.hipBaseSpreadMultiplier + math.min(maxBloom, shotState.bloom * stanceScale)
		if moving then
			spread *= feel.hipMovingSpreadMultiplier
		end
		if landingPenalty > 0 then
			spread = math.max(spread, baseSpread * feel.landingSpreadMultiplier * landingPenalty)
		end
		if airborne then
			spread *= feel.airSpreadMultiplier
		end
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

local function onReloadRequest(player: Player, payload: any)
	local weapon = Weapons[payload.weaponId]
	if not weapon then
		return
	end
	if not LoadoutService.isWeaponAllowed(player, payload.weaponId) then
		return
	end

	local ammo = ammoEntryOf(player, payload.weaponId)
	if not ammo then
		return
	end
	if ammo.reloading then
		sendAmmoState(player, payload.weaponId, ammo)
		return
	end
	if ammo.magazine >= weapon.magazine or ammo.reserve <= 0 then
		sendAmmoState(player, payload.weaponId, ammo)
		return
	end

	ammo.reloading = true
	ammo.token += 1
	local token = ammo.token
	-- Перезарядка важнее спринта: R в спринте не игнорируется, а гасит спринт.
	-- Длительность: пустой магазин перезаряжается дольше.
	ammo.reloadDuration = if ammo.magazine <= 0 then weapon.reloadTimeEmpty else weapon.reloadTime
	sendAmmoState(player, payload.weaponId, ammo)

	task.delay(ammo.reloadDuration, function()
		if not player.Parent then
			return
		end
		local current = ammoStates[player]
		local entry = current and current[payload.weaponId]
		if not entry or entry ~= ammo or entry.token ~= token or not entry.reloading then
			return
		end

		local needed = weapon.magazine - entry.magazine
		local taken = math.min(needed, entry.reserve)
		entry.magazine += taken
		entry.reserve -= taken
		entry.reloading = false
		entry.reloadDuration = 0
		sendAmmoState(player, payload.weaponId, entry)
	end)
end

local function onSwitchWeapon(player: Player, payload: any)
	local weapon = Weapons[payload.weaponId]
	if not weapon then
		return
	end
	if not LoadoutService.isWeaponAllowed(player, payload.weaponId) then
		return
	end

	-- Смена ствола даёт полный магазин и полный запас (текущее правило сандбокса).
	local ammo = ammoEntryOf(player, payload.weaponId)
	if not ammo then
		return
	end
	ammo.magazine = weapon.magazine
	ammo.reserve = weapon.reserve
	ammo.reloading = false
	ammo.reloadDuration = 0
	ammo.token += 1
	sendAmmoState(player, payload.weaponId, ammo)
end

local function sendStimEvent(player: Player, payload: { [string]: any })
	local remote = Remotes.get("StimEvent") :: any
	payload.version = Contracts.VERSION
	remote:FireClient(player, payload)
end

local function onUseStim(player: Player, _payload: any)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	if stimUsing[player] or (stimCharges[player] or 0) <= 0 then
		sendStimEvent(player, { phase = "denied", charge = stimCharges[player] or 0 })
		return
	end

	stimCharges[player] = (stimCharges[player] or 1) - 1
	stimUsing[player] = true
	local useSeconds = Config.Match.StimUseSeconds
	sendStimEvent(player, { phase = "start", charge = stimCharges[player], duration = useSeconds })

	task.delay(useSeconds, function()
		stimUsing[player] = nil
		if not player.Parent then
			return
		end
		local currentCharacter = player.Character
		local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
		if not currentHumanoid or currentHumanoid.Health <= 0 then
			return
		end

		-- Потолок всегда 100 HP: стимулятор лечит на 60% от максимума,
		-- но не поднимает здоровье выше PlayerHealth.
		currentHumanoid.Health = math.min(
			Config.Match.PlayerHealth,
			currentHumanoid.MaxHealth,
			currentHumanoid.Health + Config.Match.PlayerHealth * Config.Match.StimHealFraction
		)
		sendStimEvent(player, {
			phase = "done",
			charge = stimCharges[player] or 0,
			multiplier = Config.Match.StimSpeedMultiplier,
			duration = Config.Match.StimSpeedSeconds,
		})
	end)
end

local function sendKnifeEvent(player: Player, payload: { [string]: any })
	local remote = Remotes.get("KnifeEvent") :: any
	payload.version = Contracts.VERSION
	remote:FireClient(player, payload)
end

local function makeKnifeVisual(position: Vector3, direction: Vector3): Model?
	local template = Assets:FindFirstChild(ThrowingKnifeConfig.AssetName)
	local model: Model? = nil
	if template and template:IsA("Model") then
		local cloned = template:Clone()
		if cloned and cloned:IsA("Model") then
			model = cloned
			MeshRuntime.apply(model, template.Name)
		end
	end
	if not model then
		local fallback = Instance.new("Model")
		fallback.Name = "ThrowingKnifeProjectile"
		local blade = Instance.new("Part")
		blade.Name = "Blade"
		blade.Size = Vector3.new(0.1, 0.1, 1.2)
		blade.Color = Color3.fromRGB(200, 205, 215)
		blade.Material = Enum.Material.Metal
		blade.Parent = fallback
		model = fallback
	end

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
			descendant.Massless = true
		end
	end

	local _, size = model:GetBoundingBox()
	local longest = math.max(size.X, math.max(size.Y, size.Z))
	if longest > 1e-3 then
		local importedScale = model:GetScale()
		model:ScaleTo(ThrowingKnifeConfig.VisualLength / longest * importedScale)
	end
	model:PivotTo(CFrame.lookAt(position, position + direction))
	model.Parent = Workspace
	return model
end

local function stickKnife(knife: any, position: Vector3, direction: Vector3, part: BasePart?)
	local cf = CFrame.lookAt(position, position + direction)
	knife.state = "stuck"
	knife.despawnAt = os.clock() + ThrowingKnifeConfig.PickupSeconds
	knife.armAt = os.clock() + ThrowingKnifeConfig.PickupArmDelay
	knife.stuckPart = part
	knife.stuckOffset = if part then part.CFrame:ToObjectSpace(cf) else nil
	if knife.model and knife.model.Parent then
		knife.model:PivotTo(cf)
	end
end

local function landKnife(knife: any)
	local direction = if knife.velocity.Magnitude > 1e-3 then knife.velocity.Unit else Vector3.new(0, 0, -1)
	local down = Workspace:Raycast(knife.position, Vector3.new(0, -200, 0), knife.params)
	local position = if down then down.Position else knife.position
	stickKnife(knife, position, direction, if down then down.Instance else nil)
end

local function resolveKnifeHit(knife: any, result: RaycastResult)
	local part = result.Instance
	local model = part:FindFirstAncestorOfClass("Model")
	local hitHumanoid = model and model:FindFirstChildOfClass("Humanoid")
	local hitPartName = part.Name
	local zone = HitZones.namedZone(hitPartName) or "upperTorso"
	local headshot = zone == "head"
	local multiplier = if headshot
		then ThrowingKnifeConfig.HeadshotMultiplier
		elseif zone == "legs" then ThrowingKnifeConfig.LegMultiplier
		else 1
	local damage = ThrowingKnifeConfig.Damage * multiplier
	local victim = model and Players:GetPlayerFromCharacter(model)
	local weaponStub = { id = ThrowingKnifeConfig.Id }

	local targetHealth = model and model:GetAttribute("TargetHealth")
	if targetHealth ~= nil then
		local health = tonumber(targetHealth) or 0
		local nextHealth = math.max(0, health - damage)
		model:SetAttribute("TargetHealth", nextHealth)
		if nextHealth <= 0 then
			damage = health
			downTarget(model)
			if model:GetAttribute("IsBot") == true then
				MatchService.registerBotKill(
					knife.player,
					model.Name,
					model:GetAttribute("BotTeam"),
					ThrowingKnifeConfig.Id,
					headshot
				)
			else
				MatchService.registerTargetKill(knife.player, model.Name, ThrowingKnifeConfig.Id, headshot)
			end
		end
	elseif hitHumanoid and victim and victim ~= knife.player and hitHumanoid.Health > 0 then
		if MatchService.isFriendly(knife.player, victim) or MatchService.isSpawnProtected(victim) then
			damage = 0
		else
			hitHumanoid:TakeDamage(damage)
			local remainingHealth = hitHumanoid.Health
			sendDamage(
				knife.player,
				weaponStub,
				victim,
				damage,
				headshot,
				hitPartName,
				remainingHealth,
				result.Position
			)
			if remainingHealth <= 0 then
				MatchService.registerKill(knife.player, victim, ThrowingKnifeConfig.Id, headshot)
			end
		end
	else
		damage = 0
	end

	local velocityDir = if knife.velocity.Magnitude > 1e-3 then knife.velocity.Unit else Vector3.new(0, 0, -1)
	stickKnife(knife, result.Position, velocityDir, part)
	sendKnifeEvent(knife.player, {
		phase = "hit",
		hit = damage > 0,
		headshot = headshot,
		charge = knifeCharges[knife.player] or 0,
	})
end

local function tryPickupKnife(knife: any, now: number): boolean
	local owner = knife.player
	if not owner or not owner.Parent then
		return false
	end
	if now < (knife.armAt or 0) then
		return false
	end
	if (knifeCharges[owner] or 0) >= ThrowingKnifeConfig.Charges then
		return false
	end

	local character = owner.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return false
	end

	local knifePosition = knife.position
	if knife.stuckPart and knife.stuckPart.Parent and knife.stuckOffset then
		knifePosition = (knife.stuckPart.CFrame * knife.stuckOffset).Position
	end
	if (root.Position - knifePosition).Magnitude > ThrowingKnifeConfig.PickupRadius then
		return false
	end

	knifeCharges[owner] = ThrowingKnifeConfig.Charges
	knifeCooldownUntil[owner] = 0
	if knife.model then
		knife.model:Destroy()
		knife.model = nil
	end
	sendKnifeEvent(owner, { phase = "pickup", charge = knifeCharges[owner] or 0 })
	return true
end

local function stepKnives(dt: number)
	local now = os.clock()
	for index = #activeKnives, 1, -1 do
		local knife = activeKnives[index]

		if knife.state == "stuck" then
			if knife.despawnAt and now >= knife.despawnAt then
				if knife.model then
					knife.model:Destroy()
					knife.model = nil
				end
				table.remove(activeKnives, index)
				continue
			end
			if knife.stuckPart and knife.stuckPart.Parent and knife.stuckOffset and knife.model then
				knife.model:PivotTo(knife.stuckPart.CFrame * knife.stuckOffset)
			end
			if tryPickupKnife(knife, now) then
				table.remove(activeKnives, index)
			end
			continue
		end

		if knife.state ~= "flying" then
			table.remove(activeKnives, index)
			continue
		end

		knife.life += dt
		local remaining = dt
		while remaining > 0 and knife.state == "flying" do
			local step = math.min(remaining, ThrowingKnifeConfig.Step)
			remaining -= step
			knife.velocity += Vector3.new(0, -ThrowingKnifeConfig.Gravity * step, 0)
			local move = knife.velocity * step
			local result = Workspace:Raycast(knife.position, move, knife.params)
			if result then
				knife.position = result.Position
				resolveKnifeHit(knife, result)
			else
				knife.position += move
				knife.traveled += move.Magnitude
				if knife.model and knife.model.Parent then
					local dir = if knife.velocity.Magnitude > 1e-3 then knife.velocity.Unit else Vector3.new(0, 0, -1)
					knife.model:PivotTo(CFrame.lookAt(knife.position, knife.position + dir))
				end
				if
					knife.traveled >= (knife.range or ThrowingKnifeConfig.Range)
					or knife.life >= ThrowingKnifeConfig.MaxLifetime
				then
					landKnife(knife)
					sendKnifeEvent(knife.player, {
						phase = "end",
						hit = false,
						charge = knifeCharges[knife.player] or 0,
					})
				end
			end
		end
	end
end

local function onThrowKnife(player: Player, payload: any)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	local charge = knifeCharges[player] or 0
	if charge <= 0 or now < (knifeCooldownUntil[player] or 0) then
		sendKnifeEvent(player, { phase = "denied", charge = charge })
		return
	end

	local origin = Vector3.new(payload.origin.x, payload.origin.y, payload.origin.z)
	local direction = Vector3.new(payload.direction.x, payload.direction.y, payload.direction.z)
	if direction.Magnitude < 1e-3 then
		return
	end
	direction = direction.Unit
	local reference = root.Position + Vector3.new(0, 1.5, 0)
	if (origin - reference).Magnitude > ThrowingKnifeConfig.OriginTolerance then
		Logger.warn("CombatService", string.format("%s knife origin rejected", player.Name))
		return
	end

	local speed = ThrowingKnifeConfig.Speed
	local range = ThrowingKnifeConfig.Range

	knifeCharges[player] = charge - 1
	knifeCooldownUntil[player] = now + ThrowingKnifeConfig.Cooldown
	MatchService.onPlayerFired(player)
	sendKnifeEvent(player, { phase = "start", charge = knifeCharges[player] or 0 })

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local visual = makeKnifeVisual(origin, direction)
	table.insert(activeKnives, {
		player = player,
		position = origin,
		velocity = direction * speed,
		range = range,
		traveled = 0,
		life = 0,
		params = params,
		model = visual,
		state = "flying",
	})
end

function CombatService.start()
	if started then
		return
	end
	started = true

	Remotes.onServer("FireRequest", onFireRequest)
	Remotes.onServer("ReloadRequest", onReloadRequest)
	Remotes.onServer("SwitchWeapon", onSwitchWeapon)
	Remotes.onServer("UseStim", onUseStim)
	Remotes.onServer("ThrowKnife", onThrowKnife)
	LagCompensation.start()
	RunService.Heartbeat:Connect(stepBullets)
	RunService.Heartbeat:Connect(stepKnives)
	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			if now - (lastDamageAt[player] or 0) < Config.Match.HealthRegenDelaySeconds then
				continue
			end
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.Match.HealthRegenPerSecond * dt)
			end
		end
	end)
	Players.RespawnTime = Config.Match.RespawnSeconds

	local function watchCharacter(player: Player, character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end

		humanoid.MaxHealth = Config.Match.PlayerHealth
		humanoid.Health = Config.Match.PlayerHealth
		lastDamageAt[player] = 0
		lastHealth[player] = humanoid.Health
		stimCharges[player] = 1
		stimUsing[player] = nil
		ammoStates[player] = nil
		sendStimEvent(player, { phase = "reset", charge = 1 })
		knifeCharges[player] = ThrowingKnifeConfig.Charges
		knifeCooldownUntil[player] = 0
		sendKnifeEvent(player, { phase = "reset", charge = ThrowingKnifeConfig.Charges })

		humanoid.HealthChanged:Connect(function(newHealth: number)
			local previous = lastHealth[player] or newHealth
			if newHealth < previous - 0.01 then
				lastDamageAt[player] = os.clock()
			end
			lastHealth[player] = newHealth
		end)
	end

	local function watchPlayer(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			watchCharacter(player, character)
		end)
		if player.Character then
			watchCharacter(player, player.Character)
		end
	end

	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastShot[player] = nil
		shotStates[player] = nil
		ammoStates[player] = nil
		lastDamageAt[player] = nil
		lastHealth[player] = nil
		stimCharges[player] = nil
		stimUsing[player] = nil
		knifeCharges[player] = nil
		knifeCooldownUntil[player] = nil
		LagCompensation.clearPlayer(player)
	end)

	Logger.info("CombatService", "sandbox combat started")
end

return CombatService
