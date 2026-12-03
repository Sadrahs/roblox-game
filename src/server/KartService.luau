--!strict
-- Owns one kart per player in workspace.Karts and drives it from the
-- VehicleSeat inputs on Heartbeat. Handles the RequestKart remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local KartBuilder = require(script.Parent.KartBuilder)
local Remotes = require(script.Parent.Remotes)
local Signal = require(ReplicatedStorage.Shared.Signal)
local UpgradeService = require(script.Parent.UpgradeService)

export type Kart = KartBuilder.Kart

local KartService = {}

-- Fires (player, kart) after a new kart is built and placed.
KartService.kartSpawned = Signal.new() :: Signal.Signal<Player, Kart>

local karts: { [Player]: Kart } = {}
local slots: { [Player]: number } = {}
local lastRequest: { [Player]: number } = {}
local boostUntil: { [Model]: number } = {}
local lastBoost: { [Model]: number } = {}
local kartFolder: Folder

local function claimSlot(player: Player): number
	local existing = slots[player]
	if existing then
		return existing
	end
	local used: { [number]: boolean } = {}
	for _, slot in slots do
		used[slot] = true
	end
	for i = 1, Config.Park.MaxKartSlots do
		if not used[i] then
			slots[player] = i
			return i
		end
	end
	slots[player] = 1 -- park is full; share the first slot
	return 1
end

local function spawnCFrame(slot: number): CFrame
	local cfg = Config.Park
	-- Alternate slots left/right of the origin: 1 -> 0, 2 -> +1, 3 -> -1, ...
	local offsetIndex = if slot % 2 == 0 then slot // 2 else -(slot // 2)
	return CFrame.new(cfg.KartSpawnOrigin + Vector3.new(offsetIndex * cfg.KartSpawnSpacing, 0, 0))
end

-- Live karts by owner. Treat as read-only.
function KartService.getKarts(): { [Player]: Kart }
	return karts
end

-- Gives the player's kart a short burst of speed (server-triggered only).
function KartService.boost(player: Player)
	local kart = karts[player]
	if not kart then
		return
	end
	local now = os.clock()
	local last = lastBoost[kart.model]
	if last and now - last < Config.Boost.Cooldown then
		return
	end
	lastBoost[kart.model] = now
	boostUntil[kart.model] = now + Config.Boost.Duration
	kart.model:SetAttribute("Boosting", true)
	local flames = kart.chassis:FindFirstChild("BoostFlames", true)
	if flames and flames:IsA("ParticleEmitter") then
		flames.Enabled = true
	end
end

function KartService.removeKart(player: Player)
	local kart = karts[player]
	if kart then
		karts[player] = nil
		boostUntil[kart.model] = nil
		lastBoost[kart.model] = nil
		kart.model:Destroy()
	end
end

function KartService.spawnKart(player: Player): Kart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end

	KartService.removeKart(player)

	local kart = KartBuilder.build(spawnCFrame(claimSlot(player)))
	kart.model.Name = player.Name .. "Kart"
	kart.model:SetAttribute("OwnerUserId", player.UserId)
	kart.model.Parent = kartFolder
	karts[player] = kart

	-- Only the owner may drive their kart.
	kart.seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = kart.seat.Occupant
		if occupant and Players:GetPlayerFromCharacter(occupant.Parent) ~= player then
			occupant.Sit = false
			task.defer(function()
				local weld = kart.seat:FindFirstChild("SeatWeld")
				if weld then
					weld:Destroy()
				end
			end)
		end
	end)

	-- Let the driver simulate their own kart for responsive handling.
	pcall(function()
		kart.chassis:SetNetworkOwner(player)
	end)

	kart.seat:Sit(humanoid)
	KartService.kartSpawned:fire(player, kart)
	return kart
end

local function driveKart(player: Player, kart: Kart, now: number)
	local cfg = Config.Kart
	local occupied = kart.seat.Occupant ~= nil
	local throttle = if occupied then math.clamp(kart.seat.ThrottleFloat, -1, 1) else 0
	local steer = if occupied then math.clamp(kart.seat.SteerFloat, -1, 1) else 0

	-- Forward is -Z; with the axle along +X, forward wheel spin is negative.
	local speed = cfg.MaxSpeed * UpgradeService.multiplier(player, "Speed")
	local motorTorque = cfg.MotorTorque * UpgradeService.multiplier(player, "Torque")
	local torque = if throttle ~= 0 then motorTorque else cfg.BrakeTorque
	local until_ = boostUntil[kart.model]
	if until_ then
		if now < until_ then
			throttle = 1 -- a boost always pushes forward at full power
			speed *= Config.Boost.SpeedMultiplier
			torque = motorTorque * Config.Boost.TorqueMultiplier
		else
			boostUntil[kart.model] = nil
			kart.model:SetAttribute("Boosting", false)
			local flames = kart.chassis:FindFirstChild("BoostFlames", true)
			if flames and flames:IsA("ParticleEmitter") then
				flames.Enabled = false
			end
		end
	end

	local angularVelocity = -throttle * speed / cfg.WheelRadius
	for _, motor in kart.motors do
		motor.AngularVelocity = angularVelocity
		motor.MotorMaxTorque = torque
	end

	-- Positive hinge angle about +Y turns left, so steering right is negative.
	local target = -steer * cfg.MaxSteerAngle
	for _, servo in kart.steering do
		servo.TargetAngle = target
	end
end

local function onRequestKart(player: Player, ...: any)
	if select("#", ...) > 0 then
		return -- RequestKart takes no payload
	end
	local now = os.clock()
	local last = lastRequest[player]
	if last and now - last < Config.Remotes.KartRequestCooldown then
		return
	end
	lastRequest[player] = now
	KartService.spawnKart(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function()
		-- Wait a frame so the character is positioned before seating.
		task.defer(KartService.spawnKart, player)
	end)
	if player.Character then
		task.defer(KartService.spawnKart, player)
	end
end

local function onPlayerRemoving(player: Player)
	KartService.removeKart(player)
	slots[player] = nil
	lastRequest[player] = nil
end

function KartService.start()
	local existing = workspace:FindFirstChild("Karts")
	if existing then
		existing:Destroy()
	end
	kartFolder = Instance.new("Folder")
	kartFolder.Name = "Karts"
	kartFolder.Parent = workspace

	Remotes.event("RequestKart").OnServerEvent:Connect(onRequestKart)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for player, kart in karts do
			if kart.model.Parent == nil then
				karts[player] = nil
			else
				driveKart(player, kart, now)
			end
		end
	end)
end

return KartService
