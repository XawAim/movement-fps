-- Экспортёр исходников из Studio в tools/studio_sync.py (через лог Output).
-- Запускать в Edit-режиме Studio (Command Bar или через execute_luau), когда
-- tools/studio_sync.py уже запущен и ждёт. Экспортёр обходит все
-- LuaSourceContainer, раскладывает пути по правилам из tools/studio_sync.py
-- и печатает каждый исходник строками-маркерами:
--   ##STUDIOSYNC##<run>##LINE##<relPath>##<lineIndex>##<line text>
-- в конце: ##STUDIOSYNC##<run>##END##<fileCount>
-- HttpService не нужен.

local RUN = string.format("%d_%d", os.time(), math.random(100000, 999999))
local MARKER = "##STUDIOSYNC##"

local RULES = {
	{ prefix = "ReplicatedStorage.Shared.", dir = "shared" },
	{ prefix = "ServerScriptService.Server.", dir = "server" },
	{ prefix = "StarterPlayer.StarterPlayerScripts.Client.", dir = "client" },
	{ prefix = "StarterPlayer.StarterPlayerScripts.", dir = "starterscripts" },
}
local EXT = {
	ModuleScript = ".luau",
	Script = ".server.luau",
	LocalScript = ".client.luau",
}

local function fullName(inst: Instance): string
	local segments = {}
	local current: Instance? = inst
	while current and current ~= game do
		table.insert(segments, 1, current.Name)
		current = current.Parent
	end
	return table.concat(segments, ".")
end

local function mapPath(inst: Instance): string?
	local ext = EXT[inst.ClassName]
	if not ext then
		return nil
	end
	local full = fullName(inst)
	for _, rule in ipairs(RULES) do
		if string.sub(full, 1, #rule.prefix) == rule.prefix then
			local rest = string.sub(full, #rule.prefix + 1)
			local rel = rule.dir
			for part in string.gmatch(rest, "[^%.]+") do
				rel = rel .. "/" .. part
			end
			return rel .. ext
		end
	end
	return nil
end

local files = 0
local skipped: { string } = {}

for _, descendant in ipairs(game:GetDescendants()) do
	if descendant:IsA("LuaSourceContainer") then
		local rel = mapPath(descendant)
		if rel then
			files += 1
			local source = descendant.Source
			if string.sub(source, -1) == "\n" then
				source = string.sub(source, 1, -2)
			end
			if source == "" then
				print(MARKER .. RUN .. "##EMPTY##" .. rel)
			else
				local index = 0
				for line in string.gmatch(source .. "\n", "(.-)\n") do
					print(MARKER .. RUN .. "##LINE##" .. rel .. "##" .. index .. "##" .. line)
					index += 1
				end
			end
		else
			table.insert(skipped, fullName(descendant))
		end
	end
end

print(MARKER .. RUN .. "##END##" .. files)

local message = string.format("[studio-sync] run %s: файлов %d, пропущено %d", RUN, files, #skipped)
if #skipped > 0 then
	message ..= " | " .. table.concat(skipped, "; ")
end
return message
