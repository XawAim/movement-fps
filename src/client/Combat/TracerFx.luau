--!strict
-- Визуальный трассер летящей пули. Сервер считает попадание отдельно.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local TracerFx = {}
local started = false

local function vector(value: any): Vector3?
	if type(value) ~= "table" then
		return nil
	end
	return Vector3.new(tonumber(value.x) or 0, tonumber(value.y) or 0, tonumber(value.z) or 0)
end

function TracerFx.start()
	if started then
		return
	end
	started = true

	Remotes.get("ShotTrace").OnClientEvent:Connect(function(payload: any)
		local origin = vector(payload.origin)
		local direction = vector(payload.direction)
		if not origin or not direction or direction.Magnitude < 1e-3 then
			return
		end
		direction = direction.Unit

		local tracer = Instance.new("Part")
		tracer.Name = "BulletTracer"
		tracer.Anchored = true
		tracer.CanCollide = false
		tracer.CanQuery = false
		tracer.CanTouch = false
		tracer.CastShadow = false
		tracer.Material = Enum.Material.Neon
		tracer.Color = Color3.fromRGB(255, 215, 140)
		tracer.Transparency = 0.15
		tracer.Size = Vector3.new(0.035, 0.035, 5)
		tracer.Parent = Workspace
		Debris:AddItem(tracer, 0.45)

		local position = origin
		local speed = tonumber(payload.speed) or 740
		local elapsed = 0
		local connection
		connection = RunService.RenderStepped:Connect(function(dt: number)
			elapsed += dt
			if elapsed >= 0.4 or not tracer.Parent then
				if connection then
					connection:Disconnect()
				end
				return
			end
			local nextPosition = position + direction * speed * dt
			tracer.CFrame = CFrame.lookAt(position + direction * 2.5, position + direction * 7.5)
			position = nextPosition
		end)
	end)
end

return TracerFx
