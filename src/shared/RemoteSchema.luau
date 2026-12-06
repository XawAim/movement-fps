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
	AmmoState = {
		name = "AmmoState",
		reliable = true,
		ratePerSecond = 20,
		burst = 30,
		validate = Contracts.AmmoState.validate,
	},
	ReloadRequest = {
		name = "ReloadRequest",
		reliable = true,
		ratePerSecond = 5,
		burst = 5,
		validate = Contracts.ReloadRequest.validate,
	},
	ShotResult = {
		name = "ShotResult",
		reliable = true,
		ratePerSecond = 20,
		burst = 30,
		validate = Contracts.ShotResult.validate,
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
