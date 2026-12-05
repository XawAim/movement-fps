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

	-- Горизонтальный LinearVelocity: держит заданную скорость и гасит
	-- сползание по склону. MaxForce по Y = 0, чтобы не ломать прыжок/гравитацию.
	local attachment = Instance.new("Attachment")
	attachment.Name = "MovementAttachment"
	attachment.Parent = self.root

	local horizontalVelocity = Instance.new("LinearVelocity")
	horizontalVelocity.Name = "MovementVelocity"
	horizontalVelocity.Attachment0 = attachment
	horizontalVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
	horizontalVelocity.MaxForce = Vector3.new(Tuning.GroundVelocityForce, 0, Tuning.GroundVelocityForce)
	horizontalVelocity.Velocity = Vector3.zero
	horizontalVelocity.Parent = self.root
	self.horizontalVelocity = horizontalVelocity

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
	if self.humanoid.FloorMaterial ~= Enum.Material.Air then
		return true
	end

	-- В Physics FloorMaterial может оставаться Air. Тогда короткий луч
	-- от root до пола по фактической высоте таза, а не фиксированные 3.5.
	local distance = math.max(2.5, self.humanoid.HipHeight + self.root.Size.Y * 0.5 + 0.15)
	local result = Workspace:Raycast(self.root.Position, Vector3.new(0, -distance, 0), self.rayParams)
	return result ~= nil and result.Normal.Y > 0.7
end

function HumanoidBody:applyHorizontal(velocity: Vector3)
	-- Вертикаль не трогаем: ей управляют гравитация и прыжок.
	self.horizontalVelocity.Velocity = Vector3.new(velocity.X, 0, velocity.Z)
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
