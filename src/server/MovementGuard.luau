--!strict
-- Серверная проверка MovementSnapshot: скорость, телепорт, вертикаль.
-- Клиент владеет персонажем, сервер держит бюджет и при нарушениях
-- отправляет коррекцию на последнюю валидную позицию.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local Logger = require(Shared:WaitForChild("Logger"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Tuning = require(Shared:WaitForChild("Movement"):WaitForChild("Tuning"))

type Guard = {
	lastSequence: number,
	lastPosition: Vector3?,
	lastValidPosition: Vector3?,
	lastTime: number,
	lastCorrectionTime: number,
	correctionSequence: number,
	teleportGraceUntil: number,
	violationScore: number,
	windowStart: number,
	windowDistance: number,
	kickWindowStart: number,
	kickCount: number,
}

local MovementGuard = {}
local guards: { [Player]: Guard } = {}
local correctionRemote: any = nil
local started = false

local ALLOWED_STATES: { [string]: boolean } = {
	IDLE = true,
	RUN = true,
	SPRINT = true,
	["TAC SPRINT"] = true,
	CROUCH = true,
	SLIDE = true,
	DIVE = true,
	PRONE = true,
	AIR = true,
	MANTLE = true,
}

local function newGuard(): Guard
	local now = os.clock()
	return {
		lastSequence = -1,
		lastPosition = nil,
		lastValidPosition = nil,
		lastTime = 0,
		lastCorrectionTime = 0,
		correctionSequence = 0,
		teleportGraceUntil = 0,
		violationScore = 0,
		windowStart = now,
		windowDistance = 0,
		kickWindowStart = now,
		kickCount = 0,
	}
end

local function bindPlayer(player: Player)
	guards[player] = newGuard()
	player.CharacterAdded:Connect(function()
		guards[player] = newGuard()
	end)
end

local function sendCorrection(player: Player, guard: Guard, reason: string, currentPosition: Vector3): boolean
	local position = guard.lastValidPosition
	if not position or not correctionRemote then
		return false
	end

	local now = os.clock()
	if now - guard.lastCorrectionTime < 0.5 then
		return false
	end

	guard.lastCorrectionTime = now
	guard.correctionSequence += 1
	local hard = (currentPosition - position).Magnitude > Config.Network.MaxPositionErrorStuds
	correctionRemote:FireClient(player, {
		version = Contracts.VERSION,
		sequence = guard.correctionSequence,
		position = { x = position.X, y = position.Y, z = position.Z },
		hard = hard,
		reason = reason,
	})
	Logger.warn(
		"MovementGuard",
		string.format("%s corrected (%s, %s)", player.Name, reason, if hard then "hard" else "soft")
	)

	if now - guard.kickWindowStart > Config.Network.MovementViolationWindowSeconds then
		guard.kickWindowStart = now
		guard.kickCount = 0
	end
	guard.kickCount += 1
	if guard.kickCount >= Config.Network.MovementKickViolations then
		Logger.error("MovementGuard", string.format("%s kicked: repeated movement violations", player.Name))
		guards[player] = nil
		player:Kick("Movement validation failed")
	end

	return true
end

local function onSnapshot(player: Player, payload: any)
	local guard = guards[player]
	if not guard then
		guard = newGuard()
		guards[player] = guard
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	if payload.sequence <= guard.lastSequence then
		return
	end
	guard.lastSequence = payload.sequence

	-- Атрибуты для ThirdPersonAnimator на клиентах других игроков.
	local snapVel = payload.velocity
	if character and type(snapVel) == "table" then
		local vx, vy, vz = tonumber(snapVel.x) or 0, tonumber(snapVel.y) or 0, tonumber(snapVel.z) or 0
		character:SetAttribute("MoveState", tostring(payload.state))
		character:SetAttribute("MoveSpeed", math.sqrt(vx * vx + vz * vz))
		character:SetAttribute("MoveVelY", vy)
		character:SetAttribute("MoveGrounded", payload.grounded == true)
	end

	local now = os.clock()
	local position = Vector3.new(payload.position.x, payload.position.y, payload.position.z)

	-- После серверного телепорта клиент ещё может прислать снапшот
	-- со старой позицией. Не считаем это читом: принимаем новую точку
	-- как валидную и не трогаем игрока коррекцией.
	if now < guard.teleportGraceUntil then
		guard.lastPosition = position
		guard.lastValidPosition = position
		guard.lastTime = now
		guard.windowStart = now
		guard.windowDistance = 0
		return
	end

	if not guard.lastPosition or guard.lastTime <= 0 then
		guard.lastPosition = position
		guard.lastValidPosition = position
		guard.lastTime = now
		return
	end

	local dt = math.clamp(now - guard.lastTime, 0.01, 0.4)
	local previous = guard.lastPosition
	local horizontal = Vector3.new(position.X - previous.X, 0, position.Z - previous.Z).Magnitude
	local vertical = math.abs(position.Y - previous.Y)
	-- Сверяем с тем, где сервер реально видит персонажа. Клиент может
	-- врать в снапшотах, но тело всё равно реплицируется на сервер.
	local drift = (root.Position - position).Magnitude
	local allowedHorizontal = Tuning.TacSprintSpeed * dt + 2
	local allowedVertical = 60 * dt + 6

	local velocity = payload.velocity
	local horizontalSpeed = math.sqrt(velocity.x * velocity.x + velocity.z * velocity.z)
	local verticalSpeed = math.abs(velocity.y)
	local validState = ALLOWED_STATES[payload.state] == true

	if now - guard.windowStart >= 1 then
		guard.windowStart = now
		guard.windowDistance = 0
	end
	guard.windowDistance += horizontal
	local windowViolation = guard.windowDistance > Tuning.TacSprintSpeed + 6

	local reason: string? = nil
	if not validState then
		reason = "state"
	elseif drift > 12 then
		reason = "desync"
	elseif horizontal > allowedHorizontal then
		reason = "horizontal"
	elseif vertical > allowedVertical then
		reason = "vertical"
	elseif horizontalSpeed > Tuning.TacSprintSpeed + 12 then
		reason = "speed"
	elseif verticalSpeed > 90 then
		reason = "fall"
	elseif windowViolation then
		reason = "window"
	end

	if reason then
		guard.violationScore += 1
		sendCorrection(player, guard, reason, position)
		guard.lastTime = now
		if guard.lastValidPosition then
			guard.lastPosition = guard.lastValidPosition
		end
		return
	end

	guard.violationScore = math.max(0, guard.violationScore - 1)
	guard.lastPosition = position
	guard.lastValidPosition = position
	guard.lastTime = now
end

-- Серверный телепорт/респавн: старые позиции больше не валидны.
-- Иначе первый снапшот после спавна выглядит как огромный рывок.
function MovementGuard.resetPlayer(player: Player, graceSeconds: number?)
	local guard = guards[player]
	if not guard then
		return
	end
	guard.lastPosition = nil
	guard.lastValidPosition = nil
	guard.lastTime = 0
	guard.windowStart = os.clock()
	guard.windowDistance = 0
	guard.teleportGraceUntil = os.clock() + (graceSeconds or 0.6)
end

function MovementGuard.start()
	if started then
		return
	end
	started = true

	correctionRemote = Remotes.get("MovementCorrection")
	Remotes.onServer("MovementSnapshot", onSnapshot)

	for _, player in Players:GetPlayers() do
		bindPlayer(player)
	end
	Players.PlayerAdded:Connect(bindPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		guards[player] = nil
	end)

	Logger.info("MovementGuard", "started")
end

return MovementGuard
