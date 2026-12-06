--!strict
-- Запуск: lune run tests/run.luau (из корня репозитория).

local Framework = require("./framework")

require("./service_registry")(Framework)
require("./rate_limiter")(Framework)
require("./config")(Framework)
require("./contracts")(Framework)
require("./motor_state")(Framework)

local exitCode = Framework.run()
if exitCode ~= 0 then
	error("tests failed")
end
