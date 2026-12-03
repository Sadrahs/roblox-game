--!strict
-- Garage tab: unlock paints with coins and equip them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Paints = require(ReplicatedStorage.Shared.Paints)
local UiKit = require(script.Parent.UiKit)

export type Context = {
	setStatus: (ok: boolean, message: string) -> (),
	getCoins: () -> number,
}

local PaintTab = {}

local player = Players.LocalPlayer

function PaintTab.build(container: Frame, ctx: Context): () -> ()
	local paintAction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PaintAction") :: RemoteFunction

	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = container

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(128, 120)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	local refreshers: { () -> () } = {}
	local busy = false

	for index, paint in Paints.list() do
		local cell = Instance.new("Frame")
		cell.Name = paint.id
		cell.LayoutOrder = index
		cell.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
		cell.Parent = scroll
		UiKit.corner(cell, 10)

		local swatch = Instance.new("Frame")
		swatch.AnchorPoint = Vector2.new(0.5, 0)
		swatch.Position = UDim2.new(0.5, 0, 0, 8)
		swatch.Size = UDim2.fromOffset(56, 36)
		swatch.BackgroundColor3 = paint.color
		swatch.Parent = cell
		UiKit.corner(swatch, 8)

		UiKit.text(cell, {
			Position = UDim2.fromOffset(6, 48),
			Size = UDim2.new(1, -12, 0, 22),
			Text = paint.name,
		})
		local button = UiKit.button(cell, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.new(1, -16, 0, 34),
		})

		local function current(): (boolean, boolean)
			local owned = Paints.parseOwned(player:GetAttribute("PaintsOwned"))
			return owned[paint.id] == true, player:GetAttribute("Paint") == paint.id
		end

		table.insert(refreshers, function()
			local owned, equipped = current()
			if equipped then
				button.Text = "Equipped"
				button.BackgroundColor3 = UiKit.DisabledColor
			elseif owned then
				button.Text = "Equip"
				button.BackgroundColor3 = Color3.fromRGB(70, 130, 220)
			elseif paint.vip then
				local isVip = player:GetAttribute("Pass_VIP") == true
				button.Text = if isVip then "Unlock" else "VIP only"
				button.BackgroundColor3 = if isVip then UiKit.GoodColor else UiKit.AccentColor
			else
				button.Text = paint.cost .. " coins"
				button.BackgroundColor3 = if ctx.getCoins() >= paint.cost then UiKit.GoodColor else UiKit.DisabledColor
			end
		end)

		button.Activated:Connect(function()
			local owned, equipped = current()
			if busy or equipped then
				return
			end
			busy = true
			ctx.setStatus(UiKit.invoke(paintAction, if owned then "equip" else "buy", paint.id))
			busy = false
		end)
	end

	local function refresh()
		for _, fn in refreshers do
			fn()
		end
	end
	player:GetAttributeChangedSignal("PaintsOwned"):Connect(refresh)
	player:GetAttributeChangedSignal("Paint"):Connect(refresh)
	player:GetAttributeChangedSignal("Pass_VIP"):Connect(refresh)
	return refresh
end

return PaintTab
