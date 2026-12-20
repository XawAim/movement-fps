--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

-- Прослойка между мотором и телом.
-- Мотор не знает про Humanoid. Всё, что ему нужно, умеет этот модуль.
-- Если однажды перейдём на своё тело — меняется только этот файл.

export type Mantle = {
	targetCFrame: CFrame,
	height: number,
}

export type Body = {
	humanoid: Humanoid,
	root: BasePart,
	groundNormal: Vector3,
	airGravityScale: number,
	isAlive: (self: Body) -> boolean,
	isGrounded: (self: Body) -> boolean,
	isBlocked: (self: Body, velocity: Vector3) -> boolean,
	findMantle: (self: Body, direction: Vector3) -> Mantle?,
	applyHorizontal: (self: Body, velocity: Vector3, preserveVertical: boolean?) -> (),
	setVerticalVelocity: (self: Body, velocity: number) -> (),
	setAirGravityScale: (self: Body, scale: number) -> (),
	setCFrame: (self: Body, cframe: CFrame) -> (),
	setPosition: (self: Body, position: Vector3, yaw: number) -> (),
	setOrientation: (self: Body, yaw: number) -> (),
	getVerticalVelocity: (self: Body) -> number,
	getRootCFrame: (self: Body) -> CFrame,
}

local HumanoidBody = {}
HumanoidBody.__index = HumanoidBody

function HumanoidBody.new(character: Model): Body
	local self = setmetatable({}, HumanoidBody) :: any

	self.character = character
	self.humanoid = character:WaitForChild("Humanoid") :: Humanoid
	self.root = character:WaitForChild("HumanoidRootPart") :: BasePart

	-- Забираем управление движением у Roblox.
	self.humanoid.WalkSpeed = 0
	self.humanoid.JumpPower = 0
	self.humanoid.UseJumpPower = true
	self.humanoid.AutoRotate = false
	self.humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	self.groundNormal = Vector3.yAxis
	self.grounded = false
	self.airGravityScale = Tuning.AirGravityScale
	-- Высота центра root над полом. Нужна, чтобы поставить игрока на уступ.
	self.standOffset = self.humanoid.HipHeight + self.root.Size.Y * 0.5 + 0.05

	-- Пониженная гравитация в воздухе: прыжок длиннее, падение медленнее.
	local gravityAttachment = Instance.new("Attachment")
	gravityAttachment.Name = "AirGravityAttachment"
	gravityAttachment.Parent = self.root

	local airGravity = Instance.new("VectorForce")
	airGravity.Name = "AirGravity"
	airGravity.Attachment0 = gravityAttachment
	airGravity.RelativeTo = Enum.ActuatorRelativeTo.World
	airGravity.ApplyAtCenterOfMass = true
	airGravity.Force = Vector3.zero
	airGravity.Parent = self.root
	self.airGravity = airGravity

	self.rayParams = RaycastParams.new()
	self.rayParams.FilterType = Enum.RaycastFilterType.Exclude
	self.rayParams.FilterDescendantsInstances = { character }

	-- Если стандартный ввод всё же выбьет Humanoid из Physics (прыжок, посадка),
	-- возвращаем его назад. Иначе Roblox начнёт тормозить нашу скорость.
	self.humanoid.StateChanged:Connect(function(_, newState: Enum.HumanoidStateType)
		if newState ~= Enum.HumanoidStateType.Physics and newState ~= Enum.HumanoidStateType.Dead then
			self.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		end
	end)

	return self
end

function HumanoidBody:isAlive(): boolean
	return self.humanoid.Health > 0
end

function HumanoidBody:isGrounded(): boolean
	-- 1. Короткий луч вниз из root: стабилен на ровном полу.
	local distance = self.standOffset + 0.2
	local result = Workspace:Raycast(self.root.Position, Vector3.new(0, -distance, 0), self.rayParams)

	if result and result.Normal.Y > 0.7 then
		self.grounded = true
		self.groundNormal = result.Normal
		return true
	end

	-- 2. Луч вдоль нормали прошлого контакта. На склоне vertical-луч
	-- может промахнуться, а этот — нет, и состояние не скачет в AIR.
	local normal = self.groundNormal
	if normal.Y > 0.7 and normal.Y < 0.999 then
		local slopeDistance = self.standOffset * normal.Y + 0.3
		local slopeHit = Workspace:Raycast(self.root.Position, -normal * slopeDistance, self.rayParams)
		if slopeHit and slopeHit.Normal.Y > 0.7 then
			self.grounded = true
			self.groundNormal = slopeHit.Normal
			return true
		end
	end

	self.grounded = false
	return false
end

-- Упёрлись ли в стену по направлению движения. Слайд об стену заканчивается.
function HumanoidBody:isBlocked(velocity: Vector3): boolean
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	if flat.Magnitude < 1 then
		return false
	end

	local direction = flat.Unit
	local feetY = self.root.Position.Y - self.standOffset
	local origin = Vector3.new(self.root.Position.X, feetY + 1, self.root.Position.Z)
	local result = Workspace:Raycast(origin, direction * 1.1, self.rayParams)
	return result ~= nil and result.Normal.Y < 0.5
end

-- Ищем уступ для мантла: стена впереди, ровная площадка сверху,
-- высота в пределах досягаемости, над площадкой есть место.
function HumanoidBody:findMantle(direction: Vector3): Mantle?
	local forward = Vector3.new(direction.X, 0, direction.Z)
	if forward.Magnitude < 0.01 then
		return nil
	end
	forward = forward.Unit

	local feetY = self.root.Position.Y - self.standOffset
	local origin = Vector3.new(self.root.Position.X, feetY + 1, self.root.Position.Z)
	local wallHit = Workspace:Raycast(origin, forward * Tuning.MantleReach, self.rayParams)
	if not wallHit or wallHit.Normal.Y > 0.4 then
		return nil
	end

	-- Две пробы по глубине: тонкий бортик и толстая стена.
	for _, depth in { 0.5, 1.2 } do
		local probe = wallHit.Position + forward * depth
		local above = probe + Vector3.new(0, Tuning.MantleMaxHeight + 2, 0)
		local topHit = Workspace:Raycast(above, Vector3.new(0, -(Tuning.MantleMaxHeight + 3), 0), self.rayParams)

		if topHit and topHit.Normal.Y > 0.8 then
			-- Высота считается от ступней, а не от центра root.
			local height = topHit.Position.Y - feetY
			if height >= Tuning.MantleMinHeight and height <= Tuning.MantleMaxHeight then
				local targetPos = topHit.Position + forward * 0.9 + Vector3.new(0, self.standOffset, 0)
				local clearance = Workspace:Raycast(
					targetPos + Vector3.new(0, 0.6, 0),
					Vector3.new(0, Tuning.MantleClearance, 0),
					self.rayParams
				)

				if not clearance then
					return {
						targetCFrame = CFrame.new(targetPos),
						height = height,
					}
				end
			end
		end
	end

	return nil
end

function HumanoidBody:setCFrame(cframe: CFrame)
	self.root.CFrame = cframe
	self.root.AssemblyLinearVelocity = Vector3.zero
	self.root.AssemblyAngularVelocity = Vector3.zero
	self.airGravity.Force = Vector3.zero
end

function HumanoidBody:applyHorizontal(velocity: Vector3, preserveVertical: boolean?)
	local desired = Vector3.new(velocity.X, 0, velocity.Z)
	local current = self.root.AssemblyLinearVelocity
	local onSlope = self.grounded and self.groundNormal.Y < 0.999

	if self.grounded and not preserveVertical and desired.Magnitude < 0.05 then
		-- Стоим на месте: не даём гравитации стаскивать со склона.
		self.root.AssemblyLinearVelocity = Vector3.zero
	elseif onSlope and not preserveVertical then
		-- Скорость строго по касательной к склону и той же длины, что цель.
		-- Так нет нормальной компоненты (слёта) и лишнего разгона вниз.
		local tangent = desired - self.groundNormal * desired:Dot(self.groundNormal)
		if tangent.Magnitude > 1e-4 and desired.Magnitude > 1e-4 then
			tangent = tangent.Unit * desired.Magnitude
		end
		self.root.AssemblyLinearVelocity = tangent
	else
		self.root.AssemblyLinearVelocity = Vector3.new(desired.X, current.Y, desired.Z)
	end

	if self.grounded then
		if onSlope and not preserveVertical then
			-- Гасим гравитацию на склоне: иначе персонаж медленно
			-- сползает вниз каждый физический шаг, даже при нулевой скорости.
			self.airGravity.Force = Vector3.new(0, self.root.AssemblyMass * Workspace.Gravity, 0)
		else
			self.airGravity.Force = Vector3.zero
		end
	else
		local counter = Workspace.Gravity * (1 - self.airGravityScale)
		self.airGravity.Force = Vector3.new(0, self.root.AssemblyMass * counter, 0)
	end
end

-- Мягкая коррекция: двигаем позицию, не обнуляя скорость.
function HumanoidBody:setPosition(position: Vector3, yaw: number)
	local velocity = self.root.AssemblyLinearVelocity
	self.root.CFrame = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	self.root.AssemblyLinearVelocity = velocity
	self.root.AssemblyAngularVelocity = Vector3.zero
end

function HumanoidBody:setAirGravityScale(scale: number)
	self.airGravityScale = math.clamp(scale, 0.1, 1)
end

function HumanoidBody:setVerticalVelocity(velocity: number)
	local current = self.root.AssemblyLinearVelocity

	self.root.AssemblyLinearVelocity = Vector3.new(current.X, velocity, current.Z)
end

-- Держим тело строго вертикально и поворачиваем по движению.
-- Вызывается каждый кадр, в том числе в воздухе — иначе персонаж кувыркается.
function HumanoidBody:setOrientation(yaw: number)
	local position = self.root.Position
	self.root.CFrame = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	-- Гасим накопленное вращение: иначе физика продолжает крутить тело между кадрами.
	self.root.AssemblyAngularVelocity = Vector3.zero
end

function HumanoidBody:getVerticalVelocity(): number
	return self.root.AssemblyLinearVelocity.Y
end

function HumanoidBody:getRootCFrame(): CFrame
	return self.root.CFrame
end

return HumanoidBody
