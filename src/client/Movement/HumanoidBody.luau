--!strict
-- Прослойка между мотором и телом.
-- Мотор не знает про Humanoid. Всё, что ему нужно, умеет этот модуль.
-- Если однажды перейдём на своё тело — меняется только этот файл.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

export type Body = {
	isAlive: (self: Body) -> boolean,
	isGrounded: (self: Body) -> boolean,
	applyHorizontal: (self: Body, velocity: Vector3) -> (),
	faceDirection: (self: Body, direction: Vector3) -> (),
	jump: (self: Body, velocity: number) -> (),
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

	self.rayParams = RaycastParams.new()
	self.rayParams.FilterType = Enum.RaycastFilterType.Exclude
	self.rayParams.FilterDescendantsInstances = { character }

	return self
end

function HumanoidBody:isAlive(): boolean
	return self.humanoid.Health > 0
end

function HumanoidBody:isGrounded(): boolean
	local origin = self.root.Position
	local result = Workspace:Raycast(origin, Vector3.new(0, -Tuning.GroundRayLength, 0), self.rayParams)

	return result ~= nil and result.Normal.Y > 0.7
end

function HumanoidBody:applyHorizontal(velocity: Vector3)
	local current = self.root.AssemblyLinearVelocity

	-- Вертикаль не трогаем: гравитация и прыжок остаются физике.
	self.root.AssemblyLinearVelocity = Vector3.new(velocity.X, current.Y, velocity.Z)
end

-- Поворачиваем только вокруг вертикали: тело смотрит туда, куда едет.
function HumanoidBody:faceDirection(direction: Vector3)
	local flat = Vector3.new(direction.X, 0, direction.Z)

	if flat.Magnitude < 1e-3 then
		return
	end

	local position = self.root.Position
	self.root.CFrame = CFrame.lookAt(position, position + flat.Unit)
end

function HumanoidBody:jump(velocity: number)
	local current = self.root.AssemblyLinearVelocity

	self.root.AssemblyLinearVelocity = Vector3.new(current.X, velocity, current.Z)
end

return HumanoidBody
