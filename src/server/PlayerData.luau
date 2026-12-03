--!strict
-- Loads, holds and saves each player's persistent data (score, coins, upgrades).
-- DataStore calls are wrapped in pcall with retries. If a load fails the
-- session still works but is never saved, so good data isn't overwritten.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Leaderstats = require(script.Parent.Leaderstats)
local Paints = require(ReplicatedStorage.Shared.Paints)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

export type Data = {
	version: number,
	score: number,
	coins: number,
	upgrades: { [string]: number },
	paints: { [string]: boolean }, -- owned paint ids
	paint: string, -- equipped paint id
	bestRun: number, -- best Stunt Run score
	challenges: ChallengeData,
	receipts: { [string]: number }, -- developer product PurchaseId -> os.time() granted
	loginDay: number, -- UTC day of the last login reward
	loginStreak: number, -- consecutive days played
	tutorialDone: boolean,
}

export type ChallengeData = {
	day: number, -- UTC day number these challenges belong to
	progress: { [string]: number },
	claimed: { [string]: boolean },
}

type Session = {
	data: Data,
	canSave: boolean,
	pointRemainder: number, -- points not yet converted into a coin
	coinFraction: number, -- leftover fraction from coin multipliers
}

local DATA_VERSION = 1

local PlayerData = {}

local sessions: { [Player]: Session } = {}
local pendingSaves = 0
local store: DataStore? = nil

local function defaultData(): Data
	local upgrades: { [string]: number } = {}
	for _, name in Config.UpgradeOrder do
		upgrades[name] = 0
	end
	return {
		version = DATA_VERSION,
		score = 0,
		coins = 0,
		upgrades = upgrades,
		paints = { [Config.DefaultPaint] = true },
		paint = Config.DefaultPaint,
		bestRun = 0,
		challenges = { day = 0, progress = {}, claimed = {} },
		receipts = {},
		loginDay = 0,
		loginStreak = 0,
		tutorialDone = false,
	}
end

local function sanitize(raw: any): Data
	local data = defaultData()
	if typeof(raw) == "table" then
		if typeof(raw.score) == "number" and raw.score >= 0 then
			data.score = math.floor(raw.score)
		end
		if typeof(raw.coins) == "number" and raw.coins >= 0 then
			data.coins = math.floor(raw.coins)
		end
		if typeof(raw.upgrades) == "table" then
			for name in data.upgrades do
				local level = raw.upgrades[name]
				if typeof(level) == "number" then
					data.upgrades[name] = math.clamp(math.floor(level), 0, Upgrades.maxLevel(name))
				end
			end
		end
		if typeof(raw.paints) == "table" then
			for id, owned in raw.paints do
				if typeof(id) == "string" and owned == true and Paints.get(id) then
					data.paints[id] = true
				end
			end
		end
		if typeof(raw.paint) == "string" and data.paints[raw.paint] then
			data.paint = raw.paint
		end
		if typeof(raw.bestRun) == "number" and raw.bestRun >= 0 then
			data.bestRun = math.floor(raw.bestRun)
		end
		if typeof(raw.loginDay) == "number" and typeof(raw.loginStreak) == "number" then
			data.loginDay = math.floor(raw.loginDay)
			data.loginStreak = math.max(0, math.floor(raw.loginStreak))
		end
		if raw.tutorialDone == true then
			data.tutorialDone = true
		end
		if typeof(raw.receipts) == "table" then
			for id, time in raw.receipts do
				if typeof(id) == "string" and typeof(time) == "number" then
					data.receipts[id] = time
				end
			end
		end
		local rawChallenges = raw.challenges
		if typeof(rawChallenges) == "table" and typeof(rawChallenges.day) == "number" then
			data.challenges.day = math.floor(rawChallenges.day)
			if typeof(rawChallenges.progress) == "table" then
				for id, value in rawChallenges.progress do
					if typeof(id) == "string" and typeof(value) == "number" and value >= 0 then
						data.challenges.progress[id] = value
					end
				end
			end
			if typeof(rawChallenges.claimed) == "table" then
				for id, value in rawChallenges.claimed do
					if typeof(id) == "string" and value == true then
						data.challenges.claimed[id] = true
					end
				end
			end
		end
	end
	return data
end

local function deepCopy<T>(value: T): T
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value :: any do
		copy[k] = deepCopy(v)
	end
	return copy :: any
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T?)
	local delay = Config.Data.RetryDelay
	for attempt = 1, Config.Data.MaxRetries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(string.format("[PlayerData] %s failed (attempt %d): %s", label, attempt, tostring(result)))
		if attempt < Config.Data.MaxRetries then
			task.wait(delay)
			delay *= 2
		end
	end
	return false, nil
end

local function keyFor(player: Player): string
	return Config.Data.KeyPrefix .. player.UserId
end

local function publish(player: Player, data: Data)
	Leaderstats.set(player, "Score", data.score)
	Leaderstats.set(player, "Coins", data.coins)
	player:SetAttribute("StuntScore", data.score) -- read by the client HUD
	for name, level in data.upgrades do
		player:SetAttribute(Upgrades.attributeName(name), level) -- read by the shop UI
	end
	local owned: { string } = {}
	for id in data.paints do
		table.insert(owned, id)
	end
	table.sort(owned)
	player:SetAttribute("PaintsOwned", table.concat(owned, ","))
	player:SetAttribute("Paint", data.paint)
	player:SetAttribute("BestRun", data.bestRun)
	player:SetAttribute("NewPlayer", not data.tutorialDone) -- read by the tutorial hints
end

local function load(player: Player)
	Leaderstats.create(player)

	local session: Session = { data = defaultData(), canSave = false, pointRemainder = 0, coinFraction = 0 }
	local activeStore = store
	if activeStore then
		local ok, raw = withRetries("load " .. player.UserId, function()
			return activeStore:GetAsync(keyFor(player))
		end)
		if ok then
			session.data = sanitize(raw)
			session.canSave = true
		else
			warn("[PlayerData] Using temporary data for " .. player.Name .. "; it will not be saved.")
		end
	end

	if player.Parent ~= Players then
		return -- left while loading
	end
	sessions[player] = session
	publish(player, session.data)
	PlayerData.loaded:fire(player, session.data)
end

local function save(player: Player, session: Session): boolean
	local activeStore = store
	if not activeStore or not session.canSave then
		return false
	end
	pendingSaves += 1
	local snapshot: Data = deepCopy(session.data)
	local ok = withRetries("save " .. player.UserId, function()
		return activeStore:UpdateAsync(keyFor(player), function()
			return snapshot
		end)
	end)
	pendingSaves -= 1
	return ok
end

function PlayerData.isLoaded(player: Player): boolean
	return sessions[player] ~= nil
end

-- Fires (player, data) once a player's data has loaded.
PlayerData.loaded = Signal.new() :: Signal.Signal<Player, Data>

-- Fires (player, data) as a player leaves, before their final save.
PlayerData.leaving = Signal.new() :: Signal.Signal<Player, Data>

-- The player's live data, or nil if not loaded. Treat it as read-only and
-- make changes through PlayerData.update so the client gets told.
function PlayerData.get(player: Player): Data?
	local session = sessions[player]
	return if session then session.data else nil
end

-- Changes a player's data in place, then publishes it to leaderstats and
-- attributes. Returns false if the player's data isn't loaded.
function PlayerData.update(player: Player, mutate: (Data) -> ()): boolean
	local session = sessions[player]
	if not session then
		return false
	end
	mutate(session.data)
	publish(player, session.data)
	return true
end

-- True if this session's data came from the DataStore and will be saved.
function PlayerData.canSave(player: Player): boolean
	local session = sessions[player]
	return session ~= nil and session.canSave
end

-- Saves right away (yields). Returns true only if the save succeeded.
function PlayerData.saveNow(player: Player): boolean
	local session = sessions[player]
	return session ~= nil and save(player, session)
end

-- Adds stunt points to the player's score and converts them into coins,
-- scaled by coinMultiplier (perks like 2x Coins). Returns the new score, or
-- nil if the player's data isn't loaded yet.
function PlayerData.addPoints(player: Player, points: number, coinMultiplier: number?): number?
	local session = sessions[player]
	if not session or points <= 0 then
		return nil
	end
	points = math.floor(points)
	session.data.score += points

	local perCoin = Config.Data.PointsPerCoin
	local pool = session.pointRemainder + points
	session.pointRemainder = pool % perCoin
	local exact = (pool // perCoin) * (coinMultiplier or 1) + session.coinFraction
	local whole = math.floor(exact)
	session.coinFraction = exact - whole
	session.data.coins += whole

	publish(player, session.data)
	return session.data.score
end

function PlayerData.getScore(player: Player): number
	local session = sessions[player]
	return if session then session.data.score else 0
end

function PlayerData.getCoins(player: Player): number
	local session = sessions[player]
	return if session then session.data.coins else 0
end

function PlayerData.getUpgradeLevel(player: Player, name: string): number
	local session = sessions[player]
	return if session then session.data.upgrades[name] or 0 else 0
end

-- Spends coins and raises an upgrade by one level in a single step.
-- Callers must check the price and level first; this re-checks anyway.
function PlayerData.buyUpgradeLevel(player: Player, name: string, cost: number): boolean
	local session = sessions[player]
	if not session or cost < 0 or session.data.coins < cost then
		return false
	end
	local level = session.data.upgrades[name]
	if level == nil or level >= Upgrades.maxLevel(name) then
		return false
	end
	session.data.coins -= cost
	session.data.upgrades[name] = level + 1
	publish(player, session.data)
	return true
end

function PlayerData.start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Data.StoreName)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStores unavailable; progress will not be saved: " .. tostring(result))
	end

	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.defer(load, player) -- after every service has connected to PlayerData.loaded
	end

	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		sessions[player] = nil
		if session then
			PlayerData.leaving:fire(player, session.data)
			save(player, session)
		end
	end)

	game:BindToClose(function()
		for player, session in sessions do
			task.spawn(save, player, session)
		end
		local deadline = os.clock() + 25
		while pendingSaves > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Data.AutosaveInterval)
			for player, session in sessions do
				task.spawn(save, player, session)
			end
		end
	end)
end

return PlayerData
