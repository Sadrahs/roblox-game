--!strict
-- Turns a landing into named tricks and base points. Pure logic, no state.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Landing = {
	airtime: number,
	flips: number,
	rolls: number,
	spins: number,
}

export type Scored = {
	tricks: { string },
	points: number,
}

local TrickScorer = {}

local COUNT_PREFIX = { "", "Double ", "Triple ", "Quad " }

local function countPrefix(count: number): string
	return COUNT_PREFIX[count] or (tostring(count) .. "x ")
end

function TrickScorer.score(landing: Landing): Scored
	local cfg = Config.Scoring
	local tricks: { string } = {}
	local points = 0

	local flips = math.abs(landing.flips)
	if flips > 0 then
		local name = if landing.flips > 0 then "Backflip" else "Frontflip"
		table.insert(tricks, countPrefix(flips) .. name)
		points += flips * cfg.FlipPoints
	end

	local rolls = math.abs(landing.rolls)
	if rolls > 0 then
		table.insert(tricks, countPrefix(rolls) .. "Barrel Roll")
		points += rolls * cfg.RollPoints
	end

	local spins = math.abs(landing.spins)
	if spins > 0 then
		table.insert(tricks, tostring(spins * 360) .. " Spin")
		points += spins * cfg.SpinPoints
	end

	if landing.airtime >= cfg.BigAirTime then
		table.insert(tricks, "Big Air")
		points += cfg.BigAirBonus
	end

	if #tricks == 0 and landing.airtime < cfg.MinScoringAirtime then
		return { tricks = tricks, points = 0 } -- just a bump
	end
	points += math.floor(landing.airtime * cfg.AirtimePointsPerSecond)
	return { tricks = tricks, points = math.min(points, Config.Sanity.MaxPointsPerLanding) }
end

return TrickScorer
