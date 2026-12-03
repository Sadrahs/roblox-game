--!strict
-- Game passes (2x Coins, VIP), coin packs (developer products) and the
-- Premium coin bonus. Nothing here gives power over other players.
--
-- Coin packs use the safe receipt pattern: the PurchaseId is recorded in the
-- player's data together with the coins, and Roblox is only told the
-- purchase is granted after that data has been saved. Retries of the same
-- PurchaseId never grant twice.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PaintService = require(script.Parent.PaintService)
local PlayerData = require(script.Parent.PlayerData)

type CoinPack = { id: number, name: string, coins: number, priceHint: number, tag: string? }

local MonetizationService = {}

local owned: { [Player]: { [string]: boolean } } = {}
local passNameById: { [number]: string } = {}
local packById: { [number]: CoinPack } = {}

for name, pass in Config.Monetization.GamePasses do
	if pass.id > 0 then
		passNameById[pass.id] = name
	end
end
for _, pack in Config.Monetization.CoinPacks :: { CoinPack } do
	if pack.id > 0 then
		packById[pack.id] = pack
	end
end

function MonetizationService.hasPass(player: Player, name: string): boolean
	local passes = owned[player]
	return passes ~= nil and passes[name] == true
end

-- Multiplier for coins earned from tricks.
function MonetizationService.coinMultiplier(player: Player): number
	local multiplier = if MonetizationService.hasPass(player, "DoubleCoins") then 2 else 1
	if player.MembershipType == Enum.MembershipType.Premium then
		multiplier *= 1 + Config.Monetization.PremiumCoinBonus
	end
	return multiplier
end

local function grantPass(player: Player, name: string)
	local passes = owned[player]
	if not passes then
		passes = {}
		owned[player] = passes
	end
	passes[name] = true
	player:SetAttribute("Pass_" .. name, true) -- read by the store UI and chat tags
end

local function checkPasses(player: Player)
	for id, name in passNameById do
		local ok, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if ok and result == true and player.Parent == Players then
			grantPass(player, name)
		elseif not ok then
			warn("[Monetization] pass check failed: " .. tostring(result))
		end
	end
end

local function pruneReceipts(receipts: { [string]: number })
	local ids: { string } = {}
	for id in receipts do
		table.insert(ids, id)
	end
	local limit = Config.Monetization.ReceiptHistoryLimit
	if #ids <= limit then
		return
	end
	table.sort(ids, function(a, b)
		return receipts[a] < receipts[b]
	end)
	for i = 1, #ids - limit do
		receipts[ids[i]] = nil
	end
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local pack = packById[info.ProductId]
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not pack or not player or not PlayerData.canSave(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox retries later
	end
	local purchaseId = tostring(info.PurchaseId)
	local data = PlayerData.get(player)
	if data and data.receipts[purchaseId] == nil then
		PlayerData.update(player, function(d)
			d.coins += pack.coins
			d.receipts[purchaseId] = os.time()
			pruneReceipts(d.receipts)
		end)
	end
	if PlayerData.saveNow(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService.start()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local name = passNameById[passId]
		if purchased and name then
			grantPass(player, name)
		end
	end)

	-- VIP paints need the VIP pass instead of coins.
	PaintService.setLockRule(function(player, paint)
		if paint.vip and not MonetizationService.hasPass(player, "VIP") then
			return "VIP only - get VIP in the Store tab."
		end
		return nil
	end)

	Players.PlayerAdded:Connect(checkPasses)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPasses, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
end

return MonetizationService
