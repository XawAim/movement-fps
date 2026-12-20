--!strict
-- Реестр сервисов. Чистый Luau: не знает про Roblox, поэтому тестируется отдельно.
-- Порядок инициализации — по priority, затем по имени. Дубликаты запрещены.

export type Context = { [string]: any }

export type Service = {
	name: string,
	priority: number?,
	init: ((context: Context) -> ())?,
	start: ((context: Context) -> ())?,
}

local ServiceRegistry = {}

local services: { Service } = {}
local byName: { [string]: Service } = {}
local initialized = false
local started = false

local function sortedServices(): { Service }
	local copy: { Service } = table.clone(services)
	table.sort(copy, function(a, b)
		local priorityA = a.priority or 0
		local priorityB = b.priority or 0
		if priorityA == priorityB then
			return a.name < b.name
		end
		return priorityA < priorityB
	end)
	return copy
end

function ServiceRegistry.register(service: Service): Service
	assert(type(service.name) == "string" and service.name ~= "", "service.name must be a non-empty string")
	assert(byName[service.name] == nil, string.format("service '%s' is already registered", service.name))
	assert(not initialized, "services must be registered before initAll")
	assert(not started, "services must be registered before startAll")

	services[#services + 1] = service
	byName[service.name] = service
	return service
end

function ServiceRegistry.get(name: string): Service?
	return byName[name]
end

function ServiceRegistry.list(): { Service }
	return table.clone(services)
end

function ServiceRegistry.initAll(context: Context)
	assert(not initialized, "ServiceRegistry.initAll called twice")
	initialized = true
	for _, service in sortedServices() do
		if service.init then
			service.init(context)
		end
	end
end

function ServiceRegistry.startAll(context: Context)
	assert(initialized, "ServiceRegistry.startAll called before initAll")
	assert(not started, "ServiceRegistry.startAll called twice")
	started = true
	for _, service in sortedServices() do
		if service.start then
			service.start(context)
		end
	end
end

-- Только для тестов: возвращает реестр в исходное состояние.
function ServiceRegistry.resetForTests()
	services = {}
	byName = {}
	initialized = false
	started = false
end

return ServiceRegistry
