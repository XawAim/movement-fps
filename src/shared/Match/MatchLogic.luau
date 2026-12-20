--!strict
-- Чистая логика TDM-матча: фазы, таймер, счёт, победа.
-- Никакого Roblox API — сервер и тесты используют один и тот же модуль.

export type Team = "A" | "B"
export type Phase = "waiting" | "active" | "ended"

export type State = {
	matchId: string,
	phase: Phase,
	timeRemaining: number,
	scoreA: number,
	scoreB: number,
	scoreLimit: number,
	duration: number,
	winner: Team?,
}

local MatchLogic = {}

local function copy(state: State, overrides: { [string]: any }): State
	local nextState: State = {
		matchId = state.matchId,
		phase = state.phase,
		timeRemaining = state.timeRemaining,
		scoreA = state.scoreA,
		scoreB = state.scoreB,
		scoreLimit = state.scoreLimit,
		duration = state.duration,
		winner = state.winner,
	}
	for key, value in overrides do
		(nextState :: any)[key] = value
	end
	return nextState
end

local function winnerOf(state: State): Team?
	if state.scoreA > state.scoreB then
		return "A"
	end
	if state.scoreB > state.scoreA then
		return "B"
	end
	return nil
end

function MatchLogic.new(matchNumber: number, duration: number, scoreLimit: number): State
	return {
		matchId = string.format("match-%d", matchNumber),
		phase = "waiting",
		timeRemaining = duration,
		scoreA = 0,
		scoreB = 0,
		scoreLimit = scoreLimit,
		duration = duration,
		winner = nil,
	}
end

function MatchLogic.start(state: State): State
	return copy(state, {
		phase = "active",
		timeRemaining = state.duration,
		scoreA = 0,
		scoreB = 0,
		winner = nil,
	})
end

function MatchLogic.finish(state: State, winner: Team?): State
	return copy(state, {
		phase = "ended",
		timeRemaining = 0,
		winner = winner,
	})
end

function MatchLogic.tick(state: State, dt: number): (State, boolean)
	if state.phase ~= "active" then
		return state, false
	end

	local remaining = math.max(state.timeRemaining - math.max(dt, 0), 0)
	if remaining > 0 then
		return copy(state, { timeRemaining = remaining }), false
	end

	return MatchLogic.finish(state, winnerOf(state)), true
end

function MatchLogic.addScore(state: State, team: Team, points: number): (State, boolean)
	if state.phase ~= "active" or points <= 0 then
		return state, false
	end

	local scoreA = state.scoreA
	local scoreB = state.scoreB
	if team == "A" then
		scoreA += points
	else
		scoreB += points
	end

	local nextState = copy(state, { scoreA = scoreA, scoreB = scoreB })
	if scoreA >= state.scoreLimit or scoreB >= state.scoreLimit then
		return MatchLogic.finish(nextState, winnerOf(nextState)), true
	end
	return nextState, false
end

-- Контракт MatchState не тащит winner: клиент выводит победителя из счёта.
function MatchLogic.toContract(state: State, version: string): { [string]: any }
	return {
		version = version,
		matchId = state.matchId,
		phase = state.phase,
		timeRemaining = state.timeRemaining,
		scoreA = state.scoreA,
		scoreB = state.scoreB,
		scoreLimit = state.scoreLimit,
	}
end

return MatchLogic
