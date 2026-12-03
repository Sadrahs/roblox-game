--!strict
-- Popup for the daily login streak: a row of day boxes with today's reward.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent.UiKit)

local DailyRewardUi = {}

local player = Players.LocalPlayer

function DailyRewardUi.start()
	local dailyReward = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DailyReward") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "DailyRewardUi"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = UiKit.panel(gui, "Panel", Vector2.new(520, 260))
	local title = UiKit.text(panel, {
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.new(1, -32, 0, 40),
		TextColor3 = UiKit.AccentColor,
	})
	local days = Instance.new("Frame")
	days.BackgroundTransparency = 1
	days.Position = UDim2.fromOffset(16, 64)
	days.Size = UDim2.new(1, -32, 0, 100)
	days.Parent = panel
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(1 / 7, -6, 1, 0)
	layout.CellPadding = UDim2.fromOffset(6, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = days

	local claim = UiKit.button(panel, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(200, 48),
		Text = "Awesome!",
	})
	claim.Activated:Connect(function()
		panel.Visible = false
	end)

	dailyReward.OnClientEvent:Connect(function(payload: { streak: number, reward: number, rewards: { number } })
		title.Text = string.format("Day %d streak!  +%d coins", payload.streak, payload.reward)
		for _, child in days:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		-- Show the 7-day cycle the player is in, highlighting today.
		local count = #payload.rewards
		local todayIndex = math.min(payload.streak, count)
		for i, amount in payload.rewards do
			local box = Instance.new("Frame")
			box.LayoutOrder = i
			box.BackgroundColor3 = if i < todayIndex
				then UiKit.DisabledColor
				elseif i == todayIndex then UiKit.GoodColor
				else Color3.fromRGB(40, 40, 52)
			box.Parent = days
			UiKit.corner(box, 8)
			UiKit.text(box, {
				Position = UDim2.fromScale(0, 0.08),
				Size = UDim2.fromScale(1, 0.35),
				Text = "Day " .. i,
			})
			UiKit.text(box, {
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromScale(1, 0.35),
				Text = tostring(amount),
				TextColor3 = UiKit.AccentColor,
			})
		end
		panel.Visible = true
	end)
end

return DailyRewardUi
