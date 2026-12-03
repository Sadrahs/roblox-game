--!strict
-- Builds the stunt park (floor, spawn, ramp) under workspace.Park.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ParkFeatures = require(script.Parent.ParkFeatures)

local ParkBuilder = {}

local function makePart(props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(part :: any)[key] = value
	end
	return part
end

function ParkBuilder.build(): Model
	local existing = workspace:FindFirstChild("Park")
	if existing then
		existing:Destroy()
	end

	local cfg = Config.Park
	local park = Instance.new("Model")
	park.Name = "Park"

	local floor = makePart({
		Name = "Floor",
		Size = cfg.FloorSize,
		Position = Vector3.new(0, -cfg.FloorSize.Y / 2, 0),
		Color = cfg.FloorColor,
		Material = Enum.Material.Grass,
	})
	floor.Parent = park

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = cfg.SpawnPosition
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = park

	-- WedgePart slopes down toward -Z; rotate so the low edge faces the
	-- approaching karts (which drive toward -Z).
	local ramp = Instance.new("WedgePart")
	ramp.Name = "Ramp"
	ramp.Anchored = true
	ramp.Size = cfg.RampSize
	ramp.CFrame = CFrame.new(cfg.RampPosition) * CFrame.Angles(0, math.pi, 0)
	ramp.Color = cfg.RampColor
	ramp.Material = Enum.Material.SmoothPlastic
	ramp.Parent = park

	ParkFeatures.build(park)

	park.Parent = workspace
	return park
end

return ParkBuilder
