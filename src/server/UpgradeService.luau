--!strict
-- Handles the BuyUpgrade remote and gives other modules each player's
-- upgrade multipliers. Every purchase is checked on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local UpgradeService = {}

local lastRequest: { [Player]: number } = {}

function UpgradeService.multiplier(player: Player, name: string): number
	return Upgrades.multiplier(name, PlayerData.getUpgradeLevel(player, name))
end

local function onBuyUpgrade(player: Player, name: unknown, ...: unknown): (boolean, string)
	if select("#", ...) > 0 or typeof(name) ~= "string" or not Upgrades.isValid(name) then
		return false, "Invalid upgrade."
	end
	local now = os.clock()
	local last = lastRequest[player]
	if last and now - last < Config.Remotes.BuyUpgradeCooldown then
		return false, "Slow down!"
	end
	lastRequest[player] = now

	if not PlayerData.isLoaded(player) then
		return false, "Your data is still loading."
	end
	local level = PlayerData.getUpgradeLevel(player, name)
	local cost = Upgrades.nextCost(name, level)
	if not cost then
		return false, "Already maxed out."
	end
	if PlayerData.getCoins(player) < cost then
		return false, "Not enough coins."
	end
	if not PlayerData.buyUpgradeLevel(player, name, cost) then
		return false, "Purchase failed."
	end
	return true, "Upgraded!"
end

function UpgradeService.start()
	Remotes.func("BuyUpgrade").OnServerInvoke = onBuyUpgrade
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return UpgradeService
