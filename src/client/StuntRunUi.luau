--!strict
-- Stunt Run HUD: start button (T / L1), countdown, timer, run score and the
-- result screen. The server runs the clock and the scoring.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local UiKit = require(script.Parent.UiKit)

type RunPayload = {
	phase: string,
	seconds: number?,
	duration: number?,
	score: number?,
	best: number?,
	newBest: boolean?,
	coins: number?,
}

local StuntRunUi = {}

local player = Players.LocalPlayer

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

function StuntRunUi.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local request = remotes:WaitForChild("StuntRunRequest") :: RemoteEvent
	local runEvent = remotes:WaitForChild("StuntRunEvent") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "StuntRunUi"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local startButton = UiKit.button(gui, {
		Name = "StartRun",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -70),
		Size = UDim2.fromOffset(130, 44),
		Text = "Stunt Run (T)",
		BackgroundColor3 = Color3.fromRGB(230, 120, 40),
	})

	local countdown = UiKit.text(gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromOffset(400, 120),
		TextColor3 = UiKit.AccentColor,
		TextStrokeTransparency = 0.2,
		Visible = false,
	})

	local timerLabel = UiKit.text(gui, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 60),
		Size = UDim2.fromOffset(180, 40),
		TextStrokeTransparency = 0.3,
		Visible = false,
	})
	local runScoreLabel = UiKit.text(gui, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 102),
		Size = UDim2.fromOffset(220, 30),
		TextColor3 = UiKit.AccentColor,
		TextStrokeTransparency = 0.3,
		Visible = false,
	})

	local resultPanel = UiKit.panel(gui, "Result", Vector2.new(380, 280))
	local resultTitle = UiKit.text(resultPanel, {
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.new(1, -32, 0, 40),
		Text = "Stunt Run complete!",
	})
	local resultBody = UiKit.text(resultPanel, {
		Position = UDim2.fromOffset(16, 62),
		Size = UDim2.new(1, -32, 0, 120),
		TextColor3 = UiKit.MutedTextColor,
	})
	local againButton = UiKit.button(resultPanel, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.new(0.5, -24, 0, 44),
		Text = "Run again",
	})
	local closeButton = UiKit.button(resultPanel, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0.5, -24, 0, 44),
		Text = "Close",
		BackgroundColor3 = UiKit.DisabledColor,
	})

	local running = false
	local endsAt: number? = nil

	local function requestStart()
		if not running then
			resultPanel.Visible = false
			request:FireServer()
		end
	end

	startButton.Activated:Connect(requestStart)
	againButton.Activated:Connect(requestStart)
	closeButton.Activated:Connect(function()
		resultPanel.Visible = false
	end)
	ContextActionService:BindAction("StartStuntRun", function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			requestStart()
		end
		return Enum.ContextActionResult.Sink
	end, false, Config.StuntRun.StartKey, Config.StuntRun.StartGamepad)

	local function setRunning(value: boolean)
		running = value
		startButton.Visible = not value
		timerLabel.Visible = value
		runScoreLabel.Visible = value
		if not value then
			endsAt = nil
		end
	end

	RunService.RenderStepped:Connect(function()
		if endsAt then
			local left = math.max(0, endsAt - os.clock())
			local seconds = math.ceil(left)
			timerLabel.Text = string.format("%d:%02d", seconds // 60, seconds % 60)
			timerLabel.TextColor3 = if left <= 10 then UiKit.BadColor else Color3.new(1, 1, 1)
		end
	end)

	runEvent.OnClientEvent:Connect(function(payload: RunPayload)
		if payload.phase == "countdown" then
			setRunning(true)
			resultPanel.Visible = false
			runScoreLabel.Text = "Run: 0"
			timerLabel.Text = string.format("%d:00", Config.StuntRun.Duration // 60)
			countdown.Visible = true
			task.spawn(function()
				for i = payload.seconds or 3, 1, -1 do
					if not running then
						break
					end
					countdown.Text = tostring(i)
					task.wait(1)
				end
			end)
		elseif payload.phase == "go" then
			countdown.Text = "GO!"
			endsAt = os.clock() + (payload.duration or Config.StuntRun.Duration)
			task.delay(1, function()
				if countdown.Text == "GO!" then
					countdown.Visible = false
				end
			end)
		elseif payload.phase == "score" then
			runScoreLabel.Text = "Run: " .. formatNumber(payload.score or 0)
		elseif payload.phase == "result" then
			setRunning(false)
			countdown.Visible = false
			local lines = {
				"Score: " .. formatNumber(payload.score or 0),
				"Best: " .. formatNumber(payload.best or 0),
				"+" .. tostring(payload.coins or 0) .. " coins",
			}
			resultTitle.Text = if payload.newBest then "NEW BEST!" else "Stunt Run complete!"
			resultTitle.TextColor3 = if payload.newBest then UiKit.AccentColor else Color3.new(1, 1, 1)
			resultBody.Text = table.concat(lines, "\n")
			resultPanel.Visible = true
		elseif payload.phase == "cancelled" then
			setRunning(false)
			countdown.Text = "Run cancelled"
			countdown.Visible = true
			task.delay(1.5, function()
				if not running then
					countdown.Visible = false
				end
			end)
		end
	end)
end

return StuntRunUi
