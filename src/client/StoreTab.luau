--!strict
-- Garage tab: Robux store. Game passes and coin packs open Roblox's own
-- purchase prompt; the server grants everything (see MonetizationService).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UiKit = require(script.Parent.UiKit)

export type Context = {
	setStatus: (ok: boolean, message: string) -> (),
	getCoins: () -> number,
}

local StoreTab = {}

local player = Players.LocalPlayer
local ROBUX_COLOR = Color3.fromRGB(0, 170, 90)

-- Fills in the real price when Roblox can tell us; keeps the hint otherwise.
local function fetchPrice(id: number, infoType: Enum.InfoType, onPrice: (number) -> ())
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(id, infoType)
		end)
		if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
			onPrice(info.PriceInRobux)
		end
	end)
end

local function header(parent: Instance, order: number, text: string)
	UiKit.text(parent, {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 26),
		Text = text,
		TextColor3 = UiKit.AccentColor,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

local function card(parent: Instance, order: number, height: number): Frame
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -8, 0, height)
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
	frame.Parent = parent
	UiKit.corner(frame, 10)
	return frame
end

function StoreTab.build(container: Frame, _ctx: Context): () -> ()
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = container
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local refreshers: { () -> () } = {}
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	header(scroll, nextOrder(), "Game Passes")
	for _, name in Config.Monetization.PassOrder do
		local pass = (Config.Monetization.GamePasses :: any)[name]
		local frame = card(scroll, nextOrder(), 70)
		UiKit.text(frame, {
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(0.62, -10, 0, 26),
			Text = pass.name,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		UiKit.text(frame, {
			Position = UDim2.fromOffset(10, 34),
			Size = UDim2.new(0.62, -10, 0, 30),
			Text = pass.description,
			TextColor3 = UiKit.MutedTextColor,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
		})
		local button = UiKit.button(frame, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0.34, 0, 0, 44),
		})
		local price = pass.priceHint
		if pass.id > 0 then
			fetchPrice(pass.id, Enum.InfoType.GamePass, function(robux)
				price = robux
				for _, fn in refreshers do
					fn()
				end
			end)
		end

		table.insert(refreshers, function()
			if player:GetAttribute("Pass_" .. name) == true then
				button.Text = "Owned"
				button.BackgroundColor3 = UiKit.DisabledColor
			elseif pass.id <= 0 then
				button.Text = "Coming soon"
				button.BackgroundColor3 = UiKit.DisabledColor
			else
				button.Text = "R$ " .. price
				button.BackgroundColor3 = ROBUX_COLOR
			end
		end)
		button.Activated:Connect(function()
			if pass.id > 0 and player:GetAttribute("Pass_" .. name) ~= true then
				MarketplaceService:PromptGamePassPurchase(player, pass.id)
			end
		end)
		player:GetAttributeChangedSignal("Pass_" .. name):Connect(function()
			for _, fn in refreshers do
				fn()
			end
		end)
	end

	header(scroll, nextOrder(), "Coins")
	for _, pack in Config.Monetization.CoinPacks do
		local frame = card(scroll, nextOrder(), 56)
		UiKit.text(frame, {
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(0.62, -10, 0, 24),
			Text = string.format("%s  -  %d coins", pack.name, pack.coins),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		UiKit.text(frame, {
			Position = UDim2.fromOffset(10, 32),
			Size = UDim2.new(0.62, -10, 0, 18),
			Text = (pack :: any).tag or "",
			TextColor3 = UiKit.AccentColor,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local button = UiKit.button(frame, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0.34, 0, 0, 40),
		})
		local price = pack.priceHint
		if pack.id > 0 then
			fetchPrice(pack.id, Enum.InfoType.Product, function(robux)
				price = robux
				for _, fn in refreshers do
					fn()
				end
			end)
		end
		table.insert(refreshers, function()
			if pack.id <= 0 then
				button.Text = "Coming soon"
				button.BackgroundColor3 = UiKit.DisabledColor
			else
				button.Text = "R$ " .. price
				button.BackgroundColor3 = ROBUX_COLOR
			end
		end)
		button.Activated:Connect(function()
			if pack.id > 0 then
				MarketplaceService:PromptProductPurchase(player, pack.id)
			end
		end)
	end

	return function()
		for _, fn in refreshers do
			fn()
		end
	end
end

return StoreTab
