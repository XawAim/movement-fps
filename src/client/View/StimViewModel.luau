--!strict
-- Модель стимулятора в левой части экрана во время применения.
-- Живёт на клиенте, крепится к камере и видна только локальному игроку.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MeshRuntime = require(Shared:WaitForChild("MeshRuntime"))

local StimViewModel = {}

local TARGET_LENGTH = 0.85
local RAISE_SECONDS = 0.32
local LOWER_SECONDS = 0.34

-- Позы подобраны под камеру: стим крупно слева, чуть повёрнут к лицу.
local HIDDEN_POSE = CFrame.new(-0.62, -0.72, -0.85) * CFrame.Angles(math.rad(-38), math.rad(34), math.rad(-26))
local READY_POSE = CFrame.new(-0.42, -0.24, -0.78) * CFrame.Angles(math.rad(-10), math.rad(28), math.rad(-22))

local function findTemplate(): Model?
	local direct = Assets:FindFirstChild("Stim")
	if direct and direct:IsA("Model") then
		return direct
	end
	for _, descendant in Assets:GetDescendants() do
		if descendant:IsA("Model") and string.find(string.lower(descendant.Name), "stim", 1, true) then
			return descendant
		end
	end
	return nil
end

local function prepareModel(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
			descendant.Massless = true
			descendant.Locked = true
		end
	end

	-- Модель импортирована с далёким пивотом и, возможно, своим Scale.
	-- Масштабируем относительно ФАКТИЧЕСКОГО bbox, затем центрируем по нему же.
	local beforeCf, size = model:GetBoundingBox()
	local longest = math.max(size.X, math.max(size.Y, size.Z))
	if longest > 1e-3 then
		model:ScaleTo(model:GetScale() * (TARGET_LENGTH / longest))
	end
	local centerCf = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() - centerCf.Position)
	local _, finalSize = model:GetBoundingBox()
	if Config.ShowDevTools then
		print(
			string.format(
				"[StimViewModel] bbox %.2f/%.2f/%.2f -> %.2f/%.2f/%.2f (before pivot %.1f/%.1f/%.1f)",
				size.X,
				size.Y,
				size.Z,
				finalSize.X,
				finalSize.Y,
				finalSize.Z,
				beforeCf.Position.X,
				beforeCf.Position.Y,
				beforeCf.Position.Z
			)
		)
	end
	model.Name = "StimViewModel"
end

local function easeOutCubic(t: number): number
	local clamped = math.clamp(t, 0, 1)
	local inv = 1 - clamped
	return 1 - inv * inv * inv
end

-- Начинает анимацию использования. Длительность — время применения стима.
function StimViewModel.start(useSeconds: number)
	local template = findTemplate()
	if not template then
		return
	end

	template.Archivable = true
	local cloned = template:Clone()
	if not cloned or not cloned:IsA("Model") then
		return
	end
	local model = cloned :: Model
	-- Живой синк Rojo не приносит меши (серые кубы) — догружаем геометрию
	-- до расчёта bbox/масштаба.
	MeshRuntime.apply(model, template.Name)
	prepareModel(model)

	local playing = false
	local finished = true
	local elapsed = 0
	local useTime = math.max(useSeconds, 0.1)
	local totalTime = useTime + LOWER_SECONDS

	local function hide()
		if model.Parent then
			model.Parent = nil
		end
	end
	hide()

	local function play()
		if playing or not finished then
			return
		end
		playing = true
		finished = false
		elapsed = 0
	end

	local function stop()
		playing = false
		finished = true
		elapsed = 0
		hide()
	end

	RunService:BindToRenderStep("StimViewModel", Enum.RenderPriority.Camera.Value + 3, function(dt: number)
		if not playing then
			return
		end

		local ok, err = pcall(function()
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			if model.Parent ~= camera then
				model.Parent = camera
			end

			elapsed += dt
			if elapsed >= totalTime then
				stop()
				return
			end

			if elapsed < RAISE_SECONDS then
				local t = easeOutCubic(elapsed / RAISE_SECONDS)
				local pose = HIDDEN_POSE:Lerp(READY_POSE, t)
				model:PivotTo(camera.CFrame * pose)
				return
			end

			local lowerStart = useTime
			if elapsed >= lowerStart then
				if elapsed - lowerStart >= LOWER_SECONDS then
					stop()
					return
				end
				local t = easeOutCubic((elapsed - lowerStart) / LOWER_SECONDS)
				local pose = READY_POSE:Lerp(HIDDEN_POSE, t)
				model:PivotTo(camera.CFrame * pose)
				return
			end

			-- Фаза применения: короткий «укол» вверх-вправо и лёгкое дрожание.
			local injectProgress = (elapsed - RAISE_SECONDS) / math.max(useTime - RAISE_SECONDS, 0.01)
			local jab = math.sin(math.clamp(injectProgress, 0, 1) * math.pi)
			local shake = math.sin(elapsed * 42) * 0.006
			local injectPose = READY_POSE
				* CFrame.new(0.05 * jab, 0.035 * jab + shake, 0.05 * jab)
				* CFrame.Angles(math.rad(-6) * jab, math.rad(-8) * jab + shake, math.rad(4) * jab)
			model:PivotTo(camera.CFrame * injectPose)
		end)
		if not ok then
			warn("[StimViewModel] " .. tostring(err))
			stop()
		end
	end)

	return {
		play = play,
		stop = stop,
		destroy = function()
			stop()
			RunService:UnbindFromRenderStep("StimViewModel")
			model:Destroy()
		end,
	}
end

return StimViewModel
