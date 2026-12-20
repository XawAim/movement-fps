--!strict
-- Догрузка геометрии MeshPart'ов в рантайме по asset id.
--
-- Зачем: живой синк Rojo (rojo serve) идёт через Studio plugin API, а он не
-- умеет выставлять MeshPart.MeshContent/MeshId. Без этого в синхронизированном
-- месте у моделей из assets/models нет мешей — они рисуются серыми кубами.
-- Берём ту же геометрию через AssetService:CreateMeshPartAsync и применяем
-- к уже существующим частям через MeshPart:ApplyMesh (CFrame, имя, вложения
-- и SurfaceAppearance у частей сохраняются).

local AssetService = game:GetService("AssetService")

local MeshAssets = require(script.Parent.MeshAssets)

local MeshRuntime = {}

local sources: { [string]: MeshPart } = {}
local failed: { [string]: boolean } = {}

local function meshSource(assetId: string): MeshPart?
	if failed[assetId] then
		return nil
	end
	local cached = sources[assetId]
	if cached then
		return cached
	end

	local ok, result = pcall(function()
		local digits = string.match(assetId, "%d+")
		if not digits then
			error("bad asset id: " .. assetId)
		end
		return AssetService:CreateMeshPartAsync(Content.fromAssetId(tonumber(digits) :: number))
	end)
	if not ok or not result then
		failed[assetId] = true
		warn(string.format("[MeshRuntime] cannot load %s: %s", assetId, tostring(result)))
		return nil
	end
	sources[assetId] = result
	return result
end

-- Есть ли для части известный asset id (модель — ключ в MeshAssets).
function MeshRuntime.hasAsset(modelName: string, partName: string): boolean
	local parts = MeshAssets[modelName]
	return parts ~= nil and parts[partName] ~= nil
end

-- Применяет меши к модели/копии модели. assetName — ключ в MeshAssets
-- (по умолчанию имя модели). Возвращает число применённых частей.
function MeshRuntime.apply(model: Instance, assetName: string?): number
	local key = assetName or model.Name
	local parts = MeshAssets[key]
	if not parts then
		return 0
	end

	-- Снимок списка: ApplyMesh не меняет иерархию, но так безопаснее.
	local meshParts: { MeshPart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("MeshPart") then
			table.insert(meshParts, descendant)
		end
	end

	local applied = 0
	for _, part in meshParts do
		local assetId = parts[part.Name]
		if assetId then
			local source = meshSource(assetId)
			if source then
				-- ApplyMesh сбрасывает TextureID (текстура меша из Studio),
				-- поэтому запоминаем свою и возвращаем после применения геометрии.
				local texture = part.TextureID
				local ok, err = pcall(function()
					part:ApplyMesh(source)
				end)
				if ok then
					if texture ~= "" then
						part.TextureID = texture
					end
					applied += 1
				else
					warn(string.format("[MeshRuntime] ApplyMesh %s failed: %s", part.Name, tostring(err)))
				end
			end
		end
	end
	return applied
end

return MeshRuntime
