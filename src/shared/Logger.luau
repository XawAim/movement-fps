--!strict
-- Минимальный логгер. Без внешних зависимостей.
-- Уровни нужны, чтобы в проде не сыпать отладкой в консоль.

local Logger = {}

local LEVELS = {
	debug = 0,
	info = 1,
	warn = 2,
	error = 3,
}

local currentLevel: number = LEVELS.info

function Logger.setLevel(level: "debug" | "info" | "warn" | "error")
	currentLevel = LEVELS[level]
end

local function emit(level: "debug" | "info" | "warn" | "error", tag: string, message: string)
	if LEVELS[level] < currentLevel then
		return
	end

	local line = string.format("[%s] %s: %s", level:upper(), tag, message)

	if level == "error" or level == "warn" then
		warn(line)
	else
		print(line)
	end
end

function Logger.debug(tag: string, message: string)
	emit("debug", tag, message)
end

function Logger.info(tag: string, message: string)
	emit("info", tag, message)
end

function Logger.warn(tag: string, message: string)
	emit("warn", tag, message)
end

function Logger.error(tag: string, message: string)
	emit("error", tag, message)
end

return Logger
