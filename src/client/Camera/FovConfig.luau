--!strict
-- Базовый FOV игрока. Меняется через F3-панель или клавишами - / =.
-- Controller читает значение каждый кадр, поэтому пересборка не нужна.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared:WaitForChild("Movement"):WaitForChild("Tuning"))

local FovConfig = {
	Min = 70,
	Max = 110,
	Step = 2,
	Default = Tuning.BaseFov,
	BaseFov = Tuning.BaseFov,
}

function FovConfig.set(value: number): number
	FovConfig.BaseFov = math.clamp(math.floor(value + 0.5), FovConfig.Min, FovConfig.Max)
	return FovConfig.BaseFov
end

function FovConfig.add(delta: number): number
	return FovConfig.set(FovConfig.BaseFov + delta)
end

function FovConfig.reset(): number
	return FovConfig.set(FovConfig.Default)
end

return FovConfig
