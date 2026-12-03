--!strict
-- The Garage window: tabs for upgrades and paints (more tabs plug in later).
-- Opens with the Shop button or B / ButtonX. The server decides every purchase.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local PaintTab = require(script.Parent.PaintTab)
local StoreTab = require(script.Parent.StoreTab)
local UiKit = require(script.Parent.UiKit)
local UpgradesTab = require(script.Parent.UpgradesTab)

export type Context = {
	setStatus: (ok: boolean, message: string) -> (),
	getCoins: () -> number,
}
type TabBuilder = (container: Frame, ctx: Context) -> () -> ()

local ShopUi = {}

local player = Players.LocalPlayer

local tabs: { { name: string, build: TabBuilder } } = {
	{ name = "Upgrades", build = UpgradesTab.build },
	{ name = "Paint", build = PaintTab.build },
	{ name = "Store", build = StoreTab.build },
}

-- Lets other modules add a tab (e.g. the Robux store) before start().
function ShopUi.addTab(name: string, build: TabBuilder)
	table.insert(tabs, { name = name, build = build })
end

local function getCoins(): number
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	return if coins and coins:IsA("IntValue") then coins.Value else 0
end

local openFn: ((string?) -> ())? = nil

-- Opens the Garage, optionally on a named tab.
function ShopUi.open(tabName: string?)
	if openFn then
		openFn(tabName)
	end
end

function ShopUi.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ShopUi"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local openButton = UiKit.button(gui, {
		Name = "OpenShop",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.fromOffset(130, 44),
		Text = "Garage (B)",
	})

	local panel = UiKit.panel(gui, "Panel", Vector2.new(480, 440))

	UiKit.text(panel, {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(0.5, -16, 0, 34),
		Text = "Garage",
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local coinsLabel = UiKit.text(panel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -56, 0, 14),
		Size = UDim2.new(0.4, 0, 0, 26),
		TextColor3 = UiKit.AccentColor,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local closeButton = UiKit.button(panel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(36, 36),
		Text = "X",
		BackgroundColor3 = UiKit.BadColor,
	})
	local status = UiKit.text(panel, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -8),
		Size = UDim2.new(1, -32, 0, 22),
		Text = "",
	})

	local tabBar = Instance.new("Frame")
	tabBar.BackgroundTransparency = 1
	tabBar.Position = UDim2.fromOffset(16, 52)
	tabBar.Size = UDim2.new(1, -32, 0, 34)
	tabBar.Parent = panel
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabBar

	local ctx: Context = {
		setStatus = function(ok: boolean, message: string)
			status.Text = message
			status.TextColor3 = if ok then UiKit.GoodColor else UiKit.BadColor
		end,
		getCoins = getCoins,
	}

	local pages: { [string]: { frame: Frame, button: TextButton, refresh: () -> () } } = {}
	local currentTab = tabs[1].name

	local function refresh()
		coinsLabel.Text = "Coins: " .. getCoins()
		for name, page in pages do
			local active = name == currentTab
			page.frame.Visible = active
			page.button.BackgroundColor3 = if active then Color3.fromRGB(70, 130, 220) else UiKit.DisabledColor
			if active then
				page.refresh()
			end
		end
	end

	for index, tab in tabs do
		local frame = Instance.new("Frame")
		frame.Name = tab.name
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromOffset(16, 96)
		frame.Size = UDim2.new(1, -32, 1, -132)
		frame.Visible = false
		frame.Parent = panel

		local button = UiKit.button(tabBar, {
			LayoutOrder = index,
			Size = UDim2.new(0, 110, 1, 0),
			Text = tab.name,
		})
		button.Activated:Connect(function()
			currentTab = tab.name
			status.Text = ""
			refresh()
		end)
		pages[tab.name] = { frame = frame, button = button, refresh = tab.build(frame, ctx) }
	end

	local function setOpen(open: boolean, tabName: string?)
		if tabName and pages[tabName] then
			currentTab = tabName
		end
		panel.Visible = open
		status.Text = ""
		refresh()
	end
	openFn = function(tabName: string?)
		setOpen(true, tabName)
	end

	openButton.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	closeButton.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("ToggleShop", function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			setOpen(not panel.Visible)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.B, Enum.KeyCode.ButtonX)

	-- Keep prices and the coin count fresh while the window is open.
	task.spawn(function()
		local coins = player:WaitForChild("leaderstats"):WaitForChild("Coins") :: IntValue
		coins.Changed:Connect(refresh)
		refresh()
	end)
	refresh()
end

return ShopUi
