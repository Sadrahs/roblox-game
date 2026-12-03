--!strict
-- Server-side airtime and rotation tracking per kart.
-- Each Heartbeat it checks whether a kart is touching the ground. While
-- airborne it sums the chassis rotation about its own axes; on landing it
-- reports airtime, flips, rolls and spins to listeners.
--
-- Chassis axes (forward is -Z):
--   +X rotation = nose up   -> backflip  (negative = frontflip)
--   +Z rotation = roll left               (negative = roll right)
--   +Y rotation = yaw left                (negative = spin right)
--
-- The driver's client simulates their own kart, so every flight is also
-- checked against physics (gravity, speed, teleports, spin rate). A flight
-- that breaks the rules is reported with `flagged` set and earns nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local KartService = require(script.Parent.KartService)

type Kart = KartService.Kart

export type StuntResult = {
	player: Player,
	airtime: number, -- seconds
	flips: number, -- full rotations about X; positive = backflips
	rolls: number, -- full rotations about Z; positive = left rolls
	spins: number, -- full rotations about Y; positive = left spins
	clean: boolean, -- landed wheels-down on the surface it hit
	flagged: string?, -- why the flight failed a sanity check, if it did
}

type Flight = {
	startTime: number,
	startVelocityY: number,
	flagged: string?,
}

type State = {
	airborne: boolean,
	airStart: number,
	lastGrounded: number,
	lastCFrame: CFrame,
	lastTime: number,
	rotation: Vector3, -- accumulated local rotation (radians)
	flight: Flight?,
}

local StuntDetector = {}

local listeners: { (StuntResult) -> () } = {}
local states: { [Model]: State } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

function StuntDetector.onLanded(callback: (StuntResult) -> ())
	table.insert(listeners, callback)
end

local function fullTurns(radians: number): number
	local tolerance = math.rad(Config.Stunts.RotationTolerance)
	local turns = (math.abs(radians) + tolerance) // (2 * math.pi)
	return if radians < 0 then -turns else turns
end

-- Ground check along world-down and along the kart's own down, so driving
-- up a half-pipe wall or around the loop counts as being on the ground.
-- Returns the surface normal that was hit, or nil when airborne.
local function groundNormal(kart: Kart): Vector3?
	rayParams.FilterDescendantsInstances = { kart.model }
	local origin = kart.chassis.Position
	local distance = Config.Stunts.GroundCheckDistance
	local below = workspace:Raycast(origin, kart.chassis.CFrame.UpVector * -distance, rayParams)
		or workspace:Raycast(origin, Vector3.new(0, -distance, 0), rayParams)
	return if below then below.Normal else nil
end

-- Flags a flight that physics can't explain. Only the first reason sticks.
local function checkFlight(flight: Flight, kart: Kart, state: State, now: number)
	if flight.flagged then
		return
	end
	local sanity = Config.Sanity
	local velocity = kart.chassis.AssemblyLinearVelocity

	-- In free fall only gravity changes vertical speed. Collisions can slow
	-- a kart, but nothing in the air should push it up for long (fly hacks).
	local expectedY = flight.startVelocityY - workspace.Gravity * (now - flight.startTime)
	if velocity.Y - expectedY > sanity.MaxUnexplainedLift then
		flight.flagged = "lift"
	elseif velocity.Magnitude > sanity.MaxSpeed then
		flight.flagged = "speed"
	elseif now - flight.startTime > sanity.MaxAirtime then
		flight.flagged = "airtime"
	else
		local dt = now - state.lastTime
		local moved = (kart.chassis.Position - state.lastCFrame.Position).Magnitude
		if dt > 0 and moved / dt > sanity.MaxDisplacementRate then
			flight.flagged = "teleport"
		end
	end
end

local function land(player: Player, kart: Kart, state: State, now: number, normal: Vector3)
	local airtime = now - state.airStart
	local flight = state.flight
	local flagged = if flight then flight.flagged else nil

	-- No kart can spin faster than MaxSpinRate on average; more turns than
	-- that means the rotation was faked.
	local maxTurns = (Config.Sanity.MaxSpinRate * airtime) // (2 * math.pi) + 1
	local flips = fullTurns(state.rotation.X)
	local rolls = fullTurns(state.rotation.Z)
	local spins = fullTurns(state.rotation.Y)
	if not flagged and math.max(math.abs(flips), math.abs(rolls), math.abs(spins)) > maxTurns then
		flagged = "spin"
	end

	local result: StuntResult = {
		player = player,
		airtime = airtime,
		flips = flips,
		rolls = rolls,
		spins = spins,
		clean = kart.chassis.CFrame.UpVector:Dot(normal) >= Config.Stunts.CleanLandingUpDot,
		flagged = flagged,
	}
	state.airborne = false
	kart.model:SetAttribute("Airborne", false)

	if flagged then
		warn(string.format("[StuntDetector] %s flight ignored (%s)", player.Name, flagged))
	elseif Config.Stunts.Debug then
		print(
			string.format(
				"[Stunt] %s air=%.2fs flips=%d rolls=%d spins=%d clean=%s",
				player.Name,
				result.airtime,
				result.flips,
				result.rolls,
				result.spins,
				tostring(result.clean)
			)
		)
	end
	for _, callback in listeners do
		task.spawn(callback, result)
	end
end

local function step(player: Player, kart: Kart, now: number)
	local cframe = kart.chassis.CFrame
	local state: State = states[kart.model]
		or {
			airborne = false,
			airStart = now,
			lastGrounded = now,
			lastCFrame = cframe,
			lastTime = now,
			rotation = Vector3.zero,
			flight = nil,
		}
	states[kart.model] = state

	-- Frame-to-frame rotation in chassis space, as an axis * angle vector.
	local axis, angle = state.lastCFrame:ToObjectSpace(cframe):ToAxisAngle()

	local normal = groundNormal(kart)
	if normal then
		if state.airborne then
			land(player, kart, state, now, normal)
		end
		state.lastGrounded = now
		state.rotation = Vector3.zero
		state.flight = nil
	else
		local flight = state.flight
		if flight then
			checkFlight(flight, kart, state, now)
		else
			state.flight = {
				startTime = now,
				startVelocityY = kart.chassis.AssemblyLinearVelocity.Y,
				flagged = nil,
			}
		end
		if angle == angle then -- skip NaN from a degenerate axis
			state.rotation += axis * angle
		end
		-- Ignore small bumps: only count as airborne after a short grace period.
		if not state.airborne and now - state.lastGrounded >= Config.Stunts.MinAirtime then
			state.airborne = true
			state.airStart = state.lastGrounded
			kart.model:SetAttribute("Airborne", true)
		end
	end

	state.lastCFrame = cframe
	state.lastTime = now
end

function StuntDetector.start()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local live: { [Model]: boolean } = {}
		for player, kart in KartService.getKarts() do
			if kart.model.Parent then
				live[kart.model] = true
				step(player, kart, now)
			end
		end
		for model in states do
			if not live[model] then
				states[model] = nil
			end
		end
	end)
end

return StuntDetector
