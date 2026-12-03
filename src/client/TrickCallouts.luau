--!strict
-- Shows other players' tricks as floating text above their karts, so you
-- can see who's pulling off what. Your own tricks use the main HUD instead.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local KartFinder = require(script.Parent.KartFinder)

local TrickCallouts = {}

local player = Players.LocalPlayer

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function show(kart: Model, text: string, points: number)
	local chassis = kart.PrimaryPart
	if not chassis then
		return
	end
	local old = chassis:FindFirstChild("Callout")
	if old then
		old:Destroy()
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Callout"
	billboard.Size = UDim2.fromOffset(260, 60)
	billboard.StudsOffset = Vector3.new(0, 7, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 250
	billboard.Parent = chassis

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 210, 60)
	label.TextStrokeTransparency = 0.2
	label.Text = text .. "\n+" .. formatNumber(points)
	label.Parent = billboard

	local duration = Config.Effects.CalloutDuration
	TweenService:Create(billboard, TweenInfo.new(duration), { StudsOffset = Vector3.new(0, 10, 0) }):Play()
	TweenService:Create(
		label,
		TweenInfo.new(duration * 0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, duration * 0.6),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	Debris:AddItem(billboard, duration + 0.1)
end

function TrickCallouts.start()
	local callout = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TrickCallout") :: RemoteEvent
	callout.OnClientEvent:Connect(function(payload: { userId: number, text: string, points: number })
		if typeof(payload) ~= "table" or payload.userId == player.UserId then
			return
		end
		local kart = KartFinder.find(payload.userId)
		if kart then
			show(kart, payload.text, payload.points)
			KartFinder.emitDust(kart, 20)
		end
	end)
end

return TrickCallouts
