--!strict
-- Единственная декларация сетевых сообщений.
-- Формы данных — из Contracts v1. Здесь только транспортные параметры.

local Contracts = require(script.Parent.Contracts)

local RemoteSchema = {}

export type Definition = {
	name: string,
	reliable: boolean,
	ratePerSecond: number,
	burst: number,
	validate: (payload: any) -> (boolean, string?),
}

RemoteSchema.Definitions = {
	MovementSnapshot = {
		name = "MovementSnapshot",
		reliable = false,
		ratePerSecond = 20,
		burst = 30,
		validate = Contracts.MovementSnapshot.validate,
	},
	MovementCorrection = {
		name = "MovementCorrection",
		reliable = true,
		ratePerSecond = 10,
		burst = 20,
		validate = Contracts.MovementCorrection.validate,
	},
	FireRequest = {
		name = "FireRequest",
		reliable = true,
		ratePerSecond = 20,
		burst = 30,
		validate = Contracts.FireRequest.validate,
	},
	ShotResult = {
		name = "ShotResult",
		reliable = true,
		ratePerSecond = 20,
		burst = 30,
		validate = Contracts.ShotResult.validate,
	},
	ShotTrace = {
		name = "ShotTrace",
		reliable = false,
		ratePerSecond = 20,
		burst = 30,
		validate = function(payload: any): (boolean, string?)
			if type(payload) ~= "table" then
				return false, "ShotTrace must be a table"
			end
			if type(payload.origin) ~= "table" or type(payload.direction) ~= "table" then
				return false, "ShotTrace vectors are required"
			end
			for _, key in { "origin", "direction" } do
				for _, axis in { "x", "y", "z" } do
					local value = payload[key][axis]
					if type(value) ~= "number" or value ~= value then
						return false, "ShotTrace vector axis must be finite"
					end
				end
			end
			return true, nil
		end,
	},
	DamageEvent = {
		name = "DamageEvent",
		reliable = true,
		ratePerSecond = 20,
		burst = 30,
		validate = Contracts.DamageEvent.validate,
	},
	MatchState = {
		name = "MatchState",
		reliable = true,
		ratePerSecond = 2,
		burst = 5,
		validate = Contracts.MatchState.validate,
	},
} :: { [string]: Definition }

function RemoteSchema.get(name: string): Definition?
	return RemoteSchema.Definitions[name]
end

return RemoteSchema
