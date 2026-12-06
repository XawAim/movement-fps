--!strict
-- Свои анимации персонажа.
-- Стандартный Animate не понимает нашу скорость: он смотрит на Humanoid,
-- а Humanoid в Physics-состоянии ничего не двигает. Поэтому берём готовые
-- ID анимаций из Animate (они зависят от пакета игрока), отключаем его
-- и играем сами — от нашей скорости и состояния.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = Shared:WaitForChild("Movement")
local Tuning = require(Movement:WaitForChild("Tuning"))

export type Info = {
	grounded: boolean,
	speed: number,
	sliding: boolean,
	prone: boolean,
	mantling: boolean,
	verticalVelocity: number,
}

export type Handle = {
	update: (info: Info) -> (),
}

local Animations = {}

local FADE = 0.15

-- Собираем ID из стандартного Animate: idle / walk / run / jump / fall.
-- Так сохраняются анимации выбранного игроком пакета.
local function collectIds(character: Model): { [string]: string }
	local ids: { [string]: string } = {}
	local animate = character:FindFirstChild("Animate")

	if not animate then
		return ids
	end

	for _, descendant in animate:GetDescendants() do
		if descendant:IsA("Animation") then
			local holder = descendant.Parent
			if holder and ids[holder.Name] == nil and descendant.AnimationId ~= "" then
				ids[holder.Name] = descendant.AnimationId
			end
		end
	end

	return ids
end

function Animations.new(character: Model, humanoid: Humanoid): Handle
	-- Animate появляется вместе с персонажем, но не гарантированно к первому кадру.
	local animate = character:WaitForChild("Animate", 3)
	if animate and animate:IsA("BaseScript") then
		animate.Disabled = true
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	local ids = collectIds(character)
	local tracks: { [string]: AnimationTrack } = {}

	for key, id in ids do
		local animation = Instance.new("Animation")
		animation.AnimationId = id

		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)

		if ok and track then
			track.Priority = Enum.AnimationPriority.Movement
			tracks[key] = track
		end

		animation:Destroy()
	end

	if not tracks.idle and not tracks.walk and not tracks.run then
		warn(
			"[Animations] стандартные анимации не загрузились, персонаж будет статичным"
		)
	end

	local current: string? = nil

	local function pick(info: Info): string
		if info.mantling then
			return "climb"
		end

		if info.prone then
			return "idle"
		end

		if not info.grounded then
			return if info.verticalVelocity > 1 then "jump" else "fall"
		end

		if info.sliding then
			return "fall"
		end

		if info.speed > 1 then
			return if info.speed > Tuning.WalkSpeed + 1.5 then "run" else "walk"
		end

		return "idle"
	end

	local function update(info: Info)
		local key = pick(info)

		if key ~= current then
			local previous = if current then tracks[current] else nil
			if previous then
				previous:Stop(FADE)
			end

			local nextTrack = tracks[key]
			if not nextTrack and key ~= "idle" then
				key = "idle"
				nextTrack = tracks.idle
			end

			if nextTrack then
				nextTrack:Play(FADE)
				current = key
			end
		end

		local track = if current then tracks[current] else nil
		if track then
			if current == "walk" or current == "run" then
				track:AdjustSpeed(math.clamp(info.speed / Tuning.WalkSpeed, 0.6, 1.6))
			elseif current == "fall" and info.sliding then
				track:AdjustSpeed(1.15)
			end
		end
	end

	return { update = update }
end

return Animations
