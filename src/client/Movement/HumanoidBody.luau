--!strict
local Workspace = game:GetService("Workspace")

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

	-- Компенсация скатывающей силы на склонах: не блокирует движение,
	-- а гасит только горизонтальную составляющую гравитации.
	self.groundNormal = Vector3.yAxis
	self.grounded = false

	local slopeForce = Instance.new("VectorForce")
	slopeForce.Name = "SlopeCompensation"
	slopeForce.Attachment0 = Instance.new("Attachment")
	slopeForce.Attachment0.Name = "SlopeAttachment"
	slopeForce.Attachment0.Parent = self.root
	slopeForce.RelativeTo = Enum.ActuatorRelativeTo.World
	slopeForce.ApplyAtCenterOfMass = true
	slopeForce.Force = Vector3.zero
	slopeForce.Parent = self.root
	self.slopeForce = slopeForce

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

function HumanoidBody:applySlopeCompensation()
	if not self.grounded or self.groundNormal.Y > 0.999 then
		self.slopeForce.Force = Vector3.zero
		return
	end

	local gravity = Vector3.new(0, -Workspace.Gravity, 0)
	local slopeAcceleration = gravity - self.groundNormal * gravity:Dot(self.groundNormal)
	self.slopeForce.Force = -slopeAcceleration * self.root.AssemblyMass
end

function HumanoidBody:applyHorizontal(velocity: Vector3)
	local current = self.root.AssemblyLinearVelocity

	-- Вертикаль не трогаем: гравитация и прыжок остаются физике.
	self.root.AssemblyLinearVelocity = Vector3.new(velocity.X, current.Y, velocity.Z)
	self:applySlopeCompensation()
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
