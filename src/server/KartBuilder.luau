--!strict
-- Builds a drivable kart from Parts and constraints.
-- Forward is the chassis -Z. Rear wheels are HingeConstraint motors,
-- front wheels steer through servo-driven knuckles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Kart = {
	model: Model,
	chassis: Part,
	seat: VehicleSeat,
	motors: { HingeConstraint },
	steering: { HingeConstraint },
	airTorque: Torque,
}

local KartBuilder = {}

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function attachment(parent: BasePart, name: string, position: Vector3): Attachment
	local att = Instance.new("Attachment")
	att.Name = name
	att.Position = position
	att.Parent = parent
	return att
end

local function makeWheel(name: string, cframe: CFrame): Part
	local cfg = Config.Kart
	local wheel = Instance.new("Part")
	wheel.Name = name
	wheel.Shape = Enum.PartType.Cylinder -- cylinder axis is local X (the axle)
	wheel.Size = Vector3.new(cfg.WheelWidth, cfg.WheelRadius * 2, cfg.WheelRadius * 2)
	wheel.CFrame = cframe
	wheel.Color = cfg.WheelColor
	wheel.Material = Enum.Material.SmoothPlastic
	wheel.CustomPhysicalProperties = PhysicalProperties.new(0.9, cfg.WheelFriction, 0.2, 100, 1)
	return wheel
end

function KartBuilder.build(cframe: CFrame): Kart
	local cfg = Config.Kart
	local size = cfg.ChassisSize

	local model = Instance.new("Model")
	model.Name = "Kart"

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = size
	chassis.CFrame = cframe
	chassis.Color = cfg.ChassisColor
	chassis.Material = Enum.Material.Metal
	chassis.CustomPhysicalProperties = PhysicalProperties.new(cfg.ChassisDensity, 0.3, 0.2)
	chassis.Parent = model
	model.PrimaryPart = chassis

	local seat = Instance.new("VehicleSeat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(2, 1, 2)
	seat.CFrame = cframe * CFrame.new(0, size.Y / 2 + 0.5, 1)
	seat.MaxSpeed = 0 -- driving is handled by KartService, not the legacy seat
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false -- hide Roblox's built-in speed bar; we have our own HUD
	seat.Massless = true
	seat.Parent = model
	weld(chassis, seat)

	local halfX = size.X / 2 + cfg.WheelWidth / 2 + 0.1
	local frontZ = -size.Z / 2 + cfg.WheelInset
	local rearZ = size.Z / 2 - cfg.WheelInset
	local axleY = -size.Y / 2

	local motors: { HingeConstraint } = {}
	local steering: { HingeConstraint } = {}

	-- Rear wheels: driven motors.
	for _, side in { -1, 1 } do
		local label = if side < 0 then "Left" else "Right"
		local localPos = Vector3.new(side * halfX, axleY, rearZ)
		local wheel = makeWheel("Rear" .. label .. "Wheel", cframe * CFrame.new(localPos))
		wheel.Parent = model

		local a0 = attachment(chassis, "Rear" .. label .. "Axle", localPos)
		local a1 = attachment(wheel, "Axle", Vector3.zero)
		local motor = Instance.new("HingeConstraint")
		motor.Name = "Rear" .. label .. "Motor"
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.MotorMaxTorque = cfg.BrakeTorque
		motor.AngularVelocity = 0
		motor.Attachment0 = a0
		motor.Attachment1 = a1
		motor.Parent = chassis
		table.insert(motors, motor)
	end

	-- Front wheels: free-spinning on a knuckle that a servo steers about Y.
	for _, side in { -1, 1 } do
		local label = if side < 0 then "Left" else "Right"
		local localPos = Vector3.new(side * halfX, axleY, frontZ)

		local knuckle = Instance.new("Part")
		knuckle.Name = "Front" .. label .. "Knuckle"
		knuckle.Size = Vector3.new(0.4, 0.4, 0.4)
		knuckle.CFrame = cframe * CFrame.new(localPos)
		knuckle.Transparency = 1
		knuckle.CanCollide = false
		knuckle.CanQuery = false
		knuckle.Massless = true
		knuckle.Parent = model

		local s0 = attachment(chassis, "Front" .. label .. "Steer", localPos)
		s0.Axis = Vector3.yAxis
		s0.SecondaryAxis = Vector3.xAxis
		local s1 = attachment(knuckle, "Steer", Vector3.zero)
		s1.Axis = Vector3.yAxis
		s1.SecondaryAxis = Vector3.xAxis

		local servo = Instance.new("HingeConstraint")
		servo.Name = "Front" .. label .. "Servo"
		servo.ActuatorType = Enum.ActuatorType.Servo
		servo.ServoMaxTorque = cfg.SteerServoTorque
		servo.AngularSpeed = cfg.SteerServoSpeed
		servo.LimitsEnabled = true
		servo.LowerAngle = -cfg.MaxSteerAngle
		servo.UpperAngle = cfg.MaxSteerAngle
		servo.TargetAngle = 0
		servo.Attachment0 = s0
		servo.Attachment1 = s1
		servo.Parent = chassis
		table.insert(steering, servo)

		local wheel = makeWheel("Front" .. label .. "Wheel", cframe * CFrame.new(localPos))
		wheel.Parent = model

		local h0 = attachment(knuckle, "Axle", Vector3.zero)
		local h1 = attachment(wheel, "Axle", Vector3.zero)
		local hinge = Instance.new("HingeConstraint")
		hinge.Name = "Axle"
		hinge.Attachment0 = h0
		hinge.Attachment1 = h1
		hinge.Parent = knuckle
	end

	-- Air control torque, in chassis space. Zero until AirControl sets it.
	local airTorque = Instance.new("Torque")
	airTorque.Name = "AirTorque"
	airTorque.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	airTorque.Torque = Vector3.zero
	airTorque.Attachment0 = attachment(chassis, "Center", Vector3.zero)
	airTorque.Parent = chassis

	-- Effects: boost flames out the back (toggled by KartService) and a dust
	-- burst under the kart (emitted by clients on landing).
	local exhaust = attachment(chassis, "Exhaust", Vector3.new(0, 0, size.Z / 2))
	local flames = Instance.new("ParticleEmitter")
	flames.Name = "BoostFlames"
	flames.Enabled = false
	flames.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 70, 20))
	flames.LightEmission = 1
	flames.Size = NumberSequence.new(1.2, 0)
	flames.Lifetime = NumberRange.new(0.2, 0.4)
	flames.Rate = 80
	flames.Speed = NumberRange.new(12, 18)
	flames.SpreadAngle = Vector2.new(12, 12)
	flames.EmissionDirection = Enum.NormalId.Back
	flames.Parent = exhaust

	local underside = attachment(chassis, "Underside", Vector3.new(0, -size.Y / 2, 0))
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "LandingDust"
	dust.Enabled = false
	dust.Color = ColorSequence.new(Color3.fromRGB(200, 190, 170))
	dust.Transparency = NumberSequence.new(0.3, 1)
	dust.Size = NumberSequence.new(1.5, 4)
	dust.Lifetime = NumberRange.new(0.4, 0.8)
	dust.Speed = NumberRange.new(8, 14)
	dust.SpreadAngle = Vector2.new(180, 20)
	dust.Drag = 4
	dust.Parent = underside

	return {
		model = model,
		chassis = chassis,
		seat = seat,
		motors = motors,
		steering = steering,
		airTorque = airTorque,
	}
end

return KartBuilder
