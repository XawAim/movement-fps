--!strict
-- Серверный сандбокс-бой: FireRequest -> raycast -> урон -> ShotResult.
-- Патроны пока бесконечные; это первый боевой срез, без match flow.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Logger = require(Shared:WaitForChild("Logger"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Weapons = require(Shared:WaitForChild("Weapons"):WaitForChild("Definitions"))
local Feel = require(Shared:WaitForChild("Weapons"):WaitForChild("Feel"))

local CombatService = {}
local started = false
type Ammo = {
	weaponId: string,
	magazine: number,
	reserve: number,
	reloading: boolean,
	token: number,
}

local lastShot: { [Player]: number } = {}
local shotStates: { [Player]: { bloom: number, lastTime: number } } = {}
local ammoStates: { [Player]: Ammo } = {}

local function sendAmmo(player: Player)
	local state = ammoStates[player]
	if not state then
		return
	end
	local remote = Remotes.get("AmmoState") :: any
	remote:FireClient(player, {
		version = Contracts.VERSION,
		weaponId = state.weaponId,
		magazine = state.magazine,
		reserve = state.reserve,
		reloading = state.reloading,
	})
end

local function resetAmmo(player: Player, weapon: any)
	ammoStates[player] = {
		weaponId = weapon.id,
		magazine = weapon.magazine,
		reserve = weapon.reserve,
		reloading = false,
		token = 0,
	}
	sendAmmo(player)
end

local function startReload(player: Player, weapon: any)
	local state = ammoStates[player]
	if
		not state
		or state.weaponId ~= weapon.id
		or state.reloading
		or state.magazine >= weapon.magazine
		or state.reserve <= 0
	then
		return
	end

	state.reloading = true
	state.token += 1
	local token = state.token
	sendAmmo(player)

	task.delay(weapon.reloadTime, function()
		if ammoStates[player] ~= state or state.token ~= token or not state.reloading then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then
			return
		end

		local needed = weapon.magazine - state.magazine
		local taken = math.min(needed, state.reserve)
		state.magazine += taken
		state.reserve -= taken
		state.reloading = false
		sendAmmo(player)
	end)
end

local function onReloadRequest(player: Player, payload: any)
	local weapon = Weapons[payload.weaponId]
	if not weapon then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	local state = ammoStates[player]
	if not state or state.weaponId ~= weapon.id then
		resetAmmo(player, weapon)
	end
	startReload(player, weapon)
	sendAmmo(player)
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

	local ammo = ammoStates[player]
	if not ammo or ammo.weaponId ~= weapon.id then
		resetAmmo(player, weapon)
		ammo = ammoStates[player]
	end
	if not ammo then
		return
	end
	if ammo.reloading or ammo.magazine <= 0 then
		if not ammo.reloading then
			startReload(player, weapon)
		end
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

	ammo.magazine -= 1
	sendAmmo(player)
	if ammo.magazine <= 0 then
		startReload(player, weapon)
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
	local direction = aimDirection
	if ads then
		-- В ADS нет случайного конуса: пуля идёт ровно туда, куда смотрит
		-- прицел с учётом паттерна отдачи. Разброс — только от бедра.
		shotState.bloom = 0
	else
		local stanceScale = if payload.prone == true
			then feel.proneSpreadMultiplier
			elseif payload.crouching == true then feel.crouchSpreadMultiplier
			else 1
		local baseSpread = math.rad(weapon.spreadDeg) * stanceScale
		local maxBloom = feel.maxBloom * stanceScale
		local spread = baseSpread + math.min(maxBloom, shotState.bloom * stanceScale)
		local rng = Random.new(payload.sequence * 7919 + player.UserId)
		local right = aimDirection:Cross(Vector3.yAxis)
		if right.Magnitude < 1e-4 then
			right = aimDirection:Cross(Vector3.xAxis)
		end
		right = right.Unit
		local up = right:Cross(aimDirection).Unit
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = spread * math.sqrt(rng:NextNumber(0, 1))
		direction = (aimDirection + right * math.cos(angle) * radius + up * math.sin(angle) * radius).Unit

		shotState.bloom = math.min(feel.maxBloom, shotState.bloom + feel.bloomPerShot)
	end

	shotStates[player] = shotState

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local hit = Workspace:Raycast(origin, direction * weapon.rangeStuds, params)
	if not hit then
		sendResult(player, {
			sequence = payload.sequence,
			hit = false,
			damage = 0,
			headshot = false,
		})
		return
	end

	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	local hitHumanoid = model and model:FindFirstChildOfClass("Humanoid")
	local hitPartName = hit.Instance.Name
	local lowerPartName = string.lower(hitPartName)
	local headshot = hitPartName == "Head"
	local isLimb = string.find(lowerPartName, "arm", 1, true) ~= nil
		or string.find(lowerPartName, "hand", 1, true) ~= nil
		or string.find(lowerPartName, "leg", 1, true) ~= nil
		or string.find(lowerPartName, "foot", 1, true) ~= nil
	local multiplier = if headshot then weapon.headshotMultiplier elseif isLimb then feel.limbMultiplier else 1
	local damage = weapon.damage * multiplier

	if hitHumanoid and model ~= character and hitHumanoid.Health > 0 then
		hitHumanoid:TakeDamage(damage)
	elseif model then
		local targetHealth = model:GetAttribute("TargetHealth")
		if targetHealth ~= nil then
			local health = tonumber(targetHealth) or 0
			local nextHealth = math.max(0, health - damage)
			model:SetAttribute("TargetHealth", nextHealth)
			if nextHealth <= 0 then
				damage = health
				downTarget(model)
			end
		else
			damage = 0
		end
	else
		damage = 0
	end

	sendResult(player, {
		sequence = payload.sequence,
		hit = true,
		damage = damage,
		hitPart = hit.Instance.Name,
		point = { x = hit.Position.X, y = hit.Position.Y, z = hit.Position.Z },
		distance = hit.Distance,
		headshot = headshot,
	})
end

function CombatService.start()
	if started then
		return
	end
	started = true

	Remotes.onServer("FireRequest", onFireRequest)
	Remotes.onServer("ReloadRequest", onReloadRequest)
	Players.RespawnTime = Config.Match.RespawnSeconds

	local defaultWeapon = Weapons.honey_badger
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(function()
			resetAmmo(player, defaultWeapon)
		end)
		if player.Character then
			resetAmmo(player, defaultWeapon)
		end
	end

	Players.PlayerAdded:Connect(function(player: Player)
		player.CharacterAdded:Connect(function()
			resetAmmo(player, defaultWeapon)
		end)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastShot[player] = nil
		shotStates[player] = nil
		ammoStates[player] = nil
	end)

	Logger.info("CombatService", "sandbox combat started")
end

return CombatService
