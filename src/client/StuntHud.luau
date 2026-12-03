--!strict
-- HUD: running score, live airtime, trick popups and the combo timer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local StuntHud = {}

type StuntPayload = {
	crashed: boolean,
	tricks: { string },
	points: number,
	multiplier: number,
	total: number,
	comboWindow: number?,
}

local player = Players.LocalPlayer

local function label(parent: Instance, name: string, props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.TextScaled = true
	for key, value in props do
		(text :: any)[key] = value
	end
	text.Parent = parent
	return text
end

local function findOwnKart(): Model?
	local folder = workspace:FindFirstChild("Karts")
	if not folder then
		return nil
	end
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("OwnerUserId") == player.UserId then
			return child
		end
	end
	return nil
end

local function formatScore(n: number): string
	local s = tostring(math.floor(n))
	-- Insert thousands separators: 12345 -> 12,345
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

function StuntHud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StuntHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local scoreLabel = label(gui, "Score", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 48),
		Size = UDim2.new(0.4, 0, 0, 40),
		Text = "Score: 0",
	})

	local airLabel = label(gui, "Air", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.new(0.3, 0, 0, 36),
		TextColor3 = Color3.fromRGB(120, 220, 255),
		Visible = false,
	})

	local popup = label(gui, "Popup", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.27),
		Size = UDim2.new(0.5, 0, 0, 80),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})

	local comboLabel = label(gui, "Combo", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.new(0.2, 0, 0, 28),
		TextColor3 = Color3.fromRGB(255, 210, 60),
		Visible = false,
	})
	local comboBar = Instance.new("Frame")
	comboBar.Name = "ComboBar"
	comboBar.AnchorPoint = Vector2.new(0.5, 0)
	comboBar.Position = UDim2.new(0.5, 0, 0, 124)
	comboBar.Size = UDim2.new(0.2, 0, 0, 6)
	comboBar.BackgroundColor3 = Color3.fromRGB(255, 210, 60)
	comboBar.BorderSizePixel = 0
	comboBar.Visible = false
	comboBar.Parent = gui

	local function updateScore()
		local value = player:GetAttribute("StuntScore")
		scoreLabel.Text = "Score: " .. formatScore(if typeof(value) == "number" then value else 0)
	end
	player:GetAttributeChangedSignal("StuntScore"):Connect(updateScore)
	updateScore()

	local popupTween: Tween? = nil
	local function showPopup(text: string, color: Color3)
		if popupTween then
			popupTween:Cancel()
		end
		popup.Text = text
		popup.TextColor3 = color
		popup.TextTransparency = 0
		popup.TextStrokeTransparency = 0.3
		local tween = TweenService:Create(
			popup,
			TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.6),
			{ TextTransparency = 1, TextStrokeTransparency = 1 }
		)
		popupTween = tween
		tween:Play()
	end

	local comboTween: Tween? = nil
	local function showCombo(multiplier: number, window: number)
		if comboTween then
			comboTween:Cancel()
		end
		comboLabel.Text = "x" .. multiplier .. " COMBO"
		comboLabel.Visible = true
		comboBar.Visible = true
		comboBar.Size = UDim2.new(0.2, 0, 0, 6)
		local tween = TweenService:Create(comboBar, TweenInfo.new(window, Enum.EasingStyle.Linear), {
			Size = UDim2.fromOffset(0, 6),
		})
		comboTween = tween
		tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				comboLabel.Visible = false
				comboBar.Visible = false
			end
		end)
		tween:Play()
	end

	local function hideCombo()
		if comboTween then
			comboTween:Cancel()
		end
		comboLabel.Visible = false
		comboBar.Visible = false
	end

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stuntEvent = remotes:WaitForChild("StuntEvent") :: RemoteEvent
	stuntEvent.OnClientEvent:Connect(function(payload: StuntPayload)
		if payload.crashed then
			hideCombo()
			showPopup("CRASHED!", Color3.fromRGB(255, 80, 80))
			return
		end
		local lines = table.concat(payload.tricks, " + ")
		local gain = "+" .. formatScore(payload.points)
		if payload.multiplier > 1 then
			gain ..= "  (x" .. payload.multiplier .. ")"
		end
		showPopup(if lines ~= "" then lines .. "\n" .. gain else gain, Color3.new(1, 1, 1))
		if payload.comboWindow then
			showCombo(payload.multiplier, payload.comboWindow)
		end
	end)

	-- Live airtime readout from the kart's replicated Airborne attribute.
	local kart: Model? = nil
	local airStart: number? = nil
	RunService.RenderStepped:Connect(function()
		if not kart or kart.Parent == nil then
			kart = findOwnKart()
			airStart = nil
		end
		if kart and kart:GetAttribute("Airborne") == true then
			airStart = airStart or os.clock()
			airLabel.Text = string.format("AIR %.1fs", os.clock() - (airStart :: number))
			airLabel.Visible = true
		else
			airStart = nil
			airLabel.Visible = false
		end
	end)
end

return StuntHud
