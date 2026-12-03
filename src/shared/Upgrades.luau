--!strict
-- Upgrade math shared by server and client. Values come from Config.Upgrades.

local Config = require(script.Parent.Config)

local Upgrades = {}

function Upgrades.isValid(name: string): boolean
	return (Config.Upgrades :: any)[name] ~= nil
end

function Upgrades.maxLevel(name: string): number
	return #(Config.Upgrades :: any)[name].costs
end

-- Price of the next level, or nil when maxed out.
function Upgrades.nextCost(name: string, level: number): number?
	return (Config.Upgrades :: any)[name].costs[level + 1]
end

-- Stat multiplier at a level, e.g. 1.24 for +24%.
function Upgrades.multiplier(name: string, level: number): number
	return 1 + (Config.Upgrades :: any)[name].perLevel * level
end

function Upgrades.attributeName(name: string): string
	return "Upgrade_" .. name
end

return Upgrades
