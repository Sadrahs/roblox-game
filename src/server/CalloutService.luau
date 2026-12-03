--!strict
-- Tells every client about good landings so they can show a callout above
-- that player's kart ("Double Backflip +2,400"). Server -> client only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local ScoreService = require(script.Parent.ScoreService)

local CalloutService = {}

function CalloutService.start()
	local callout = Remotes.event("TrickCallout")
	callout.OnServerEvent:Connect(function() end) -- ignore anything clients send

	ScoreService.scored:connect(function(player, landing)
		if landing.points < Config.Effects.CalloutMinPoints and #landing.tricks == 0 then
			return
		end
		local text = if #landing.tricks > 0 then table.concat(landing.tricks, " + ") else "Nice air!"
		callout:FireAllClients({
			userId = player.UserId,
			text = text,
			points = landing.points,
		})
	end)
end

return CalloutService
