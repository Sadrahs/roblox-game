--!strict
-- Scores clean landings, runs per-player combos and tells the driver's HUD.
-- A clean landing adds its points times the combo multiplier. Taking off
-- again within Config.Scoring.ComboWindow of a clean landing grows the
-- multiplier; a crash landing resets it and scores nothing.
-- Points are stored through PlayerData (score, coins, leaderstats).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MonetizationService = require(script.Parent.MonetizationService)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local Signal = require(ReplicatedStorage.Shared.Signal)
local StuntDetector = require(script.Parent.StuntDetector)
local TrickScorer = require(script.Parent.TrickScorer)

type Combo = {
	chain: number, -- clean landings in a row
	lastLanding: number, -- os.clock() of the last clean landing
}

export type ScoredLanding = {
	points: number, -- after the combo multiplier
	multiplier: number,
	tricks: { string },
	result: StuntDetector.StuntResult,
}

local ScoreService = {}

-- Fires (player, landing) after a clean landing earns points.
ScoreService.scored = Signal.new() :: Signal.Signal<Player, ScoredLanding>

-- Fires (player) when a player crashes a landing.
ScoreService.crashed = Signal.new() :: Signal.Signal<Player>

local combos: { [Player]: Combo } = {}
local stuntEvent: RemoteEvent

local function onLanded(result: StuntDetector.StuntResult)
	local player = result.player
	if player.Parent ~= Players then
		return
	end

	local now = os.clock()
	local combo = combos[player] or { chain = 0, lastLanding = -math.huge }
	combos[player] = combo

	if result.flagged then
		combo.chain = 0 -- failed a physics check: no points, combo lost
		return
	end

	if not result.clean then
		combo.chain = 0
		ScoreService.crashed:fire(player)
		stuntEvent:FireClient(player, {
			crashed = true,
			tricks = {},
			points = 0,
			multiplier = 1,
			total = PlayerData.getScore(player),
		})
		return
	end

	local scored = TrickScorer.score(result)
	if scored.points <= 0 then
		return -- a small bump: no popup, combo untouched
	end

	local takeoff = now - result.airtime
	if takeoff - combo.lastLanding <= Config.Scoring.ComboWindow then
		combo.chain += 1
	else
		combo.chain = 1
	end
	combo.lastLanding = now

	local multiplier = math.min(combo.chain, Config.Scoring.MaxMultiplier)
	local points = scored.points * multiplier
	local total = PlayerData.addPoints(player, points, MonetizationService.coinMultiplier(player))
		or PlayerData.getScore(player)

	stuntEvent:FireClient(player, {
		crashed = false,
		tricks = scored.tricks,
		points = points,
		multiplier = multiplier,
		total = total,
		comboWindow = Config.Scoring.ComboWindow,
	})
	ScoreService.scored:fire(player, {
		points = points,
		multiplier = multiplier,
		tricks = scored.tricks,
		result = result,
	})
end

function ScoreService.start()
	stuntEvent = Remotes.event("StuntEvent") -- server -> client only
	stuntEvent.OnServerEvent:Connect(function() end) -- ignore anything clients send

	StuntDetector.onLanded(onLanded)

	Players.PlayerRemoving:Connect(function(player)
		combos[player] = nil
	end)
end

return ScoreService
