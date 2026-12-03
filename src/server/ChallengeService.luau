--!strict
-- Daily challenges. Each UTC day the same Config.Challenges.PerDay challenges
-- are picked for everyone. Progress comes from scored landings and Stunt
-- Runs; finishing one pays its coins right away.
-- Remotes: GetChallenges (RemoteFunction, no payload) returns the state;
--          ChallengeEvent (server -> client) pushes updates and completions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local ScoreService = require(script.Parent.ScoreService)
local StuntRunService = require(script.Parent.StuntRunService)

type Challenge = {
	id: string,
	text: string,
	kind: string,
	target: number,
	reward: number,
}

local ChallengeService = {}

local MAX_KINDS = { maxMultiplier = true, runScore = true, multiFlip = true }
local SECONDS_PER_DAY = 86400

local challengeEvent: RemoteEvent
local cachedDay = -1
local cachedToday: { Challenge } = {}

local function today(): number
	return os.time() // SECONDS_PER_DAY
end

-- The day's challenges, picked with a day-seeded shuffle.
local function challengesFor(day: number): { Challenge }
	if day == cachedDay then
		return cachedToday
	end
	local pool = table.clone(Config.Challenges.Pool) :: { Challenge }
	local rng = Random.new(day * 7919 + 17)
	for i = #pool, 2, -1 do
		local j = rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local picked: { Challenge } = {}
	for i = 1, math.min(Config.Challenges.PerDay, #pool) do
		table.insert(picked, pool[i])
	end
	cachedDay = day
	cachedToday = picked
	return picked
end

-- Resets a player's challenge progress when the day has changed.
local function ensureToday(player: Player)
	local data = PlayerData.get(player)
	local day = today()
	if data and data.challenges.day ~= day then
		PlayerData.update(player, function(d)
			d.challenges = { day = day, progress = {}, claimed = {} }
		end)
	end
end

local function stateFor(player: Player)
	local data = PlayerData.get(player)
	local items = {}
	for _, challenge in challengesFor(today()) do
		local progress = if data then data.challenges.progress[challenge.id] or 0 else 0
		table.insert(items, {
			id = challenge.id,
			text = challenge.text,
			target = challenge.target,
			reward = challenge.reward,
			progress = math.min(progress, challenge.target),
			done = data ~= nil and data.challenges.claimed[challenge.id] == true,
		})
	end
	return {
		items = items,
		resetsIn = (today() + 1) * SECONDS_PER_DAY - os.time(),
	}
end

local function push(player: Player, completed: { Challenge }?)
	local state: any = stateFor(player)
	if completed and #completed > 0 then
		state.completed = {}
		for _, challenge in completed do
			table.insert(state.completed, { text = challenge.text, reward = challenge.reward })
		end
	end
	challengeEvent:FireClient(player, state)
end

-- Applies amounts per challenge kind, pays out finished challenges.
local function record(player: Player, amounts: { [string]: number })
	if not PlayerData.isLoaded(player) then
		return
	end
	ensureToday(player)
	local completed: { Challenge } = {}
	local changed = false

	PlayerData.update(player, function(d)
		for _, challenge in challengesFor(today()) do
			local amount = amounts[challenge.kind]
			if amount and amount > 0 and not d.challenges.claimed[challenge.id] then
				local current = d.challenges.progress[challenge.id] or 0
				local value = if MAX_KINDS[challenge.kind] then math.max(current, amount) else current + amount
				if value ~= current then
					d.challenges.progress[challenge.id] = value
					changed = true
				end
				if value >= challenge.target then
					d.challenges.claimed[challenge.id] = true
					d.coins += challenge.reward
					table.insert(completed, challenge)
				end
			end
		end
	end)

	if changed then
		push(player, completed)
	end
end

function ChallengeService.start()
	challengeEvent = Remotes.event("ChallengeEvent") -- server -> client only
	challengeEvent.OnServerEvent:Connect(function() end)

	local lastRequest: { [Player]: number } = {}
	Remotes.func("GetChallenges").OnServerInvoke = function(player: Player, ...: unknown)
		local now = os.clock()
		if select("#", ...) > 0 or (lastRequest[player] and now - lastRequest[player] < 1) then
			return nil
		end
		lastRequest[player] = now
		if PlayerData.isLoaded(player) then
			ensureToday(player)
		end
		return stateFor(player)
	end

	ScoreService.scored:connect(function(player, landing)
		local result = landing.result
		local flips = result.flips
		record(player, {
			backflips = math.max(flips, 0),
			frontflips = math.max(-flips, 0),
			rolls = math.abs(result.rolls),
			spins = math.abs(result.spins),
			bigAir = if result.airtime >= Config.Scoring.BigAirTime then 1 else 0,
			maxMultiplier = landing.multiplier,
			points = landing.points,
			cleanLandings = 1,
			multiFlip = if math.abs(flips) >= 2 then 1 else 0,
		})
	end)

	StuntRunService.finished:connect(function(player, score)
		record(player, { runScore = score })
	end)

	PlayerData.loaded:connect(function(player)
		ensureToday(player)
		push(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return ChallengeService
