--!strict
-- Связывает ввод, мотор и тело. Фиксированный шаг 60 Гц, мантл и камера.
-- Все игровые числа — в Tuning, здесь только логика состояний.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Config = require(Shared:WaitForChild("Config"))
local Logger = require(Shared:WaitForChild("Logger"))
local Tuning = require(Movement:WaitForChild("Tuning"))
local Motor = require(Movement:WaitForChild("Motor"))

local Animations = require(script.Parent.Animations)
local HumanoidBody = require(script.Parent.HumanoidBody)
local Input = require(script.Parent.Input)

local clientRoot = script.Parent.Parent
local CameraFx = require(clientRoot:WaitForChild("Camera"):WaitForChild("CameraFx"))
local FovConfig = require(clientRoot:WaitForChild("Camera"):WaitForChild("FovConfig"))
local Hud = require(clientRoot:WaitForChild("Debug"):WaitForChild("Hud"))
local Viewmodel = require(clientRoot:WaitForChild("View"):WaitForChild("Viewmodel"))

local Controller = {}

local STEP = 1 / 60
local MAX_SUBSTEPS = 8

type MantleState = {
	fromCFrame: CFrame,
	toCFrame: CFrame,
	elapsed: number,
	duration: number,
	direction: Vector3,
	yaw: number,
}

local player = Players.LocalPlayer
local body: HumanoidBody.Body? = nil
local animations: Animations.Handle? = nil
local viewmodel: Viewmodel.Handle? = nil
local hud: Hud.Handle? = nil
local state: Motor.State = Motor.newState()
local baseAdsTime = Tuning.DefaultAdsTime
local landingPenaltyUntil = 0
local landingSlowUntil = 0
local speedBoostUntil = 0
local speedBoostMultiplier = 1
local landingPenaltyToken = 0
local facingYaw = 0
local thirdPerson = Tuning.DefaultThirdPerson
local wasGrounded = true
local lastGrounded = true
local wasDiving = false
local hudTimer = 0
local jumpGrace = 0
local accumulator = 0

local softTarget: Vector3? = nil
local softRemaining = 0

local mantle: MantleState? = nil
local mantleCooldown = 0
-- Мантл закончился, но игрок ещё в воздухе. Спринт вернём по приземлению.
local mantleSprintPending = false

-- Разовые нажатия ждут ближайшего фиксированного шага, чтобы не теряться
-- на кадрах с высоким FPS.
local pendingJump = false
local pendingSlide = false
local pendingDive = false
local pendingProne = false
local pendingTac = false
local aiming = false
local reloading = false

local function yawOf(cframe: CFrame): number
	local look = cframe.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function lerpAngle(from: number, to: number, alpha: number): number
	local delta = (to - from + math.pi) % (math.pi * 2) - math.pi
	return from + delta * alpha
end

local function horizontalSpeed(velocity: Vector3): number
	return Vector3.new(velocity.X, 0, velocity.Z).Magnitude
end

-- Насколько ввод уходит вбок относительно камеры: для наклона камеры.
local function lateralInput(direction: Vector3): number
	local camera = Workspace.CurrentCamera
	if not camera or direction.Magnitude < 0.01 then
		return 0
	end

	local right = camera.CFrame.RightVector
	local flatRight = Vector3.new(right.X, 0, right.Z)
	if flatRight.Magnitude < 1e-3 then
		return 0
	end

	return direction:Dot(flatRight.Unit)
end

local function describeState(current: Motor.State, grounded: boolean, sprinting: boolean, mantling: boolean): string
	if mantling then
		return "MANTLE"
	end
	if current.prone then
		return "PRONE"
	end
	if current.diving then
		return "DIVE"
	end
	if current.sliding then
		return "SLIDE"
	end
	if not grounded then
		return "AIR"
	end
	if current.tacSprintTime > 0 then
		return "TAC SPRINT"
	end
	if current.crouching then
		return "CROUCH"
	end
	if sprinting then
		return "SPRINT"
	end
	if horizontalSpeed(current.velocity) > 1 then
		return "RUN"
	end
	return "IDLE"
end

local function clearPending()
	pendingJump = false
	pendingSlide = false
	pendingDive = false
	pendingProne = false
	pendingTac = false
end

local function applyView()
	CameraFx.setThirdPerson(thirdPerson)

	local currentViewmodel = viewmodel
	if currentViewmodel then
		currentViewmodel.setVisible(not thirdPerson)
	end
end

local function onCharacter(character: Model)
	local newBody = HumanoidBody.new(character)

	body = newBody
	animations = Animations.new(character, newBody.humanoid)
	state = Motor.newState()
	facingYaw = yawOf(newBody:getRootCFrame())
	wasGrounded = true
	lastGrounded = true
	wasDiving = false
	accumulator = 0
	jumpGrace = 0
	mantle = nil
	mantleSprintPending = false
	softTarget = nil
	softRemaining = 0
	mantleCooldown = 0
	speedBoostUntil = 0
	speedBoostMultiplier = 1
	clearPending()

	CameraFx.setHumanoid(newBody.humanoid)
	CameraFx.resetRecoil()
end

local function startMantle(currentBody: HumanoidBody.Body, data: HumanoidBody.Mantle, direction: Vector3)
	local yaw = math.atan2(-direction.X, -direction.Z)
	local duration =
		math.clamp(Tuning.MantleMinDuration + data.height * 0.03, Tuning.MantleMinDuration, Tuning.MantleMaxDuration)

	mantle = {
		fromCFrame = currentBody:getRootCFrame(),
		toCFrame = CFrame.new(data.targetCFrame.Position),
		elapsed = 0,
		duration = duration,
		direction = direction,
		yaw = yaw,
	}

	state.velocity = Vector3.zero
	state.sliding = false
	state.diving = false
	state.prone = false
	state.proneTime = 0
	state.tacSprintTime = 0
	state.jumpBuffer = 0
	jumpGrace = 0
	facingYaw = yaw
	clearPending()
	Input.suspendSprintForMantle()

	currentBody:applyHorizontal(Vector3.zero)
	currentBody:setVerticalVelocity(0)
end

local function updateMantle(currentBody: HumanoidBody.Body, dt: number)
	local current = mantle
	if not current then
		return
	end

	current.elapsed += dt
	local alpha = math.clamp(current.elapsed / current.duration, 0, 1)
	local ease = alpha * alpha * (3 - 2 * alpha)
	local position = current.fromCFrame.Position:Lerp(current.toCFrame.Position, ease)
	position += Vector3.new(0, math.sin(math.pi * alpha) * 0.55, 0)

	currentBody:setCFrame(CFrame.new(position) * CFrame.Angles(0, current.yaw, 0))
	facingYaw = current.yaw

	if alpha >= 1 then
		state.velocity = current.direction * (Tuning.SprintSpeed * Tuning.MantleForwardBoost)
		mantle = nil
		mantleCooldown = Tuning.MantleCooldown
		mantleSprintPending = true
		jumpGrace = 0
	end
end

-- Мантл по кнопке прыжка у уступа или автоматически, если игрок держит прыжок
-- и летит в стену.
local function tryMantle(
	currentBody: HumanoidBody.Body,
	direction: Vector3,
	grounded: boolean,
	jumpPressed: boolean
): boolean
	if mantle or mantleCooldown > 0 then
		return false
	end
	if state.sliding or state.diving or state.prone then
		return false
	end
	if direction.Magnitude < 0.1 then
		return false
	end

	local shouldTry = jumpPressed or (not grounded and Input.isJumpHeld())
	if not shouldTry then
		return false
	end

	local data = currentBody:findMantle(direction)
	if not data then
		return false
	end

	startMantle(currentBody, data, direction)
	return true
end

local function step(dt: number)
	if Input.consumeViewToggle() then
		if Tuning.AllowThirdPerson then
			thirdPerson = not thirdPerson
		else
			thirdPerson = false
		end
		applyView()
	end

	local currentHud = hud
	if currentHud and Input.consumeHudToggle() then
		currentHud.toggle()
	end

	local currentBody = body
	if not currentBody or not currentBody:isAlive() then
		return
	end

	-- Нажатия копятся до ближайшего шага симуляции.
	if Input.consumeJumpPress() then
		pendingJump = true
	end
	-- В прицеле нельзя начинать слайд/дайв. Если слайд/дайв уже идёт,
	-- прицелиться в нём можно — это проверяется ниже по состоянию.
	if Input.consumeSlidePress() then
		-- В прицеле нельзя начинать слайд, но уже идущий слайд
		-- повторным C отменяется.
		if not aiming or state.sliding then
			pendingSlide = true
		end
	end
	if Input.consumeDivePress() then
		if not aiming then
			pendingDive = true
		end
	end
	if Input.consumeProneToggle() then
		pendingProne = true
	end
	if Input.consumeTacSprint() then
		pendingTac = true
	end

	local direction = Input.getDirection()
	local localMove = Input.getLocalMove()
	local grounded = currentBody:isGrounded()

	-- Спринт, снятый на время мантла, возвращается сам, как только
	-- игрок снова стоит на земле. Повторно жать Shift не нужно.
	if mantleSprintPending and grounded then
		mantleSprintPending = false
		Input.resumeSprintAfterMantle()
	end

	local sprintForward = false
	local currentCamera = Workspace.CurrentCamera
	if currentCamera and direction.Magnitude > 0.01 then
		local look = currentCamera.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude > 1e-3 then
			sprintForward = direction:Dot(flatLook.Unit) > 0.7
		end
	end

	mantleCooldown = math.max(mantleCooldown - dt, 0)

	-- Сразу после прыжка мотор ещё не должен считать игрока на земле,
	-- иначе трение съедает моментум и slide-jump.
	local motorGrounded = grounded and jumpGrace <= 0

	local mantling = false
	if mantle then
		state.velocity = Vector3.zero
		updateMantle(currentBody, dt)
		mantling = true
	elseif tryMantle(currentBody, direction, grounded, pendingJump) then
		mantling = true
		pendingJump = false
	else
		accumulator = math.min(accumulator + dt, STEP * MAX_SUBSTEPS)
		local blocked = currentBody:isBlocked(state.velocity)
		local steps = 0

		while accumulator >= STEP and steps < MAX_SUBSTEPS do
			local now = os.clock()
			local speedScale = if now < landingSlowUntil then Tuning.HardLandingSlowMultiplier else 1
			if now < speedBoostUntil then
				speedScale *= speedBoostMultiplier
			end
			local moveInput: Motor.Input = {
				direction = direction,
				localMove = localMove,
				sprint = Input.isSprinting() and not reloading,
				sprintForward = sprintForward,
				tacSprint = pendingTac,
				autoTacSprint = Input.isAutoTacSprint(),
				crouch = Input.isCrouching(),
				prone = pendingProne,
				slide = pendingSlide,
				dive = pendingDive,
				jump = pendingJump,
				ads = CameraFx.getAimBlend() > 0.35,
				speedScale = speedScale,
			}

			local result = Motor.step(
				state,
				moveInput,
				{ grounded = motorGrounded, normal = currentBody.groundNormal, blocked = blocked },
				STEP
			)
			state = result.state

			if result.verticalImpulse > 0 then
				currentBody:setVerticalVelocity(result.verticalImpulse)
				jumpGrace = 0.15
			end

			accumulator -= STEP
			steps += 1
			pendingJump = false
			pendingSlide = false
			pendingDive = false
			pendingProne = false
			pendingTac = false
		end
	end

	local vertical = currentBody:getVerticalVelocity()
	local speed = horizontalSpeed(state.velocity)

	-- На спуске гравитация чуть выше: низкий усталый прыжок не висит.
	local gravityScale = if state.diving
		then Tuning.DiveGravityScale
		elseif vertical < -0.5 then Tuning.FallGravityScale
		else Tuning.AirGravityScale
	currentBody:setAirGravityScale(gravityScale)

	if not mantling then
		currentBody:applyHorizontal(state.velocity, jumpGrace > 0 or state.diving or state.airTime > 0.05)
	end

	-- Держим тело вертикально всегда, а направление меняем только на земле.
	if
		not mantling
		and grounded
		and direction.Magnitude > 0.01
		and not state.sliding
		and not state.diving
		and not state.prone
	then
		local targetYaw = math.atan2(-direction.X, -direction.Z)
		facingYaw = lerpAngle(facingYaw, targetYaw, 1 - math.exp(-18 * dt))
	end

	currentBody:setOrientation(facingYaw)

	-- Мягкая коррекция: плавно подтягиваем позицию к серверной.
	if softTarget then
		local target = softTarget
		local remaining = math.max(softRemaining, 1e-3)
		local alpha = math.clamp(dt / remaining, 0, 1)
		local nextPosition = currentBody.root.Position:Lerp(target, alpha)
		currentBody:setPosition(nextPosition, facingYaw)
		softRemaining -= dt
		if softRemaining <= 0 or (nextPosition - target).Magnitude < 0.05 then
			softTarget = nil
			softRemaining = 0
		end
	end

	-- Гасим любой вертикальный bounce на земле. После прыжка/дайва даём
	-- короткое окно, чтобы не занулить сам импульс.
	jumpGrace = math.max(jumpGrace - dt, 0)
	local canSnap = grounded
		and not mantling
		and jumpGrace <= 0
		and not state.diving
		and currentBody.groundNormal.Y > 0.999
	if canSnap then
		-- На ровной земле вертикальная скорость всегда нулевая.
		-- Иначе гравитация и коллизия дают микроподпрыгивания.
		currentBody:setVerticalVelocity(0)
	end

	if not mantling and not wasDiving and grounded and not wasGrounded and vertical < -20 then
		local landingImpulse = math.clamp(-vertical * Tuning.LandingKickScale, 0, Tuning.LandingKickMax)
		if CameraFx.getAimBlend() > 0.5 then
			landingImpulse *= 0.35
		end
		CameraFx.impulse(landingImpulse)
		if -vertical >= Tuning.HardLandingSpeed then
			Controller.applyHardLanding()
		end
	end
	wasGrounded = grounded
	lastGrounded = grounded

	-- Отдельный удар камеры за приземление на пузо.
	if wasDiving and not state.diving then
		CameraFx.impulse(Tuning.DiveLandingKick)
	end
	wasDiving = state.diving

	local currentAnimations = animations
	if currentAnimations then
		currentAnimations.update({
			grounded = grounded,
			speed = speed,
			sliding = state.sliding or state.diving,
			prone = state.prone,
			mantling = mantling,
			verticalVelocity = vertical,
		})
	end

	-- Камера: FOV на разгон, просадка и наклон под состояние.
	local lateral = lateralInput(direction)
	local aimStability = 1 - CameraFx.getAimBlend()
	local fovAdd = 0
	local drop = 0
	local roll = -lateral * Tuning.StrafeRoll * aimStability

	if mantling then
		fovAdd = Tuning.MantleFovAdd
		roll = 0
	elseif state.prone then
		drop = Tuning.ProneCameraDrop
		roll = 0
	elseif state.diving then
		fovAdd = Tuning.DiveFovAdd
		drop = Tuning.DiveCameraDrop
		roll = 0
	elseif state.sliding then
		fovAdd = Tuning.SlideFovAdd
		drop = Tuning.SlideCameraDrop
		roll = -lateral * Tuning.SlideRoll * aimStability
	elseif state.crouching then
		drop = Tuning.CrouchCameraDrop
		roll = 0
	elseif not grounded then
		fovAdd = Tuning.AirFovAdd
	elseif Input.isSprinting() and speed > Tuning.WalkSpeed + 0.5 then
		local topSpeed = if state.tacSprintTime > 0 then Tuning.TacSprintSpeed else Tuning.SprintSpeed
		local baseAdd = if state.tacSprintTime > 0 then Tuning.TacSprintFovAdd else Tuning.SprintFovAdd
		fovAdd = baseAdd * math.clamp(speed / topSpeed, 0.4, 1.1)
	end

	local shift = lateral * Tuning.StrafeCameraShift * aimStability
	if state.sliding or state.diving or state.prone or mantling then
		shift *= 0.5
	end
	CameraFx.setTarget(FovConfig.BaseFov + fovAdd, drop, roll, shift)

	-- Атрибуты для ThirdPersonAnimator (свой персонаж): локальные, не реплицируются.
	local animCharacter = currentBody.root.Parent
	if animCharacter then
		animCharacter:SetAttribute("MoveState", describeState(state, grounded, Input.isSprinting(), mantling))
		animCharacter:SetAttribute("MoveSpeed", speed)
		animCharacter:SetAttribute("MoveVelY", vertical)
		animCharacter:SetAttribute("MoveGrounded", grounded)
		animCharacter:SetAttribute("MoveLateral", lateral)
	end

	local currentViewmodel = viewmodel
	if currentViewmodel then
		currentViewmodel.setState({
			speed = speed,
			grounded = grounded,
			sprinting = Input.isSprinting(),
			tacSprint = state.tacSprintTime > 0,
			sliding = state.sliding,
			crouching = state.crouching,
			diving = state.diving,
			prone = state.prone,
			mantling = mantling,
			verticalVelocity = vertical,
			lateral = lateral,
		})
	end

	-- Панель обновляем 10 раз в секунду, чтобы не сыпать строками каждый кадр.
	if currentHud then
		hudTimer += dt
		if hudTimer >= 0.1 then
			hudTimer = 0
			currentHud.set(
				string.format(
					"%-10s %5.1f  %-6s  %s   tac %.1f/%.1f  slide %.2f  auto %s",
					describeState(state, grounded, Input.isSprinting(), mantling),
					speed,
					if grounded then "ground" else "air",
					if thirdPerson then "3rd" else "1st",
					state.tacSprintTime,
					state.tacSprintCooldown,
					state.slideCooldown,
					if Input.isAutoTacSprint() then "on" else "off"
				)
			)
		end
	end
end

function Controller.getReplicationSnapshot(): { [string]: any }?
	local currentBody = body
	if not currentBody or not currentBody:isAlive() then
		return nil
	end

	local rootCFrame = currentBody:getRootCFrame()
	local velocity = currentBody.root.AssemblyLinearVelocity

	return {
		version = "1.0.0",
		sequence = 0,
		tick = 0,
		position = { x = rootCFrame.Position.X, y = rootCFrame.Position.Y, z = rootCFrame.Position.Z },
		velocity = { x = velocity.X, y = velocity.Y, z = velocity.Z },
		yaw = facingYaw,
		state = describeState(state, lastGrounded, Input.isSprinting(), mantle ~= nil),
		grounded = lastGrounded,
		sliding = state.sliding,
		diving = state.diving,
		prone = state.prone,
		crouching = state.crouching,
	}
end

function Controller.applyCorrection(payload: any)
	local currentBody = body
	if not currentBody or not currentBody:isAlive() then
		return
	end
	if type(payload) ~= "table" or type(payload.position) ~= "table" then
		return
	end

	local position = payload.position
	local x, y, z = tonumber(position.x), tonumber(position.y), tonumber(position.z)
	if not x or not y or not z then
		return
	end
	if
		x ~= x
		or y ~= y
		or z ~= z
		or math.abs(x) == math.huge
		or math.abs(y) == math.huge
		or math.abs(z) == math.huge
	then
		return
	end

	local targetPosition = Vector3.new(x, y, z)
	if payload.hard == true then
		currentBody:setCFrame(CFrame.new(targetPosition) * CFrame.Angles(0, facingYaw, 0))
		state.velocity = Vector3.zero
		accumulator = 0
		jumpGrace = 0
		wasGrounded = false
		lastGrounded = false
		mantle = nil
		mantleSprintPending = false
		softTarget = nil
		softRemaining = 0
		clearPending()
	else
		softTarget = targetPosition
		softRemaining = Config.Network.CorrectionSmoothSeconds
	end
end

function Controller.isGrounded(): boolean
	return state.airTime <= 0.05
end

function Controller.isCrouching(): boolean
	return state.crouching
end

function Controller.isProne(): boolean
	return state.prone
end

local function applyAdsTime()
	local multiplier = if os.clock() < landingPenaltyUntil then Tuning.HardLandingAdsTimeMultiplier else 1
	local seconds = baseAdsTime * multiplier
	CameraFx.setAdsTime(seconds)
	local current = viewmodel
	if current then
		current.setAdsTime(seconds)
	end
end

function Controller.setAdsTime(seconds: number)
	if seconds > 0 then
		baseAdsTime = seconds
		applyAdsTime()
	end
end

function Controller.getLandingPenalty(): number
	if os.clock() < landingPenaltyUntil then
		return 1
	end
	return 0
end

function Controller.applyHardLanding()
	landingPenaltyUntil = os.clock() + Tuning.HardLandingPenaltyTime
	landingSlowUntil = os.clock() + Tuning.HardLandingSlowTime
	landingPenaltyToken += 1
	local token = landingPenaltyToken
	applyAdsTime()
	task.delay(Tuning.HardLandingPenaltyTime, function()
		if token == landingPenaltyToken then
			applyAdsTime()
		end
	end)
end

function Controller.setAiming(value: boolean)
	aiming = value
	CameraFx.setAiming(value)
	local current = viewmodel
	if current then
		current.setAiming(value)
	end
end

function Controller.isAiming(): boolean
	return aiming
end

function Controller.kickViewmodel(amount: number)
	local current = viewmodel
	if current then
		current.kick(amount)
	end
end

function Controller.shakeViewmodel(pitch: number, yaw: number, back: number)
	local current = viewmodel
	if current then
		current.shake(pitch, yaw, back)
	end
end

function Controller.playReloadAnimation(duration: number)
	local current = viewmodel
	if current then
		current.playReload(duration)
	end
end

function Controller.stopAction()
	local current = viewmodel
	if current then
		current.stopAction()
	end
end

function Controller.cycleCamo(): string?
	local current = viewmodel
	if current then
		return current.cycleCamo()
	end
	return nil
end

function Controller.isSprinting(): boolean
	if reloading then
		return false
	end
	return Input.isSprinting() or state.tacSprintTime > 0
end

function Controller.setWeaponHidden(hidden: boolean)
	local current = viewmodel
	if current then
		current.setActionHidden(hidden)
	end
end

function Controller.setReloading(value: boolean)
	reloading = value
	if value then
		Input.suppressSprint()
		pendingTac = false
		state.tacSprintTime = 0
	else
		Input.restoreSprint()
	end
	if viewmodel then
		viewmodel.setReloading(value)
	end
end

function Controller.suppressSprint()
	Input.suppressSprint()
	pendingTac = false
	state.tacSprintTime = 0
end

function Controller.restoreSprint()
	Input.restoreSprint()
end

-- Стимулятор обновляет запас такспринта: полная длительность и без кулдауна.
function Controller.refreshTacSprint()
	state.tacSprintTime = Tuning.TacSprintDuration
	state.tacSprintCooldown = 0
end

-- Временный внешний множитель скорости (стимулятор).
function Controller.applySpeedBoost(multiplier: number, seconds: number)
	speedBoostMultiplier = math.max(multiplier, 0.1)
	speedBoostUntil = os.clock() + math.max(seconds, 0)
end

function Controller.isSliding(): boolean
	return state.sliding
end

function Controller.isDiving(): boolean
	return state.diving
end

function Controller.getMuzzle(): BasePart?
	local current = viewmodel
	if current then
		return current.getMuzzle()
	end
	return nil
end

function Controller.setWeapon(weaponId: string): boolean
	local current = viewmodel
	if current then
		return current.setWeapon(weaponId)
	end
	return false
end

function Controller.start()
	CameraFx.start(player)
	viewmodel = Viewmodel.start()
	if Config.ShowDevTools then
		hud = Hud.start()
	end

	applyView()

	if player.Character then
		onCharacter(player.Character)
	end

	player.CharacterAdded:Connect(onCharacter)
	RunService.RenderStepped:Connect(step)

	Logger.info("Movement", "controller started")
end

return Controller
