--!strict
-- R / ButtonY / mobile button asks the server for a fresh kart.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local RespawnInput = {}

local ACTION = "RespawnKart"

function RespawnInput.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local requestKart = remotes:WaitForChild("RequestKart") :: RemoteEvent

	ContextActionService:BindAction(ACTION, function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			requestKart:FireServer()
		end
		return Enum.ContextActionResult.Sink
	end, true, Config.Input.RespawnKey, Config.Input.RespawnGamepad)

	ContextActionService:SetTitle(ACTION, "Kart")
	ContextActionService:SetPosition(ACTION, UDim2.new(1, -170, 1, -150))
end

return RespawnInput
