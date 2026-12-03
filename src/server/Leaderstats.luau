--!strict
-- Creates and updates the player-list leaderstats (Score, Coins).

local Leaderstats = {}

export type StatName = "Score" | "Coins"

function Leaderstats.create(player: Player)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		local newFolder = Instance.new("Folder")
		newFolder.Name = "leaderstats"
		newFolder.Parent = player
		folder = newFolder
	end
	for _, name in { "Score", "Coins" } do
		if not (folder :: Instance):FindFirstChild(name) then
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = folder
		end
	end
end

function Leaderstats.set(player: Player, name: StatName, value: number)
	local folder = player:FindFirstChild("leaderstats")
	local stat = folder and folder:FindFirstChild(name)
	if stat and stat:IsA("IntValue") then
		stat.Value = value
	end
end

return Leaderstats
