--!strict
-- Upgrade shop panel. Opens with the Shop button or B / ButtonX.
-- Purchases go through the BuyUpgrade remote; the server decides.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local ShopUi = {}

local player = Players.LocalPlayer

local FONT = Enum.Font.FredokaOne
local PANEL_COLOR = Color3.fromRGB(25, 25, 35)
local BUY_COLOR = Color3.fromRGB(60, 180, 90)
local DISABLED_COLOR = Color3.fromRGB(90, 90, 100)

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = FONT
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

local function getCoins(): number
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	return if coins and coins:IsA("IntValue") then coins.Value else 0
end

local function getLevel(name: string): number
	local value = player:GetAttribute(Upgrades.attributeName(name))
	return if typeof(value) == "number" then value else 0
end

function ShopUi.start()
	local buyUpgrade = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteFunction

	local gui = Instance.new("ScreenGui")
	gui.Name = "ShopUi"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local openButton = Instance.new("TextButton")
	openButton.Name = "OpenShop"
	openButton.AnchorPoint = Vector2.new(0, 1)
	openButton.Position = UDim2.new(0, 16, 1, -16)
	openButton.Size = UDim2.fromOffset(110, 44)
	openButton.BackgroundColor3 = BUY_COLOR
	openButton.Font = FONT
	openButton.Text = "Shop (B)"
	openButton.TextColor3 = Color3.new(1, 1, 1)
	openButton.TextScaled = true
	openButton.Parent = gui
	corner(openButton, 10)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(420, 330)
	panel.BackgroundColor3 = PANEL_COLOR
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(420, 330)
	constraint.Parent = panel

	text(panel, {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -32, 0, 36),
		Text = "Kart Upgrades",
	})
	local coinsLabel = text(panel, {
		Position = UDim2.fromOffset(16, 48),
		Size = UDim2.new(1, -32, 0, 24),
		TextColor3 = Color3.fromRGB(255, 210, 60),
	})
	local status = text(panel, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -10),
		Size = UDim2.new(1, -32, 0, 22),
		Text = "",
	})

	local refreshers: { () -> () } = {}
	local function refresh()
		coinsLabel.Text = "Coins: " .. getCoins()
		for _, fn in refreshers do
			fn()
		end
	end

	local busy = false
	for index, name in Config.UpgradeOrder do
		local def = (Config.Upgrades :: any)[name]
		local row = Instance.new("Frame")
		row.Name = name
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromOffset(16, 82 + (index - 1) * 64)
		row.Size = UDim2.new(1, -32, 0, 56)
		row.Parent = panel

		local title = text(row, {
			Size = UDim2.fromScale(0.6, 0.55),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local detail = text(row, {
			Position = UDim2.fromScale(0, 0.55),
			Size = UDim2.fromScale(0.6, 0.4),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(180, 180, 190),
		})
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(1, 0.5)
		button.Size = UDim2.fromScale(0.36, 0.8)
		button.Font = FONT
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextScaled = true
		button.Parent = row
		corner(button, 8)

		table.insert(refreshers, function()
			local level = getLevel(name)
			local max = Upgrades.maxLevel(name)
			local cost = Upgrades.nextCost(name, level)
			title.Text = string.format("%s  %d/%d", def.displayName, level, max)
			detail.Text = string.format("+%d%%", math.floor((Upgrades.multiplier(name, level) - 1) * 100 + 0.5))
			if cost then
				button.Text = cost .. " coins"
				button.BackgroundColor3 = if getCoins() >= cost then BUY_COLOR else DISABLED_COLOR
			else
				button.Text = "MAX"
				button.BackgroundColor3 = DISABLED_COLOR
			end
		end)

		button.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			local ok, okResult, message = pcall(function()
				return buyUpgrade:InvokeServer(name)
			end)
			status.Text = if ok and typeof(message) == "string" then message else "Shop unavailable, try again."
			status.TextColor3 = if ok and okResult == true then BUY_COLOR else Color3.fromRGB(255, 110, 110)
			busy = false
			refresh()
		end)
	end

	local function toggle()
		panel.Visible = not panel.Visible
		status.Text = ""
		refresh()
	end
	openButton.Activated:Connect(toggle)
	ContextActionService:BindAction("ToggleShop", function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			toggle()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.B, Enum.KeyCode.ButtonX)

	-- Keep the panel in sync with coins and levels changing from the server.
	local function watchCoins()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins") :: IntValue
		coins.Changed:Connect(refresh)
		refresh()
	end
	task.spawn(watchCoins)
	for _, name in Config.UpgradeOrder do
		player:GetAttributeChangedSignal(Upgrades.attributeName(name)):Connect(refresh)
	end
	refresh()
end

return ShopUi
