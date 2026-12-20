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
	MapSelect = {
		name = "MapSelect",
		reliable = true,
		ratePerSecond = 5,
		burst = 10,
		validate = function(payload: any): (boolean, string?)
			if type(payload) ~= "table" then
				return false, "MapSelect must be a table"
			end
			if type(payload.mapId) ~= "string" or payload.mapId == "" then
				return false, "MapSelect.mapId must be a non-empty string"
			end
			return true, nil
		end,
	},
	TeamChoice = {
		name = "TeamChoice",
		reliable = true,
		ratePerSecond = 5,
		burst = 10,
		validate = function(payload: any): (boolean, string?)
			if type(payload) ~= "table" then
				return false, "TeamChoice must be a table"
			end
			if payload.team ~= "A" and payload.team ~= "B" then
				return false, "TeamChoice.team must be A or B"
			end
			return true, nil
		end,
	},
	Roster = {
		name = "Roster",
		reliable = true,
		ratePerSecond = 2,
		burst = 5,
		validate = function(payload: any): (boolean, string?)
			return type(payload) == "table", "Roster must be a table"
		end,
	},
	KillFeed = {
		name = "KillFeed",
		reliable = true,
		ratePerSecond = 10,
		burst = 20,
		validate = function(payload: any): (boolean, string?)
			return type(payload) == "table", "KillFeed must be a table"
		end,
	},
	UseStim = {
		name = "UseStim",
		reliable = true,
		ratePerSecond = 2,
		burst = 3,
		validate = function(payload: any): (boolean, string?)
			if type(payload) ~= "table" then
				return false, "UseStim must be a table"
			end
			return payload.version == Contracts.VERSION, "UseStim.version mismatch"
		end,
	},
	StimEvent = {
		name = "StimEvent",
		reliable = true,
		ratePerSecond = 5,
		burst = 10,
		validate = function(payload: any): (boolean, string?)
			return type(payload) == "table", "StimEvent must be a table"
		end,
	},
	-- Метательный нож: бросок клиент -> сервер, события заряда/попадания -> клиент.
	ThrowKnife = {
		name = "ThrowKnife",
		reliable = true,
		ratePerSecond = 5,
		burst = 8,
		validate = function(payload: any): (boolean, string?)
			if type(payload) ~= "table" then
				return false, "ThrowKnife must be a table"
			end
			if payload.version ~= Contracts.VERSION then
				return false, "ThrowKnife.version mismatch"
			end
			if type(payload.sequence) ~= "number" or payload.sequence % 1 ~= 0 or payload.sequence < 0 then
				return false, "ThrowKnife.sequence must be a non-negative integer"
			end
			for _, key in { "origin", "direction" } do
				local vec = payload[key]
				if type(vec) ~= "table" then
					return false, "ThrowKnife." .. key .. " must be a vector"
				end
				for _, axis in { "x", "y", "z" } do
					local value = vec[axis]
					if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
						return false, "ThrowKnife." .. key .. " axis must be finite"
					end
				end
			end
			return true, nil
		end,
	},
	KnifeEvent = {
		name = "KnifeEvent",
		reliable = true,
		ratePerSecond = 10,
		burst = 20,
		validate = function(payload: any): (boolean, string?)
			return type(payload) == "table", "KnifeEvent must be a table"
		end,
	},
	-- Лоадауты: клиент просит состояние / выбирает / правит сборку, сервер шлёт сборки.
	LoadoutSet = {
		name = "LoadoutSet",
		reliable = true,
		ratePerSecond = 5,
		burst = 10,
		validate = Contracts.LoadoutAction.validate,
	},
	LoadoutState = {
		name = "LoadoutState",
		reliable = true,
		ratePerSecond = 2,
		burst = 5,
		validate = Contracts.LoadoutState.validate,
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
		burst = 10,
		validate = Contracts.ReloadRequest.validate,
	},
	SwitchWeapon = {
		name = "SwitchWeapon",
		reliable = true,
		ratePerSecond = 5,
		burst = 10,
		validate = Contracts.SwitchWeapon.validate,
	},
} :: { [string]: Definition }

function RemoteSchema.get(name: string): Definition?
	return RemoteSchema.Definitions[name]
end

return RemoteSchema
