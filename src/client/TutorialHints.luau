--!strict
-- First-time player hints. Each step waits for the player to actually do the
-- thing (drive, jump, do a trick) before moving on. Runs only while the
-- player's NewPlayer attribute is true, then tells the server it's done.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local KartFinder = require(script.Parent.KartFinder)
local UiKit = require(script.Parent.UiKit)

local TutorialHints = {}

local player = Players.LocalPlayer

type Step = { text: string, done: () -> boolean }

local function ownKart(): Model?
	return KartFinder.find(player.UserId)
end

local function kartSpeed(): number
	local kart = ownKart()
	local chassis = kart and kart.PrimaryPart
	return if chassis then chassis.AssemblyLinearVelocity.Magnitude else 0
end

function TutorialHints.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local tutorialDone = remotes:WaitForChild("TutorialDone") :: RemoteEvent
	local stuntEvent = remotes:WaitForChild("StuntEvent") :: RemoteEvent

	-- Wait until the server has told us whether we're new.
	while player:GetAttribute("NewPlayer") == nil do
		player:GetAttributeChangedSignal("NewPlayer"):Wait()
	end
	if player:GetAttribute("NewPlayer") ~= true then
		return
	end

	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local tricksLanded = 0
	stuntEvent.OnClientEvent:Connect(function(payload: { crashed: boolean, tricks: { string } })
		if not payload.crashed and #payload.tricks > 0 then
			tricksLanded += 1
		end
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialHints"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local hint = UiKit.text(gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.new(0.8, 0, 0, 44),
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Color3.fromRGB(20, 20, 30),
		TextStrokeTransparency = 0.4,
	})
	UiKit.corner(hint, 12)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(640, 44)
	constraint.Parent = hint

	local startedAt = 0
	local function after(seconds: number): () -> boolean
		return function()
			return os.clock() - startedAt >= seconds
		end
	end

	local steps: { Step } = {
		{
			text = if touch then "Use the thumbstick to drive!" else "Hold W to drive, A / D to steer",
			done = function()
				return kartSpeed() > 25
			end,
		},
		{
			text = "Hit the orange ramp ahead to catch some air!",
			done = function()
				local kart = ownKart()
				return kart ~= nil and kart:GetAttribute("Airborne") == true
			end,
		},
		{
			text = if touch
				then "In the air, push the stick to flip and roll!"
				else "In the air: hold W / S to flip, A / D to roll!",
			done = function()
				return tricksLanded > 0
			end,
		},
		{
			text = if touch then "Tap Garage to spend your coins" else "Press B to open the Garage and spend coins",
			done = after(8),
		},
		{
			text = if touch
				then "Tap Stunt Run for a 60-second score attack!"
				else "Press T for a 60-second Stunt Run!",
			done = after(8),
		},
	}

	for _, step in steps do
		hint.Text = step.text
		startedAt = os.clock()
		while not step.done() do
			task.wait(0.2)
		end
	end
	hint.Text = "You're ready. Go set some records!"
	tutorialDone:FireServer()
	task.wait(4)
	gui:Destroy()
end

return TutorialHints
