--!strict
-- Lets the driver pitch and roll their kart while airborne.
-- Input comes from the VehicleSeat (which the server already sees):
--   W / S (ThrottleFloat) -> pitch: W tips the nose down (frontflip)
--   A / D (SteerFloat)    -> roll:  D rolls right
-- The server sets the torque, so clients can't push past the limits.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local KartService = require(script.Parent.KartService)
local UpgradeService = require(script.Parent.UpgradeService)

type Kart = KartService.Kart

local AirControl = {}

-- Drop torque on an axis once the kart already spins fast that way.
local function capped(torque: number, rate: number): number
	if torque ~= 0 and math.sign(torque) == math.sign(rate) and math.abs(rate) >= Config.AirControl.MaxRate then
		return 0
	end
	return torque
end

local function update(player: Player, kart: Kart)
	local cfg = Config.AirControl
	local airborne = kart.model:GetAttribute("Airborne") == true
	if not airborne or kart.seat.Occupant == nil then
		kart.airTorque.Torque = Vector3.zero
		return
	end

	local pitchInput = math.clamp(kart.seat.ThrottleFloat, -1, 1)
	local rollInput = math.clamp(kart.seat.SteerFloat, -1, 1)
	local scale = kart.chassis.AssemblyMass * cfg.InertiaFactor * UpgradeService.multiplier(player, "AirControl")

	-- Chassis space: -X rotation = nose down, -Z rotation = roll right.
	local spin = kart.chassis.CFrame:VectorToObjectSpace(kart.chassis.AssemblyAngularVelocity)
	local torqueX = capped(-pitchInput * cfg.PitchAccel * scale, spin.X)
	local torqueZ = capped(-rollInput * cfg.RollAccel * scale, spin.Z)
	kart.airTorque.Torque = Vector3.new(torqueX, 0, torqueZ)
end

function AirControl.start()
	RunService.Heartbeat:Connect(function()
		for player, kart in KartService.getKarts() do
			if kart.model.Parent then
				update(player, kart)
			end
		end
	end)
end

return AirControl
