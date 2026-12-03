--!strict
-- Scores clean landings, runs per-player combos and tells the driver's HUD.
-- A clean landing adds its points times the combo multiplier. Taking off
-- again within Config.Scoring.ComboWindow of a clean landing grows the
-- multiplier; a crash landing resets it and scores nothing.
-- The running total lives in the player's "StuntScore" attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local StuntDetector = require(script.Parent.StuntDetector)
local TrickScorer = require(script.Parent.TrickScorer)

type Combo = {
	chain: number, -- clean landings in a row
	lastLanding: number, -- os.clock() of the last clean landing
}

local ScoreService = {}

local combos: { [Player]: Combo } = {}
local stuntEvent: RemoteEvent

function ScoreService.getScore(player: Player): number
	local value = player:GetAttribute("StuntScore")
	return if typeof(value) == "number" then value else 0
end

local function onLanded(result: StuntDetector.StuntResult)
	local player = result.player
	if player.Parent ~= Players then
		return
	end

	local now = os.clock()
	local combo = combos[player] or { chain = 0, lastLanding = -math.huge }
	combos[player] = combo

	if not result.clean then
		combo.chain = 0
		stuntEvent:FireClient(player, {
			crashed = true,
			tricks = {},
			points = 0,
			multiplier = 1,
			total = ScoreService.getScore(player),
		})
		return
	end

	local takeoff = now - result.airtime
	if takeoff - combo.lastLanding <= Config.Scoring.ComboWindow then
		combo.chain += 1
	else
		combo.chain = 1
	end
	combo.lastLanding = now

	local scored = TrickScorer.score(result)
	local multiplier = math.min(combo.chain, Config.Scoring.MaxMultiplier)
	local points = scored.points * multiplier
	local total = ScoreService.getScore(player) + points
	player:SetAttribute("StuntScore", total)

	stuntEvent:FireClient(player, {
		crashed = false,
		tricks = scored.tricks,
		points = points,
		multiplier = multiplier,
		total = total,
		comboWindow = Config.Scoring.ComboWindow,
	})
end

function ScoreService.start()
	stuntEvent = Remotes.event("StuntEvent") -- server -> client only
	stuntEvent.OnServerEvent:Connect(function() end) -- ignore anything clients send

	StuntDetector.onLanded(onLanded)

	local function onPlayerAdded(player: Player)
		player:SetAttribute("StuntScore", 0)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		combos[player] = nil
	end)
end

return ScoreService
