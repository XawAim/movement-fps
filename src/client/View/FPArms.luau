--!strict
-- Руки от первого лица из ReplicatedStorage.Assets.FPArms (заменяемый ассет).
-- Один меш с костями (Bone). Кладём на камеру и двигаем целиком: положение рук
-- задаётся точкой хвата Grip (куда правая рука держит ствол). Сами кости не
-- анимируются — поза рук статична, анимируется оружие.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MeshRuntime = require(Shared:WaitForChild("MeshRuntime"))

local FPArms = {}

local function findTemplate(): Model?
	local direct = Assets:FindFirstChild("FPArms")
	if direct and direct:IsA("Model") then
		return direct
	end
	for _, descendant in Assets:GetDescendants() do
		if descendant:IsA("Model") and string.find(string.lower(descendant.Name), "fparms", 1, true) then
			return descendant
		end
	end
	return nil
end

-- Кость WeaponSocket (родитель Hand_R) — точка, куда должна попасть кисть.
local function collectBones(model: Model): { [string]: Bone }?
	local mesh: MeshPart? = nil
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("MeshPart") then
			mesh = descendant
			break
		end
	end
	if not mesh then
		return nil
	end

	local bones: { [string]: Bone } = {}
	for _, descendant in mesh:GetDescendants() do
		if descendant:IsA("Bone") then
			bones[descendant.Name] = descendant
		end
	end
	if not bones.Root or not bones.WeaponSocket then
		return nil
	end
	return bones
end

local function localCFrame(bones: { [string]: Bone }, name: string): CFrame
	local chain: { Bone } = {}
	local bone = bones[name]
	while bone do
		table.insert(chain, 1, bone)
		bone = if bone.Parent and bone.Parent:IsA("Bone") then bone.Parent :: Bone else nil
	end
	local cf = CFrame.new()
	for _, link in chain do
		cf = cf * link.CFrame
	end
	return cf
end

local PoseData = require(script.Parent:WaitForChild("FPArmsPose"))

local function dataCFrame(t: { number }): CFrame
	return CFrame.new(t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9], t[10], t[11], t[12])
end

-- Куда ставить меш рук относительно кадра хвата оружия (поза из Blender-превью).
-- RIG = (Gideal)^-1 * MeshIdeal: при оружии в идеальной позе камеры меш рук
-- встаёт точно как в превью pose_grip_fp.png (руки снизу, ствол по центру).
local RIG_OFFSET = CFrame.new(0.2678, -0.1056, 0.5324, 0.9998, 0, -0.0196, -0.0033, 0.9857, -0.1685, 0.0193, 0.1686, 0.9855)

-- Применяет запечённую в Blender позу хвата к реальным костям Roblox.
-- У импортированных костей свои rest-фреймы, поэтому переносим не локальные
-- CFrame, а мировое преобразование rest -> pose: delta = poseWorld * restWorld^-1,
-- и применяем его к фактическому rest-фрейму каждой кости.
local function applyPose(bones: { [string]: Bone })
	local restData: { [string]: { number } } = PoseData.rest
	local poseData: { [string]: { number } } = PoseData.pose

	local restWorld, poseWorld = {}, {}
	local function getDataWorld(map, cache, name)
		local cached = cache[name]
		if cached then
			return cached
		end
		local raw = map[name]
		local localCF = if raw then dataCFrame(raw) else CFrame.new()
		local bone = bones[name]
		local parentName = nil
		if bone then
			local p = bone.Parent
			if p and p:IsA("Bone") then
				parentName = p.Name
			end
		end
		local parentWorld = if parentName and map[parentName] then getDataWorld(map, cache, parentName) else CFrame.new()
		cache[name] = parentWorld * localCF
		return cache[name]
	end
	for name in pairs(restData) do
		getDataWorld(restData, restWorld, name)
	end
	for name in pairs(poseData) do
		getDataWorld(poseData, poseWorld, name)
	end

	local actualRest, actualPose = {}, {}
	local function getRestWorld(bone: Bone): CFrame
		local cached = actualRest[bone.Name]
		if cached then
			return cached
		end
		local p = bone.Parent
		local parentWorld = if p and p:IsA("Bone") then getRestWorld(p :: Bone) else CFrame.new()
		local world = parentWorld * bone.CFrame
		actualRest[bone.Name] = world
		return world
	end

	-- Порядок родитель -> ребёнок.
	local order = {}
	local function visit(bone: Bone)
		for _, child in ipairs(bone:GetChildren()) do
			if child:IsA("Bone") then
				table.insert(order, child)
				visit(child)
			end
		end
	end
	for _, bone in pairs(bones) do
		local p = bone.Parent
		if not (p and p:IsA("Bone")) then
			table.insert(order, bone)
			visit(bone)
		end
	end

	for _, bone in ipairs(order) do
		local name = bone.Name
		local restW, poseW = restWorld[name], poseWorld[name]
		if restW and poseW then
			local desired = (poseW * restW:Inverse()) * getRestWorld(bone)
			local p = bone.Parent
			local parentNew = if p and p:IsA("Bone") then actualPose[p.Name] else CFrame.new()
			bone.CFrame = parentNew:Inverse() * desired
			actualPose[name] = desired
		end
	end
end

export type Handle = {
	setRig: (grip: CFrame) -> (),
	setVisible: (visible: boolean) -> (),
	getSocketLocal: () -> CFrame,
	getHandLocals: () -> (Vector3, Vector3),
	destroy: () -> (),
}

function FPArms.build(): Handle?
	local template = findTemplate()
	if not template then
		return nil
	end

	template.Archivable = true
	local cloned = template:Clone()
	if not cloned or not cloned:IsA("Model") then
		return nil
	end
	local model = cloned :: Model
	-- Живой синк Rojo не приносит меши (серые кубы) — догружаем геометрию.
	MeshRuntime.apply(model, template.Name)

	local mesh: MeshPart? = nil
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("MeshPart") then
			mesh = descendant
			break
		end
	end
	if not mesh then
		model:Destroy()
		return nil
	end

	local bones = collectBones(model)
	if not bones then
		model:Destroy()
		return nil
	end

	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CanQuery = false
	mesh.CanTouch = false
	mesh.CastShadow = false
	mesh.Massless = true

	-- Импортированные меши лежат далеко от начала координат — переносим к камере.
	mesh.CFrame = CFrame.new()

	-- Поза хвата из Blender: расставляем кости до расчёта socketLocal.
	applyPose(bones)

	local socketLocal = localCFrame(bones, "WeaponSocket")
	local handRight = localCFrame(bones, "Hand_R").Position
	local handLeft = localCFrame(bones, "Hand_L").Position

	local visible = false
	local function hide()
		if model.Parent then
			model.Parent = nil
		end
	end
	hide()

	local handle: Handle = {
		setRig = function(grip: CFrame)
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			if not visible then
				return
			end
			if model.Parent ~= camera then
				model.Parent = camera
			end
			-- grip — кадр точки хвата с ориентацией оружия в пространстве камеры.
			-- Руки жёстко привязаны к этому кадру: RIG_OFFSET снят с Blender-превью.
			mesh.CFrame = camera.CFrame * grip * RIG_OFFSET
		end,
		setVisible = function(value: boolean)
			visible = value
			if not value then
				hide()
			end
		end,
		getSocketLocal = function(): CFrame
			return socketLocal
		end,
		getHandLocals = function(): (Vector3, Vector3)
			return handRight, handLeft
		end,
		destroy = function()
			hide()
			model:Destroy()
		end,
	}

	return handle
end

return FPArms
