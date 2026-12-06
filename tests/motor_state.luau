--!strict
local State = require("../src/shared/Movement/State")

return function(Framework)
	Framework.test("motor state has every timer initialized", function()
		local state = State.new()
		Framework.equal(state.diveRecovery, 0, "diveRecovery")
		Framework.equal(state.proneLock, 0, "proneLock")
		Framework.equal(state.tacSprintTime, 0, "tacSprintTime")
		Framework.equal(state.airSpeedCap, 0, "airSpeedCap")
		Framework.truthy(state.velocity ~= nil, "velocity")
	end)
end
