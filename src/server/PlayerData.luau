--!strict
-- Loads, holds and saves each player's persistent data (score, coins, upgrades).
-- DataStore calls are wrapped in pcall with retries. If a load fails the
-- session still works but is never saved, so good data isn't overwritten.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Leaderstats = require(script.Parent.Leaderstats)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

type Data = {
	version: number,
	score: number,
	coins: number,
	upgrades: { [string]: number },
}

type Session = {
	data: Data,
	canSave: boolean,
	pointRemainder: number, -- points not yet converted into a coin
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
	return { version = DATA_VERSION, score = 0, coins = 0, upgrades = upgrades }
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
	end
	return data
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
end

local function load(player: Player)
	Leaderstats.create(player)

	local session: Session = { data = defaultData(), canSave = false, pointRemainder = 0 }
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
end

local function save(player: Player, session: Session)
	local activeStore = store
	if not activeStore or not session.canSave then
		return
	end
	pendingSaves += 1
	local snapshot: Data = table.clone(session.data)
	snapshot.upgrades = table.clone(session.data.upgrades)
	withRetries("save " .. player.UserId, function()
		return activeStore:UpdateAsync(keyFor(player), function()
			return snapshot
		end)
	end)
	pendingSaves -= 1
end

function PlayerData.isLoaded(player: Player): boolean
	return sessions[player] ~= nil
end

-- Adds stunt points to the player's score and converts them into coins.
-- Returns the new score, or nil if the player's data isn't loaded yet.
function PlayerData.addPoints(player: Player, points: number): number?
	local session = sessions[player]
	if not session or points <= 0 then
		return nil
	end
	points = math.floor(points)
	session.data.score += points

	local perCoin = Config.Data.PointsPerCoin
	local pool = session.pointRemainder + points
	session.data.coins += pool // perCoin
	session.pointRemainder = pool % perCoin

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
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		sessions[player] = nil
		if session then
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
