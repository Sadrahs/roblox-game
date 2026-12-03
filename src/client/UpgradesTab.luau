--!strict
-- Garage tab: buy Speed / Torque / Air Control levels with coins.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UiKit = require(script.Parent.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

export type Context = {
	setStatus: (ok: boolean, message: string) -> (),
	getCoins: () -> number,
}

local UpgradesTab = {}

local player = Players.LocalPlayer

local function getLevel(name: string): number
	local value = player:GetAttribute(Upgrades.attributeName(name))
	return if typeof(value) == "number" then value else 0
end

function UpgradesTab.build(container: Frame, ctx: Context): () -> ()
	local buyUpgrade = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteFunction
	local refreshers: { () -> () } = {}
	local busy = false

	for index, name in Config.UpgradeOrder do
		local def = (Config.Upgrades :: any)[name]
		local row = Instance.new("Frame")
		row.Name = name
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromOffset(0, (index - 1) * 64)
		row.Size = UDim2.new(1, 0, 0, 56)
		row.Parent = container

		local title = UiKit.text(row, {
			Size = UDim2.fromScale(0.6, 0.55),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local detail = UiKit.text(row, {
			Position = UDim2.fromScale(0, 0.55),
			Size = UDim2.fromScale(0.6, 0.4),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = UiKit.MutedTextColor,
		})
		local button = UiKit.button(row, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromScale(0.36, 0.8),
		})

		table.insert(refreshers, function()
			local level = getLevel(name)
			local max = Upgrades.maxLevel(name)
			local cost = Upgrades.nextCost(name, level)
			title.Text = string.format("%s  %d/%d", def.displayName, level, max)
			detail.Text = string.format("+%d%%", math.floor((Upgrades.multiplier(name, level) - 1) * 100 + 0.5))
			if cost then
				button.Text = cost .. " coins"
				button.BackgroundColor3 = if ctx.getCoins() >= cost then UiKit.GoodColor else UiKit.DisabledColor
			else
				button.Text = "MAX"
				button.BackgroundColor3 = UiKit.DisabledColor
			end
		end)

		button.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			ctx.setStatus(UiKit.invoke(buyUpgrade, name))
			busy = false
		end)
	end

	for _, name in Config.UpgradeOrder do
		player:GetAttributeChangedSignal(Upgrades.attributeName(name)):Connect(function()
			for _, fn in refreshers do
				fn()
			end
		end)
	end

	return function()
		for _, fn in refreshers do
			fn()
		end
	end
end

return UpgradesTab
