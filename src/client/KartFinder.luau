--!strict
-- Finds a player's kart in workspace.Karts by its OwnerUserId attribute.

local KartFinder = {}

function KartFinder.find(userId: number): Model?
	local folder = workspace:FindFirstChild("Karts")
	if not folder then
		return nil
	end
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("OwnerUserId") == userId then
			return child
		end
	end
	return nil
end

function KartFinder.emitDust(kart: Model, count: number)
	local dust = kart:FindFirstChild("LandingDust", true)
	if dust and dust:IsA("ParticleEmitter") then
		dust:Emit(count)
	end
end

return KartFinder
