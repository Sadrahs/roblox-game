--!strict
-- Local feedback for your own kart: sounds, landing dust, an FOV kick while
-- boosting and a short camera shake on crashes. Purely cosmetic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local KartFinder = require(script.Parent.KartFinder)

local Effects = {}

local player = Players.LocalPlayer
local sounds: { [string]: Sound } = {}

local function loadSounds()
	local folder = Instance.new("Folder")
	folder.Name = "StuntRushSounds"
	for name, def in Config.Effects.Sounds do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = def.id
		sound.Volume = def.volume
		sound.PlaybackSpeed = def.pitch
		sound.Parent = folder
		sounds[name] = sound
	end
	folder.Parent = SoundService -- 2D sounds, only heard by this player
end

function Effects.play(name: string)
	local sound = sounds[name]
	if sound then
		sound.TimePosition = 0
		sound:Play()
	end
end

local shakeUntil = 0
local function shake(duration: number)
	shakeUntil = os.clock() + duration
end

local function tweenFov(fov: number)
	local camera = workspace.CurrentCamera
	if camera then
		TweenService:Create(camera, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { FieldOfView = fov }):Play()
	end
end

function Effects.start()
	loadSounds()

	local stuntEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StuntEvent") :: RemoteEvent
	stuntEvent.OnClientEvent:Connect(function(payload: { crashed: boolean, tricks: { string } })
		local kart = KartFinder.find(player.UserId)
		if payload.crashed then
			Effects.play("Crash")
			shake(0.35)
		else
			Effects.play(if #payload.tricks > 0 then "Trick" else "Land")
		end
		if kart then
			KartFinder.emitDust(kart, if payload.crashed then 40 else 20)
		end
	end)

	-- Camera shake through the humanoid's camera offset.
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		if os.clock() < shakeUntil then
			local amount = Config.Effects.CrashShake
			humanoid.CameraOffset = Vector3.new(
				(math.random() - 0.5) * amount,
				(math.random() - 0.5) * amount,
				(math.random() - 0.5) * amount
			)
		elseif humanoid.CameraOffset ~= Vector3.zero then
			humanoid.CameraOffset = Vector3.zero
		end
	end)

	-- FOV kick and sound while our own kart is boosting.
	local watched: Model? = nil
	local function watchKart(kart: Model)
		watched = kart
		kart:GetAttributeChangedSignal("Boosting"):Connect(function()
			if watched ~= kart then
				return
			end
			if kart:GetAttribute("Boosting") == true then
				Effects.play("Boost")
				tweenFov(Config.Effects.BoostFov)
			else
				tweenFov(Config.Effects.NormalFov)
			end
		end)
	end
	local karts = workspace:WaitForChild("Karts")
	karts.ChildAdded:Connect(function(child)
		if child:IsA("Model") then
			-- The owner attribute is set before the model is parented.
			if child:GetAttribute("OwnerUserId") == player.UserId then
				watchKart(child)
				tweenFov(Config.Effects.NormalFov)
			end
		end
	end)
	local existing = KartFinder.find(player.UserId)
	if existing then
		watchKart(existing)
	end

	-- A little chime whenever coins go up.
	task.spawn(function()
		local coins = player:WaitForChild("leaderstats"):WaitForChild("Coins") :: IntValue
		local last = coins.Value
		coins.Changed:Connect(function(value)
			if value > last then
				Effects.play("Coin")
			end
			last = value
		end)
	end)
end

return Effects
