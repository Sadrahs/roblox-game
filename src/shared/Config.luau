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

-- Park features built by ParkFeatures. Karts approach everything heading -Z.
Config.ParkLayout = {
	TrackColor = Color3.fromRGB(70, 70, 80),
	Kickers = {
		{ position = Vector3.new(-60, 0, -20), size = Vector3.new(10, 3, 6) },
		{ position = Vector3.new(-60, 0, -90), size = Vector3.new(10, 4, 7) },
	},
	BigJump = {
		launchPosition = Vector3.new(60, 0, -60),
		launchSize = Vector3.new(20, 12, 40),
		landingPosition = Vector3.new(60, 0, -117),
		landingSize = Vector3.new(20, 10, 50),
	},
	HalfPipe = {
		center = Vector3.new(-160, 0, -100), -- center of the flat bottom
		length = 120, -- along Z
		flatWidth = 24,
		radius = 16,
		segments = 10, -- planks per quarter-pipe
	},
	Loop = {
		center = Vector3.new(160, 0, -170), -- loop bottom
		radius = 14,
		width = 14,
		segments = 40,
	},
	BoostPads = {
		{ position = Vector3.new(60, 0, 0), size = Vector3.new(12, 0.4, 10) },
		{ position = Vector3.new(160, 0, -100), size = Vector3.new(12, 0.4, 10) },
		{ position = Vector3.new(160, 0, -60), size = Vector3.new(12, 0.4, 10) },
	},
}

Config.Boost = {
	Duration = 1.5, -- seconds
	SpeedMultiplier = 1.9,
	TorqueMultiplier = 2,
	Cooldown = 0.5, -- seconds before the same kart can trigger a pad again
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

Config.AirControl = {
	PitchAccel = 12, -- rad/s^2 from W/S while airborne
	RollAccel = 12, -- rad/s^2 from A/D while airborne
	InertiaFactor = 8, -- torque = accel * kart mass * this (rough inertia estimate)
	MaxRate = 8, -- rad/s; stop adding torque past this spin rate
}

Config.Stunts = {
	GroundCheckDistance = 3.2, -- studs below chassis center that count as ground
	MinAirtime = 0.25, -- seconds off the ground before a jump counts
	RotationTolerance = 40, -- degrees short of 360 that still count as a full turn
	CleanLandingUpDot = 0.6, -- dot(kart up, surface normal) needed for a clean landing
	Debug = true, -- print each landing to the server output
}

-- Physics limits a real flight can't break. Breaking one voids the flight.
Config.Sanity = {
	MaxAirtime = 8, -- seconds
	MaxUnexplainedLift = 45, -- studs/s of upward speed beyond what gravity allows
	MaxSpeed = 350, -- studs/s
	MaxDisplacementRate = 600, -- studs/s between two frames (teleports)
	MaxSpinRate = 14, -- rad/s average allowed when counting full turns
	MaxPointsPerLanding = 20000, -- before the combo multiplier
}

Config.Scoring = {
	FlipPoints = 500, -- per full flip
	RollPoints = 400, -- per full barrel roll
	SpinPoints = 300, -- per full 360 spin
	AirtimePointsPerSecond = 100,
	BigAirTime = 2, -- seconds of airtime for the Big Air bonus
	BigAirBonus = 250,
	MinScoringAirtime = 0.5, -- trick-less hops shorter than this score nothing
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

-- Upgrade shop. costs[n] is the price of going from level n-1 to level n.
Config.Upgrades = {
	Speed = { displayName = "Top Speed", perLevel = 0.08, costs = { 25, 60, 120, 220, 400 } },
	Torque = { displayName = "Acceleration", perLevel = 0.12, costs = { 25, 60, 120, 220, 400 } },
	AirControl = { displayName = "Air Control", perLevel = 0.12, costs = { 30, 75, 150, 260, 450 } },
}
Config.UpgradeOrder = { "Speed", "Torque", "AirControl" }

-- Stunt Run: a timed run where every trick counts toward one run score.
Config.StuntRun = {
	Duration = 60, -- seconds
	Countdown = 3, -- seconds before the timer starts
	PointsPerBonusCoin = 200, -- run points per bonus coin at the end
	NewBestBonus = 25, -- extra coins for beating your best
	RequestCooldown = 5, -- seconds between start requests
	StartKey = Enum.KeyCode.T,
	StartGamepad = Enum.KeyCode.ButtonL1,
}

-- Daily challenges: PerDay are picked from Pool each UTC day (same for
-- everyone). "kind" says what counts; max kinds track the best single value.
Config.Challenges = {
	PerDay = 3,
	Pool = {
		{ id = "backflips", text = "Land 3 backflips", kind = "backflips", target = 3, reward = 40 },
		{ id = "frontflips", text = "Land 3 frontflips", kind = "frontflips", target = 3, reward = 40 },
		{ id = "rolls", text = "Land 3 barrel rolls", kind = "rolls", target = 3, reward = 40 },
		{ id = "spins", text = "Land 3 360 spins", kind = "spins", target = 3, reward = 40 },
		{ id = "bigair", text = "Get Big Air 3 times", kind = "bigAir", target = 3, reward = 35 },
		{ id = "combo", text = "Reach a x3 combo", kind = "maxMultiplier", target = 3, reward = 50 },
		{ id = "points", text = "Score 5,000 points", kind = "points", target = 5000, reward = 40 },
		{ id = "landings", text = "Land 15 clean jumps", kind = "cleanLandings", target = 15, reward = 30 },
		{ id = "run", text = "Score 3,000 in one Stunt Run", kind = "runScore", target = 3000, reward = 60 },
		{ id = "doubleflip", text = "Land a double flip", kind = "multiFlip", target = 1, reward = 60 },
	},
}

-- Coins for playing on consecutive days; after the last day it repeats.
Config.LoginStreak = {
	Rewards = { 20, 30, 40, 50, 60, 80, 150 },
	ShowDelay = 4, -- seconds after joining before the reward popup
}

-- Global leaderboards (OrderedDataStore), shown on boards in the park.
-- stat is a numeric field of the player's saved data.
Config.Leaderboards = {
	{
		id = "TopScore",
		title = "Top Stunters",
		storeName = "StuntRushTopScore_v1",
		stat = "score",
		position = Vector3.new(-34, 16, 0),
	},
	{
		id = "BestRun",
		title = "Best Stunt Run",
		storeName = "StuntRushBestRun_v1",
		stat = "bestRun",
		position = Vector3.new(34, 16, 0),
	},
}
Config.LeaderboardSettings = {
	Size = Vector3.new(22, 14, 1),
	Rows = 10,
	RefreshInterval = 60, -- seconds between reading the top list
	WriteInterval = 90, -- seconds between writing changed player stats
}

-- Kart paints. cost = coins to unlock; the default paint is free.
Config.Paints = {
	{ id = "Red", name = "Racing Red", color = Color3.fromRGB(200, 40, 40), cost = 0 },
	{ id = "Blue", name = "Ocean Blue", color = Color3.fromRGB(40, 110, 220), cost = 40 },
	{ id = "Lime", name = "Lime", color = Color3.fromRGB(110, 210, 60), cost = 40 },
	{ id = "Orange", name = "Sunset", color = Color3.fromRGB(255, 140, 30), cost = 60 },
	{ id = "Purple", name = "Grape", color = Color3.fromRGB(130, 60, 200), cost = 80 },
	{ id = "Pink", name = "Bubblegum", color = Color3.fromRGB(255, 120, 190), cost = 80 },
	{ id = "Black", name = "Midnight", color = Color3.fromRGB(25, 25, 30), cost = 150 },
	{ id = "White", name = "Pearl", color = Color3.fromRGB(240, 240, 245), cost = 150 },
	{
		id = "Gold",
		name = "Gold",
		color = Color3.fromRGB(230, 180, 40),
		material = Enum.Material.Foil,
		cost = 600,
	},
	{
		id = "Chrome",
		name = "Chrome",
		color = Color3.fromRGB(200, 205, 215),
		material = Enum.Material.Foil,
		cost = 900,
	},
	-- VIP-only paints (free with the VIP pass).
	{
		id = "NeonPink",
		name = "Neon Pink",
		color = Color3.fromRGB(255, 60, 200),
		material = Enum.Material.Neon,
		cost = 0,
		vip = true,
	},
	{
		id = "NeonCyan",
		name = "Neon Cyan",
		color = Color3.fromRGB(0, 230, 255),
		material = Enum.Material.Neon,
		cost = 0,
		vip = true,
	},
	{
		id = "NeonLime",
		name = "Neon Lime",
		color = Color3.fromRGB(150, 255, 50),
		material = Enum.Material.Neon,
		cost = 0,
		vip = true,
	},
}
Config.DefaultPaint = "Red"

-- Robux store. Create the passes/products in the Creator Hub, then paste
-- their ids here. id = 0 means "not set up yet" (shown as Coming soon).
-- priceHint is only shown if the real price can't be fetched.
Config.Monetization = {
	GamePasses = {
		DoubleCoins = {
			id = 0,
			name = "2x Coins",
			description = "Earn double coins from every trick.",
			priceHint = 149,
		},
		VIP = {
			id = 0,
			name = "VIP",
			description = "3 exclusive neon paints and a [VIP] chat tag.",
			priceHint = 199,
		},
	},
	PassOrder = { "DoubleCoins", "VIP" },
	CoinPacks = {
		{ id = 0, name = "Coin Pouch", coins = 250, priceHint = 49 },
		{ id = 0, name = "Coin Bag", coins = 700, priceHint = 99, tag = "Popular" },
		{ id = 0, name = "Coin Chest", coins = 2000, priceHint = 249 },
		{ id = 0, name = "Coin Vault", coins = 6000, priceHint = 599, tag = "Best value" },
	},
	PremiumCoinBonus = 0.2, -- Roblox Premium members earn +20% trick coins
	ReceiptHistoryLimit = 50, -- purchase ids remembered per player
}

-- Effects. Sound ids can be swapped for Creator Store audio (rbxassetid://...).
Config.Effects = {
	Sounds = {
		Trick = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.6, pitch = 1.2 },
		Land = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.8, pitch = 1 },
		Crash = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 1, pitch = 0.6 },
		Boost = { id = "rbxasset://sounds/action_jump.mp3", volume = 0.7, pitch = 0.7 },
		Coin = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.4, pitch = 1.8 },
	},
	BoostFov = 85, -- camera field of view while boosting
	NormalFov = 70,
	CrashShake = 0.6, -- studs of camera shake on a crash
	CalloutMinPoints = 300, -- smaller landings aren't announced to others
	CalloutDuration = 2, -- seconds a callout stays above a kart
}

Config.Remotes = {
	KartRequestCooldown = 3, -- seconds between RequestKart calls per player
	BuyUpgradeCooldown = 0.25, -- seconds between BuyUpgrade calls per player
	PaintActionCooldown = 0.25, -- seconds between PaintAction calls per player
}

Config.Input = {
	RespawnKey = Enum.KeyCode.R,
	RespawnGamepad = Enum.KeyCode.ButtonY,
}

return Config
