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
	clean: boolean, -- landed wheels-down
}

type State = {
	airborne: boolean,
	airStart: number,
	lastGrounded: number,
	lastCFrame: CFrame,
	rotation: Vector3, -- accumulated local rotation (radians)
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

local function isGrounded(kart: Kart): boolean
	rayParams.FilterDescendantsInstances = { kart.model }
	local origin = kart.chassis.Position
	local hit = workspace:Raycast(origin, Vector3.new(0, -Config.Stunts.GroundCheckDistance, 0), rayParams)
	return hit ~= nil
end

local function land(player: Player, kart: Kart, state: State, now: number)
	local airtime = now - state.airStart
	local result: StuntResult = {
		player = player,
		airtime = airtime,
		flips = fullTurns(state.rotation.X),
		rolls = fullTurns(state.rotation.Z),
		spins = fullTurns(state.rotation.Y),
		clean = kart.chassis.CFrame.UpVector.Y >= Config.Stunts.CleanLandingUpDot,
	}
	state.airborne = false
	kart.model:SetAttribute("Airborne", false)

	if Config.Stunts.Debug then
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
			rotation = Vector3.zero,
		}
	states[kart.model] = state

	-- Frame-to-frame rotation in chassis space, as an axis * angle vector.
	local axis, angle = state.lastCFrame:ToObjectSpace(cframe):ToAxisAngle()
	state.lastCFrame = cframe

	if isGrounded(kart) then
		if state.airborne then
			land(player, kart, state, now)
		end
		state.lastGrounded = now
		state.rotation = Vector3.zero
		return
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
