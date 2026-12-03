--!strict
-- Daily challenges panel (C / DPadUp or the "Daily" button) and a toast when
-- one is completed. The server tracks progress and pays the rewards.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent.UiKit)

type Item = {
	id: string,
	text: string,
	target: number,
	reward: number,
	progress: number,
	done: boolean,
}
type State = {
	items: { Item },
	resetsIn: number,
	completed: { { text: string, reward: number } }?,
}

local ChallengesUi = {}

local player = Players.LocalPlayer

function ChallengesUi.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local getChallenges = remotes:WaitForChild("GetChallenges") :: RemoteFunction
	local challengeEvent = remotes:WaitForChild("ChallengeEvent") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "ChallengesUi"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local openButton = UiKit.button(gui, {
		Name = "OpenChallenges",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -124),
		Size = UDim2.fromOffset(130, 44),
		Text = "Daily (C)",
		BackgroundColor3 = Color3.fromRGB(70, 130, 220),
	})

	local panel = UiKit.panel(gui, "Panel", Vector2.new(420, 330))
	UiKit.text(panel, {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -72, 0, 34),
		Text = "Daily Challenges",
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local closeButton = UiKit.button(panel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(36, 36),
		Text = "X",
		BackgroundColor3 = UiKit.BadColor,
	})
	local resetLabel = UiKit.text(panel, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -10),
		Size = UDim2.new(1, -32, 0, 22),
		TextColor3 = UiKit.MutedTextColor,
	})
	local list = Instance.new("Frame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(16, 56)
	list.Size = UDim2.new(1, -32, 1, -96)
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local toast = UiKit.text(gui, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 136),
		Size = UDim2.fromOffset(460, 34),
		TextColor3 = UiKit.GoodColor,
		TextStrokeTransparency = 0.3,
		TextTransparency = 1,
	})

	local resetAt = os.clock()

	local function render(state: State)
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for index, item in state.items do
			local row = Instance.new("Frame")
			row.LayoutOrder = index
			row.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
			row.Size = UDim2.new(1, 0, 0, 62)
			row.Parent = list
			UiKit.corner(row, 10)

			UiKit.text(row, {
				Position = UDim2.fromOffset(10, 6),
				Size = UDim2.new(0.7, -10, 0, 24),
				Text = item.text,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			UiKit.text(row, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 6),
				Size = UDim2.new(0.3, -10, 0, 24),
				Text = if item.done then "Done!" else "+" .. item.reward .. " coins",
				TextColor3 = if item.done then UiKit.GoodColor else UiKit.AccentColor,
				TextXAlignment = Enum.TextXAlignment.Right,
			})

			local bar = Instance.new("Frame")
			bar.Position = UDim2.fromOffset(10, 38)
			bar.Size = UDim2.new(1, -20, 0, 14)
			bar.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
			bar.Parent = row
			UiKit.corner(bar, 7)
			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(math.clamp(item.progress / item.target, 0, 1), 1)
			fill.BackgroundColor3 = if item.done then UiKit.GoodColor else Color3.fromRGB(70, 130, 220)
			fill.Parent = bar
			UiKit.corner(fill, 7)
		end
		resetAt = os.clock() + state.resetsIn

		for _, done in state.completed or {} do
			toast.Text = string.format("Challenge complete: %s  +%d coins", done.text, done.reward)
			toast.TextTransparency = 0
			toast.TextStrokeTransparency = 0.3
			TweenService:Create(
				toast,
				TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 2.5),
				{ TextTransparency = 1, TextStrokeTransparency = 1 }
			):Play()
		end
	end

	local function updateResetLabel()
		local left = math.max(0, math.floor(resetAt - os.clock()))
		resetLabel.Text = string.format("New challenges in %dh %02dm", left // 3600, (left % 3600) // 60)
	end

	local function toggle()
		panel.Visible = not panel.Visible
		updateResetLabel()
	end
	openButton.Activated:Connect(toggle)
	closeButton.Activated:Connect(function()
		panel.Visible = false
	end)
	ContextActionService:BindAction("ToggleChallenges", function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			toggle()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.C, Enum.KeyCode.DPadUp)

	challengeEvent.OnClientEvent:Connect(function(state: State)
		render(state)
		updateResetLabel()
	end)

	task.spawn(function()
		local ok, state = pcall(function()
			return getChallenges:InvokeServer()
		end)
		if ok and typeof(state) == "table" then
			render(state)
		end
		while true do
			updateResetLabel()
			task.wait(30)
		end
	end)
end

return ChallengesUi
