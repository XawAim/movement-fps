--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

-- Прослойка между мотором и телом.
-- Мотор не знает про Humanoid. Всё, что ему нужно, умеет этот модуль.
-- Если однажды перейдём на своё тело — меняется только этот файл.

export type Body = {
	humanoid: Humanoid,
	root: BasePart,
	isAlive: (self: Body) -> boolean,
	isGrounded: (self: Body) -> boolean,
	applyHorizontal: (self: Body, velocity: Vector3) -> (),
	setVerticalVelocity: (self: Body, velocity: number) -> (),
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

	-- На склоне в покое держим позицию, иначе гравитация каждый кадр
	-- сдвигает персонажа вниз, пока контроллер снова не обнулит скорость.
	local idleAttachment = Instance.new("Attachment")
	idleAttachment.Name = "SlopeLockAttachment"
	idleAttachment.Parent = self.root

	local slopeLock = Instance.new("LinearVelocity")
	slopeLock.Name = "SlopeLock"
	slopeLock.Attachment0 = idleAttachment
	slopeLock.RelativeTo = Enum.ActuatorRelativeTo.World
	slopeLock.MaxForce = Vector3.new(100000, 0, 100000)
	slopeLock.Velocity = Vector3.zero
	slopeLock.Enabled = false
	slopeLock.Parent = self.root
	self.slopeLock = slopeLock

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
	local distance = math.max(2.5, self.humanoid.HipHeight + self.root.Size.Y * 0.5 + 0.15)
	local result = Workspace:Raycast(self.root.Position, Vector3.new(0, -distance, 0), self.rayParams)

	self.grounded = result ~= nil and result.Normal.Y > 0.7
	if result then
		self.groundNormal = result.Normal
	else
		self.groundNormal = Vector3.yAxis
	end
	return self.grounded
end

function HumanoidBody:applyHorizontal(velocity: Vector3)
	local desired = Vector3.new(velocity.X, 0, velocity.Z)
	local onSlope = self.grounded and self.groundNormal.Y < 0.995

	if onSlope and desired.Magnitude < 0.5 then
		self.slopeLock.Velocity = Vector3.zero
		self.slopeLock.Enabled = true
		self.root.AssemblyLinearVelocity = Vector3.zero
	else
		self.slopeLock.Enabled = false

		if onSlope then
			-- На склоне направляем скорость по касательной к полу.
			local tangent = desired - self.groundNormal * desired:Dot(self.groundNormal)
			self.root.AssemblyLinearVelocity = tangent
		else
			local current = self.root.AssemblyLinearVelocity
			self.root.AssemblyLinearVelocity = Vector3.new(desired.X, current.Y, desired.Z)
		end
	end

	if self.grounded then
		self.airGravity.Force = Vector3.zero
	else
		local counter = Workspace.Gravity * (1 - Tuning.AirGravityScale)
		self.airGravity.Force = Vector3.new(0, self.root.AssemblyMass * counter, 0)
	end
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
