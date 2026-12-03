--!strict
-- Marks the first-time tutorial as finished. The hints themselves run on
-- the client; the server only stores that they're done.
-- Remote: TutorialDone (client -> server, no payload, once per session).

local Players = game:GetService("Players")

local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local TutorialService = {}

function TutorialService.start()
	local handled: { [Player]: boolean } = {}
	Remotes.event("TutorialDone").OnServerEvent:Connect(function(player: Player, ...: unknown)
		if select("#", ...) > 0 or handled[player] then
			return
		end
		handled[player] = true
		PlayerData.update(player, function(d)
			d.tutorialDone = true
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		handled[player] = nil
	end)
end

return TutorialService
