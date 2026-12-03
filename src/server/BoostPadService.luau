--!strict
-- Boosts any kart whose chassis is over a boost pad (workspace.Park.BoostPads).
-- Checked on the server every Heartbeat, so clients can't fake a boost.

local RunService = game:GetService("RunService")

local KartService = require(script.Parent.KartService)

local BoostPadService = {}

local PAD_HEIGHT = 4 -- studs above a pad that still count as "on" it

local function isOver(pad: BasePart, position: Vector3): boolean
	local localPos = pad.CFrame:PointToObjectSpace(position)
	local half = pad.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Z) <= half.Z and localPos.Y >= 0 and localPos.Y <= PAD_HEIGHT
end

function BoostPadService.start(park: Model)
	local folder = park:WaitForChild("BoostPads")
	local pads: { BasePart } = {}
	for _, child in folder:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(pads, child)
		end
	end

	RunService.Heartbeat:Connect(function()
		for player, kart in KartService.getKarts() do
			local position = kart.chassis.Position
			for _, pad in pads do
				if isOver(pad, position) then
					KartService.boost(player)
					break
				end
			end
		end
	end)
end

return BoostPadService
