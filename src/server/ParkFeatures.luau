--!strict
-- Builds the stunt features of the park from Parts: kickers, a big jump,
-- a half-pipe, a loop and boost pads. Layout comes from Config.ParkLayout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local ParkFeatures = {}

local PLANK_THICKNESS = 1

local function style(part: BasePart, color: Color3)
	part.Anchored = true
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

-- A wedge whose base is centered on `position` (ground level).
-- launch = true: the low edge faces approaching karts (they drive -Z) so it
-- ramps up. launch = false: high edge faces them, for landing slopes.
local function wedge(parent: Instance, name: string, position: Vector3, size: Vector3, launch: boolean): WedgePart
	local part = Instance.new("WedgePart")
	style(part, Config.Park.RampColor)
	part.Name = name
	part.Size = size
	local rotation = if launch then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	part.CFrame = CFrame.new(position + Vector3.new(0, size.Y / 2, 0)) * rotation
	part.Parent = parent
	return part
end

local function plank(parent: Instance, name: string, size: Vector3, surfaceCFrame: CFrame): Part
	-- surfaceCFrame marks the middle of the riding surface; push the plank
	-- back along its up axis so its top face sits on that surface.
	local part = Instance.new("Part")
	style(part, Config.ParkLayout.TrackColor)
	part.Name = name
	part.Size = size
	part.CFrame = surfaceCFrame * CFrame.new(0, -size.Y / 2, 0)
	part.Parent = parent
	return part
end

local function buildKickers(parent: Instance)
	for i, kicker in Config.ParkLayout.Kickers do
		wedge(parent, "Kicker" .. i, kicker.position, kicker.size, true)
	end
end

local function buildBigJump(parent: Instance)
	local cfg = Config.ParkLayout.BigJump
	wedge(parent, "BigJumpLaunch", cfg.launchPosition, cfg.launchSize, true)
	wedge(parent, "BigJumpLanding", cfg.landingPosition, cfg.landingSize, false)
end

-- Two quarter-pipes facing each other across X, running along Z.
local function buildHalfPipe(parent: Instance)
	local cfg = Config.ParkLayout.HalfPipe
	local model = Instance.new("Model")
	model.Name = "HalfPipe"

	local step = (math.pi / 2) / cfg.segments
	local chord = 2 * cfg.radius * math.sin(step / 2) * 1.05
	for _, side in { -1, 1 } do
		local edgeX = cfg.center.X + side * cfg.flatWidth / 2
		for i = 1, cfg.segments do
			local theta = (i - 0.5) * step
			local surface = Vector3.new(
				edgeX + side * cfg.radius * math.sin(theta),
				cfg.center.Y + cfg.radius * (1 - math.cos(theta)),
				cfg.center.Z
			)
			plank(
				model,
				"Wall" .. i,
				Vector3.new(chord, PLANK_THICKNESS, cfg.length),
				CFrame.new(surface) * CFrame.Angles(0, 0, side * theta)
			)
		end
	end
	model.Parent = parent
end

-- A vertical loop entered heading -Z. It drifts sideways by a bit more than
-- its width over one turn so the exit doesn't hit the entry.
local function buildLoop(parent: Instance)
	local cfg = Config.ParkLayout.Loop
	local model = Instance.new("Model")
	model.Name = "Loop"

	local step = (2 * math.pi) / cfg.segments
	local chord = 2 * cfg.radius * math.sin(step / 2) * 1.1
	local drift = cfg.width * 1.1
	for i = 1, cfg.segments do
		local phi = (i - 0.5) * step
		local surface = Vector3.new(
			cfg.center.X + drift * (i - 0.5) / cfg.segments,
			cfg.center.Y + cfg.radius * (1 - math.cos(phi)),
			cfg.center.Z - cfg.radius * math.sin(phi)
		)
		plank(
			model,
			"Track" .. i,
			Vector3.new(cfg.width, PLANK_THICKNESS, chord),
			CFrame.new(surface) * CFrame.Angles(phi, 0, 0)
		)
	end
	model.Parent = parent
end

local function buildBoostPads(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "BoostPads"
	for i, pad in Config.ParkLayout.BoostPads do
		local part = Instance.new("Part")
		style(part, Color3.fromRGB(0, 220, 255))
		part.Name = "BoostPad" .. i
		part.Material = Enum.Material.Neon
		part.Size = pad.size
		part.Position = pad.position + Vector3.new(0, pad.size.Y / 2, 0)
		part.CanCollide = false
		part.CanQuery = false
		part.Parent = folder
	end
	folder.Parent = parent
end

function ParkFeatures.build(park: Model)
	buildKickers(park)
	buildBigJump(park)
	buildHalfPipe(park)
	buildLoop(park)
	buildBoostPads(park)
end

return ParkFeatures
