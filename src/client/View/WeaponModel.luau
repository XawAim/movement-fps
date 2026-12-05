--!strict
-- Модель первого оружия (компактный SMG) для вида от первого лица.
-- Собрана из простых деталей: без внешних ассетов, но с нормальным силуэтом,
-- прицелом, магазином и руками в перчатках.
--
-- Оси модели: ствол смотрит в -Z, вверх +Y, вправо +X.
-- Origin — центр ствольной коробки. Модель чисто визуальная: не стреляет,
-- не сталкивается с миром и живёт только на клиенте.

local WeaponModel = {}

type Palette = {
	metal: Color3,
	metalLight: Color3,
	steel: Color3,
	polymer: Color3,
	polymerDark: Color3,
	rubber: Color3,
	glove: Color3,
	glovePad: Color3,
	sleeve: Color3,
	skin: Color3,
	lens: Color3,
	reticle: Color3,
}

local COLORS: Palette = {
	metal = Color3.fromRGB(24, 26, 29),
	metalLight = Color3.fromRGB(40, 42, 46),
	steel = Color3.fromRGB(78, 81, 86),
	polymer = Color3.fromRGB(55, 52, 44),
	polymerDark = Color3.fromRGB(30, 30, 28),
	rubber = Color3.fromRGB(15, 15, 17),
	glove = Color3.fromRGB(64, 58, 48),
	glovePad = Color3.fromRGB(92, 84, 68),
	sleeve = Color3.fromRGB(46, 49, 38),
	skin = Color3.fromRGB(165, 120, 88),
	lens = Color3.fromRGB(14, 30, 38),
	reticle = Color3.fromRGB(255, 46, 34),
}

local GRIP_CFRAME = CFrame.new(0, -0.185, 0.215) * CFrame.Angles(math.rad(-15), 0, 0)
local HANDGUARD_Y = 0.015
local HANDGUARD_Z = -0.48

export type Built = {
	model: Model,
	receiver: BasePart,
	muzzle: BasePart,
}

local function finishPart(part: Part): Part
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.Locked = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	return part
end

local function box(
	model: Model,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = model

	return finishPart(part)
end

local function boxAt(
	model: Model,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	rotation: Vector3?
): Part
	local cframe = CFrame.new(position)

	if rotation then
		cframe = cframe * CFrame.Angles(rotation.X, rotation.Y, rotation.Z)
	end

	return box(model, name, size, cframe, color, material)
end

-- CFrame, у которого локальная ось X смотрит из from в to.
-- Подходит для Part.Shape = Cylinder: ось цилиндра — локальная X.
local function cframeAlong(from: Vector3, to: Vector3): (CFrame, number)
	local delta = to - from
	local length = delta.Magnitude

	if length < 1e-6 then
		return CFrame.new(from), 0
	end

	local x = delta.Unit
	local guide = if math.abs(x.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local z = x:Cross(guide).Unit
	local y = z:Cross(x).Unit

	return CFrame.fromMatrix((from + to) * 0.5, x, y, z), length
end

local function tube(
	model: Model,
	name: string,
	from: Vector3,
	to: Vector3,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local cframe, length = cframeAlong(from, to)
	local part = box(model, name, Vector3.new(length, diameter, diameter), cframe, color, material)
	part.Shape = Enum.PartType.Cylinder

	return part
end

local function ball(
	model: Model,
	name: string,
	position: Vector3,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local part = box(model, name, Vector3.new(diameter, diameter, diameter), CFrame.new(position), color, material)
	part.Shape = Enum.PartType.Ball

	return part
end

local function buildReceiver(model: Model): BasePart
	local receiver = boxAt(
		model,
		"Receiver",
		Vector3.new(0.17, 0.15, 0.62),
		Vector3.new(0, 0.015, 0),
		COLORS.metal,
		Enum.Material.Metal
	)

	boxAt(
		model,
		"UpperReceiver",
		Vector3.new(0.155, 0.075, 0.62),
		Vector3.new(0, 0.095, 0),
		COLORS.metalLight,
		Enum.Material.Metal
	)
	boxAt(
		model,
		"LowerReceiver",
		Vector3.new(0.15, 0.085, 0.38),
		Vector3.new(0, -0.075, 0.08),
		COLORS.metal,
		Enum.Material.Metal
	)
	boxAt(
		model,
		"Magwell",
		Vector3.new(0.12, 0.1, 0.14),
		Vector3.new(0, -0.14, -0.025),
		COLORS.metal,
		Enum.Material.Metal,
		Vector3.new(math.rad(5), 0, 0)
	)

	-- Спусковая скоба и крючок.
	boxAt(model, "TriggerGuardFront", Vector3.new(0.055, 0.075, 0.014), Vector3.new(0, -0.1, 0.035), COLORS.metal)
	boxAt(model, "TriggerGuardBottom", Vector3.new(0.055, 0.014, 0.13), Vector3.new(0, -0.138, 0.095), COLORS.metal)
	boxAt(
		model,
		"Trigger",
		Vector3.new(0.022, 0.055, 0.012),
		Vector3.new(0, -0.1, 0.105),
		COLORS.metalLight,
		Enum.Material.Metal,
		Vector3.new(math.rad(10), 0, 0)
	)

	-- Пистолетная рукоять и накладки.
	box(model, "Grip", Vector3.new(0.095, 0.23, 0.125), GRIP_CFRAME, COLORS.polymer, Enum.Material.SmoothPlastic)
	boxAt(
		model,
		"GripCap",
		Vector3.new(0.1, 0.02, 0.13),
		Vector3.new(0, -0.3, 0.245),
		COLORS.polymerDark,
		nil,
		Vector3.new(math.rad(-15), 0, 0)
	)
	boxAt(
		model,
		"Backstrap",
		Vector3.new(0.02, 0.2, 0.02),
		Vector3.new(0, -0.18, 0.275),
		COLORS.rubber,
		Enum.Material.Rubber,
		Vector3.new(math.rad(-15), 0, 0)
	)

	for index = 0, 3 do
		local offset = -0.13 + index * 0.035
		box(
			model,
			"GripTexture" .. index,
			Vector3.new(0.006, 0.018, 0.1),
			GRIP_CFRAME * CFrame.new(-0.049, offset, 0),
			COLORS.polymerDark,
			Enum.Material.Rubber
		)
	end

	-- Боковые детали, которые видит игрок.
	boxAt(model, "ReceiverPanel", Vector3.new(0.012, 0.08, 0.3), Vector3.new(-0.086, -0.01, 0.04), COLORS.polymerDark)
	boxAt(model, "EjectionPort", Vector3.new(0.006, 0.045, 0.13), Vector3.new(0.088, 0.08, 0.02), COLORS.rubber)
	boxAt(model, "BoltRelease", Vector3.new(0.008, 0.03, 0.07), Vector3.new(-0.09, -0.02, 0.09), COLORS.metalLight)
	boxAt(
		model,
		"SelectorLever",
		Vector3.new(0.008, 0.015, 0.05),
		Vector3.new(-0.096, -0.05, 0.17),
		COLORS.metalLight,
		Enum.Material.Metal,
		Vector3.new(math.rad(20), 0, 0)
	)
	ball(model, "SelectorPin", Vector3.new(-0.092, -0.04, 0.14), 0.03, COLORS.metalLight, Enum.Material.Metal)

	for index = 0, 2 do
		local z = 0.1 + index * 0.06
		tube(
			model,
			"ReceiverPin" .. index,
			Vector3.new(-0.095, 0.0, z),
			Vector3.new(-0.083, 0.0, z),
			0.018,
			COLORS.metalLight,
			Enum.Material.Metal
		)
	end

	-- Рукоятка затвора слева.
	tube(
		model,
		"ChargingHandle",
		Vector3.new(-0.075, 0.07, -0.28),
		Vector3.new(-0.17, 0.07, -0.28),
		0.025,
		COLORS.metal,
		Enum.Material.Metal
	)
	ball(model, "ChargingKnob", Vector3.new(-0.178, 0.07, -0.28), 0.04, COLORS.metal, Enum.Material.Metal)

	-- Верхняя планка.
	boxAt(
		model,
		"TopRail",
		Vector3.new(0.095, 0.022, 0.6),
		Vector3.new(0, 0.147, 0),
		COLORS.metalLight,
		Enum.Material.Metal
	)
	for index = 0, 9 do
		local z = -0.272 + index * 0.058
		boxAt(
			model,
			"RailRib" .. index,
			Vector3.new(0.102, 0.016, 0.018),
			Vector3.new(0, 0.16, z),
			COLORS.rubber,
			Enum.Material.Rubber
		)
	end

	return receiver
end

local function buildHandguard(model: Model)
	tube(
		model,
		"Handguard",
		Vector3.new(0, HANDGUARD_Y, -0.29),
		Vector3.new(0, HANDGUARD_Y, -0.67),
		0.16,
		COLORS.polymer,
		Enum.Material.SmoothPlastic
	)
	tube(
		model,
		"HandguardRearCap",
		Vector3.new(0, HANDGUARD_Y, -0.29),
		Vector3.new(0, HANDGUARD_Y, -0.305),
		0.172,
		COLORS.metal,
		Enum.Material.Metal
	)
	tube(
		model,
		"HandguardFrontCap",
		Vector3.new(0, HANDGUARD_Y, -0.655),
		Vector3.new(0, HANDGUARD_Y, -0.67),
		0.172,
		COLORS.metal,
		Enum.Material.Metal
	)

	-- Пазы M-LOK с двух сторон.
	for index = 0, 2 do
		local z = -0.38 - index * 0.08
		boxAt(
			model,
			"MLokLeft" .. index,
			Vector3.new(0.006, 0.024, 0.07),
			Vector3.new(-0.079, HANDGUARD_Y, z),
			COLORS.rubber
		)
		boxAt(
			model,
			"MLokRight" .. index,
			Vector3.new(0.006, 0.024, 0.07),
			Vector3.new(0.079, HANDGUARD_Y, z),
			COLORS.rubber
		)
	end

	-- Нижняя планка и упор под руку.
	boxAt(
		model,
		"BottomRail",
		Vector3.new(0.06, 0.025, 0.26),
		Vector3.new(0, HANDGUARD_Y - 0.085, HANDGUARD_Z),
		COLORS.metalLight,
		Enum.Material.Metal
	)
	for index = 0, 3 do
		local z = -0.57 + index * 0.06
		boxAt(
			model,
			"BottomRailRib" .. index,
			Vector3.new(0.066, 0.012, 0.016),
			Vector3.new(0, HANDGUARD_Y - 0.098, z),
			COLORS.rubber
		)
	end
	boxAt(
		model,
		"HandStop",
		Vector3.new(0.04, 0.05, 0.06),
		Vector3.new(0, HANDGUARD_Y - 0.11, -0.36),
		COLORS.polymerDark
	)

	-- Планка над цевьём.
	boxAt(
		model,
		"HandguardRail",
		Vector3.new(0.08, 0.02, 0.33),
		Vector3.new(0, HANDGUARD_Y + 0.088, -0.48),
		COLORS.metalLight,
		Enum.Material.Metal
	)
	for index = 0, 5 do
		local z = -0.61 + index * 0.054
		boxAt(
			model,
			"HandguardRib" .. index,
			Vector3.new(0.084, 0.012, 0.016),
			Vector3.new(0, HANDGUARD_Y + 0.1, z),
			COLORS.rubber
		)
	end
end

local function buildBarrel(model: Model): BasePart
	tube(
		model,
		"Barrel",
		Vector3.new(0, 0.02, -0.66),
		Vector3.new(0, 0.02, -0.86),
		0.052,
		COLORS.steel,
		Enum.Material.Metal
	)
	boxAt(
		model,
		"GasBlock",
		Vector3.new(0.055, 0.06, 0.07),
		Vector3.new(0, 0.045, -0.72),
		COLORS.metal,
		Enum.Material.Metal
	)
	boxAt(model, "FrontSightBase", Vector3.new(0.035, 0.05, 0.03), Vector3.new(0, 0.095, -0.72), COLORS.metal)
	boxAt(model, "FrontSightPost", Vector3.new(0.008, 0.025, 0.008), Vector3.new(0, 0.128, -0.72), COLORS.rubber)

	tube(
		model,
		"Muzzle",
		Vector3.new(0, 0.02, -0.86),
		Vector3.new(0, 0.02, -0.985),
		0.078,
		COLORS.metal,
		Enum.Material.Metal
	)
	for index = 0, 2 do
		local z = -0.895 - index * 0.028
		tube(
			model,
			"MuzzleRing" .. index,
			Vector3.new(0, 0.02, z),
			Vector3.new(0, 0.02, z - 0.01),
			0.084,
			COLORS.rubber
		)
	end
	tube(model, "MuzzleTip", Vector3.new(0, 0.02, -0.985), Vector3.new(0, 0.02, -0.995), 0.06, COLORS.rubber)

	local muzzlePoint =
		boxAt(model, "MuzzlePoint", Vector3.new(0.02, 0.02, 0.02), Vector3.new(0, 0.02, -1.0), COLORS.rubber)
	muzzlePoint.Transparency = 1

	return muzzlePoint
end

local function buildStock(model: Model)
	-- Задняя крышка ствольной коробки.
	boxAt(
		model,
		"ReceiverEndCap",
		Vector3.new(0.165, 0.135, 0.025),
		Vector3.new(0, 0.01, 0.315),
		COLORS.metal,
		Enum.Material.Metal
	)
	boxAt(model, "SlingLoop", Vector3.new(0.03, 0.05, 0.018), Vector3.new(0, -0.055, 0.31), COLORS.metalLight)

	-- Складной приклад убран вдоль левой стороны: в первом лице
	-- разложенный приклад закрывал бы руку и рукоять.
	for index, y in { 0.075, -0.005 } do
		tube(
			model,
			"FoldedStockRod" .. index,
			Vector3.new(-0.092, y, 0.3),
			Vector3.new(-0.092, y, 0.015),
			0.018,
			COLORS.metal,
			Enum.Material.Metal
		)
	end
	boxAt(
		model,
		"FoldedButtPlate",
		Vector3.new(0.03, 0.14, 0.045),
		Vector3.new(-0.092, 0.035, 0.0),
		COLORS.polymerDark,
		nil,
		Vector3.new(0, 0, math.rad(8))
	)
	boxAt(
		model,
		"FoldedStockLatch",
		Vector3.new(0.035, 0.03, 0.04),
		Vector3.new(-0.092, 0.035, 0.285),
		COLORS.metalLight
	)
end
local function buildMagazine(model: Model)
	boxAt(
		model,
		"Magazine1",
		Vector3.new(0.088, 0.15, 0.13),
		Vector3.new(0, -0.22, -0.02),
		COLORS.polymerDark,
		nil,
		Vector3.new(math.rad(6), 0, 0)
	)
	boxAt(
		model,
		"Magazine2",
		Vector3.new(0.086, 0.15, 0.13),
		Vector3.new(0, -0.36, -0.045),
		COLORS.polymerDark,
		nil,
		Vector3.new(math.rad(14), 0, 0)
	)
	boxAt(
		model,
		"Magazine3",
		Vector3.new(0.084, 0.15, 0.13),
		Vector3.new(0, -0.5, -0.08),
		COLORS.polymerDark,
		nil,
		Vector3.new(math.rad(22), 0, 0)
	)
	boxAt(
		model,
		"MagazineBase",
		Vector3.new(0.105, 0.025, 0.15),
		Vector3.new(0, -0.585, -0.105),
		COLORS.rubber,
		Enum.Material.Rubber,
		Vector3.new(math.rad(25), 0, 0)
	)
	boxAt(model, "MagRelease", Vector3.new(0.03, 0.02, 0.03), Vector3.new(-0.07, -0.1, -0.02), COLORS.metalLight)

	for index = 0, 2 do
		local y = -0.24 - index * 0.09
		local z = -0.036 - index * 0.033
		ball(model, "MagWitness" .. index, Vector3.new(-0.045, y, z), 0.014, COLORS.rubber)
	end
end

local function buildOptic(model: Model)
	boxAt(
		model,
		"OpticMount",
		Vector3.new(0.085, 0.028, 0.18),
		Vector3.new(0, 0.185, 0.02),
		COLORS.metal,
		Enum.Material.Metal
	)
	boxAt(model, "OpticBase", Vector3.new(0.105, 0.04, 0.12), Vector3.new(0, 0.218, 0.02), COLORS.metalLight)

	tube(
		model,
		"OpticTube",
		Vector3.new(0, 0.27, -0.05),
		Vector3.new(0, 0.27, 0.075),
		0.09,
		COLORS.metal,
		Enum.Material.Metal
	)
	tube(model, "OpticFrontRing", Vector3.new(0, 0.27, -0.055), Vector3.new(0, 0.27, -0.045), 0.098, COLORS.rubber)
	tube(model, "OpticRearRing", Vector3.new(0, 0.27, 0.072), Vector3.new(0, 0.27, 0.084), 0.098, COLORS.rubber)

	local lens = tube(
		model,
		"OpticLens",
		Vector3.new(0, 0.27, 0.083),
		Vector3.new(0, 0.27, 0.089),
		0.074,
		COLORS.lens,
		Enum.Material.Glass
	)
	lens.Transparency = 0.35

	ball(model, "Reticle", Vector3.new(0, 0.27, 0.093), 0.013, COLORS.reticle, Enum.Material.Neon)
	ball(model, "OpticKnob", Vector3.new(0.058, 0.27, 0.02), 0.026, COLORS.metalLight, Enum.Material.Metal)
	boxAt(model, "OpticButton", Vector3.new(0.02, 0.012, 0.025), Vector3.new(0, 0.317, 0.0), COLORS.rubber)

	-- Сложенный задний прицел на случай, если оптика мешает.
	boxAt(model, "RearSight", Vector3.new(0.05, 0.025, 0.03), Vector3.new(0, 0.155, 0.27), COLORS.metalLight)
end

local function buildRightHand(model: Model)
	local grip = GRIP_CFRAME

	box(
		model,
		"RightPalm",
		Vector3.new(0.06, 0.13, 0.115),
		grip * CFrame.new(0.082, 0, 0.02) * CFrame.Angles(0, math.rad(-8), 0),
		COLORS.glove,
		Enum.Material.SmoothPlastic
	)
	box(
		model,
		"RightHandPad",
		Vector3.new(0.018, 0.105, 0.095),
		grip * CFrame.new(0.114, 0, 0.025),
		COLORS.glovePad,
		Enum.Material.Leather
	)

	-- Пальцы обхватывают рукоять и выходят на её левую сторону,
	-- поэтому игрок видит костяшки и кончики, а не ладонь.
	local levels = { 0.048, 0, -0.048, -0.096 }
	for index, y in levels do
		local startPoint = (grip * CFrame.new(0.07, y, -0.055)).Position
		local knuckle = (grip * CFrame.new(0.052, y, -0.072)).Position
		local middle = (grip * CFrame.new(-0.012, y, -0.09)).Position
		local tip = (grip * CFrame.new(-0.09, y, -0.012)).Position

		tube(model, "RightFinger" .. index .. "A", startPoint, middle, 0.034, COLORS.glove, Enum.Material.SmoothPlastic)
		tube(model, "RightFinger" .. index .. "B", middle, tip, 0.03, COLORS.glove, Enum.Material.SmoothPlastic)
		ball(model, "RightKnuckle" .. index, knuckle, 0.04, COLORS.glovePad, Enum.Material.Leather)
	end

	local thumbRoot = (grip * CFrame.new(0.04, 0.09, 0.03)).Position
	local thumbMid = (grip * CFrame.new(-0.03, 0.1, -0.055)).Position
	local thumbTip = (grip * CFrame.new(-0.096, 0.045, -0.04)).Position
	tube(model, "RightThumbA", thumbRoot, thumbMid, 0.036, COLORS.glove, Enum.Material.SmoothPlastic)
	tube(model, "RightThumbB", thumbMid, thumbTip, 0.032, COLORS.glove, Enum.Material.SmoothPlastic)
	ball(model, "RightThumbTip", thumbTip, 0.036, COLORS.glovePad, Enum.Material.Leather)

	local wrist = (grip * CFrame.new(0.085, -0.09, 0.09)).Position
	local elbow = Vector3.new(0.44, -0.9, 0.5)
	local direction = (elbow - wrist).Unit
	local cuffEnd = wrist + direction * 0.1

	tube(model, "RightCuff", wrist, wrist + direction * 0.05, 0.09, COLORS.glove, Enum.Material.Leather)
	tube(
		model,
		"RightCuffStrap",
		wrist + direction * 0.048,
		wrist + direction * 0.06,
		0.098,
		COLORS.rubber,
		Enum.Material.Rubber
	)
	tube(model, "RightSleeveCuff", wrist + direction * 0.06, cuffEnd, 0.105, COLORS.sleeve, Enum.Material.Fabric)
	tube(model, "RightSleeve", cuffEnd, elbow, 0.09, COLORS.sleeve, Enum.Material.Fabric)
end

local function buildLeftHand(model: Model)
	local palmCenter = Vector3.new(-0.108, -0.04, -0.46)

	box(
		model,
		"LeftPalm",
		Vector3.new(0.07, 0.11, 0.14),
		CFrame.new(palmCenter) * CFrame.Angles(0, 0, math.rad(-8)),
		COLORS.glove,
		Enum.Material.SmoothPlastic
	)
	boxAt(
		model,
		"LeftHandPad",
		Vector3.new(0.02, 0.09, 0.11),
		Vector3.new(-0.147, -0.035, -0.46),
		COLORS.glovePad,
		Enum.Material.Leather
	)

	local fingerZ = { -0.545, -0.495, -0.445, -0.395 }
	for index, z in fingerZ do
		local startPoint = Vector3.new(-0.105, 0.005, z)
		local knuckle = Vector3.new(-0.098, 0.04, z)
		local middle = Vector3.new(-0.055, 0.102, z)
		local tip = Vector3.new(0.025, 0.105, z + 0.008)

		tube(model, "LeftFinger" .. index .. "A", startPoint, middle, 0.036, COLORS.glove, Enum.Material.SmoothPlastic)
		tube(model, "LeftFinger" .. index .. "B", middle, tip, 0.03, COLORS.glove, Enum.Material.SmoothPlastic)
		ball(model, "LeftKnuckle" .. index, knuckle, 0.04, COLORS.glovePad, Enum.Material.Leather)
	end

	local thumbRoot = Vector3.new(-0.105, -0.02, -0.39)
	local thumbMid = Vector3.new(-0.145, 0.02, -0.46)
	local thumbTip = Vector3.new(-0.135, 0.05, -0.54)
	tube(model, "LeftThumbA", thumbRoot, thumbMid, 0.034, COLORS.glove, Enum.Material.SmoothPlastic)
	tube(model, "LeftThumbB", thumbMid, thumbTip, 0.03, COLORS.glove, Enum.Material.SmoothPlastic)
	ball(model, "LeftThumbTip", thumbTip, 0.034, COLORS.glovePad, Enum.Material.Leather)

	local wrist = Vector3.new(-0.12, -0.085, -0.435)
	local elbow = Vector3.new(-0.34, -0.92, -0.3)
	local direction = (elbow - wrist).Unit
	local cuffEnd = wrist + direction * 0.15

	-- Тонкая длинная перчатка и рукав без светлой полосы кожи:
	-- рука читается как рука, а не как труба с торцом.
	tube(model, "LeftGauntlet", wrist, wrist + direction * 0.09, 0.085, COLORS.glove, Enum.Material.Leather)
	tube(
		model,
		"LeftCuffStrap",
		wrist + direction * 0.088,
		wrist + direction * 0.1,
		0.092,
		COLORS.rubber,
		Enum.Material.Rubber
	)
	tube(model, "LeftSleeveCuff", wrist + direction * 0.1, cuffEnd, 0.105, COLORS.sleeve, Enum.Material.Fabric)
	tube(model, "LeftSleeve", cuffEnd, elbow, 0.085, COLORS.sleeve, Enum.Material.Fabric)

	for index = 0, 2 do
		local at = wrist + direction * (0.28 + index * 0.14)
		tube(model, "LeftSleeveFold" .. index, at, at + direction * 0.018, 0.09, COLORS.sleeve, Enum.Material.Fabric)
	end

	-- Небольшой тактический браслет на левом предплечье.
	local bracelet = wrist + direction * 0.16
	box(
		model,
		"LeftBracelet",
		Vector3.new(0.085, 0.022, 0.065),
		CFrame.new(bracelet + Vector3.new(0.015, 0.03, 0)),
		COLORS.rubber,
		Enum.Material.Rubber
	)
	box(
		model,
		"LeftBraceletScreen",
		Vector3.new(0.038, 0.004, 0.032),
		CFrame.new(bracelet + Vector3.new(0.015, 0.043, 0)),
		Color3.fromRGB(66, 150, 92),
		Enum.Material.Neon
	)
end
function WeaponModel.buildSMG(): Built
	local model = Instance.new("Model")
	model.Name = "wpn_smg_01"

	local receiver = buildReceiver(model)
	buildHandguard(model)
	local muzzlePoint = buildBarrel(model)
	buildStock(model)
	buildMagazine(model)
	buildOptic(model)
	buildRightHand(model)
	buildLeftHand(model)

	model.PrimaryPart = receiver

	return {
		model = model,
		receiver = receiver,
		muzzle = muzzlePoint,
	}
end

return WeaponModel
