--!strict
local ServiceRegistry = require("../src/shared/ServiceRegistry")

return function(Framework)
	Framework.test("registry runs init/start in priority order", function()
		ServiceRegistry.resetForTests()
		local order = {}
		ServiceRegistry.register({
			name = "late",
			priority = 20,
			init = function()
				order[#order + 1] = "late:init"
			end,
			start = function()
				order[#order + 1] = "late:start"
			end,
		})
		ServiceRegistry.register({
			name = "early",
			priority = 10,
			init = function()
				order[#order + 1] = "early:init"
			end,
			start = function()
				order[#order + 1] = "early:start"
			end,
		})
		ServiceRegistry.initAll({})
		ServiceRegistry.startAll({})
		Framework.equal(table.concat(order, ","), "early:init,late:init,early:start,late:start")
	end)

	Framework.test("registry rejects duplicate names", function()
		ServiceRegistry.resetForTests()
		ServiceRegistry.register({ name = "same" })
		local ok = pcall(function()
			ServiceRegistry.register({ name = "same" })
		end)
		Framework.falsy(ok)
	end)
end
