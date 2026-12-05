--!strict
local Config = require("../src/shared/Config")

return function(Framework)
	Framework.test("config passes its own validation", function()
		local ok, err = Config.validate()
		Framework.truthy(ok, tostring(err))
		Framework.truthy(Config.Network.DesignRttMs <= Config.Network.MaxRttMs)
	end)

	Framework.test("config has version and environment", function()
		Framework.truthy(type(Config.Version) == "string" and #Config.Version > 0)
		Framework.truthy(Config.Environment == "dev" or Config.Environment == "prod")
	end)
end
