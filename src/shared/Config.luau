--!strict
-- All gameplay tuning values live here.

local Config = {}

Config.Park = {
	FloorSize = Vector3.new(800, 2, 800),
	FloorColor = Color3.fromRGB(86, 125, 70),
	SpawnPosition = Vector3.new(0, 0.5, 60),
	KartSpawnOrigin = Vector3.new(0, 4, 30), -- slot 1; karts face -Z
	KartSpawnSpacing = 12, -- studs between player slots along X
	MaxKartSlots = 16,
	RampSize = Vector3.new(16, 8, 30), -- width, height, length
	RampPosition = Vector3.new(0, 4, -60),
	RampColor = Color3.fromRGB(230, 120, 40),
}

Config.Kart = {
	ChassisSize = Vector3.new(5, 1, 8),
	ChassisColor = Color3.fromRGB(200, 40, 40),
	ChassisDensity = 1.2,
	WheelRadius = 1.2,
	WheelWidth = 1,
	WheelColor = Color3.fromRGB(30, 30, 30),
	WheelFriction = 1.4,
	WheelInset = 1.2, -- distance from chassis front/back edge to axle
	MaxSpeed = 70, -- studs/s at full throttle
	MotorTorque = 6000,
	BrakeTorque = 3000, -- applied when throttle is released
	MaxSteerAngle = 30, -- degrees
	SteerServoSpeed = 6, -- rad/s
	SteerServoTorque = 20000,
}

Config.Stunts = {
	GroundCheckDistance = 3.2, -- studs below chassis center that count as ground
	MinAirtime = 0.25, -- seconds off the ground before a jump counts
	RotationTolerance = 40, -- degrees short of 360 that still count as a full turn
	CleanLandingUpDot = 0.6, -- chassis UpVector.Y needed for a clean landing
	Debug = true, -- print each landing to the server output
}

Config.Scoring = {
	FlipPoints = 500, -- per full flip
	RollPoints = 400, -- per full barrel roll
	SpinPoints = 300, -- per full 360 spin
	AirtimePointsPerSecond = 100,
	BigAirTime = 2, -- seconds of airtime for the Big Air bonus
	BigAirBonus = 250,
	ComboWindow = 3, -- seconds after a clean landing to take off again and keep the combo
	MaxMultiplier = 5,
}

Config.Data = {
	StoreName = "StuntRushPlayerData_v1",
	KeyPrefix = "player_",
	MaxRetries = 4,
	RetryDelay = 1, -- seconds; doubles after each failed attempt
	AutosaveInterval = 120, -- seconds
	PointsPerCoin = 100, -- stunt points needed to earn one coin
}

Config.Remotes = {
	KartRequestCooldown = 3, -- seconds between RequestKart calls per player
}

Config.Input = {
	RespawnKey = Enum.KeyCode.R,
	RespawnGamepad = Enum.KeyCode.ButtonY,
}

return Config
