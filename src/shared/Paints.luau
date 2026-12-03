--!strict
-- Paint lookups shared by server and client. Data comes from Config.Paints.

local Config = require(script.Parent.Config)

export type Paint = {
	id: string,
	name: string,
	color: Color3,
	material: Enum.Material?,
	cost: number,
	vip: boolean?,
}

local Paints = {}

local byId: { [string]: Paint } = {}
for _, paint in Config.Paints :: { Paint } do
	byId[paint.id] = paint
end

function Paints.get(id: string): Paint?
	return byId[id]
end

function Paints.list(): { Paint }
	return Config.Paints :: { Paint }
end

-- Parses the "PaintsOwned" attribute ("Blue,Red") into a set.
function Paints.parseOwned(value: unknown): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	if typeof(value) == "string" then
		for id in string.gmatch(value, "[^,]+") do
			owned[id] = true
		end
	end
	return owned
end

return Paints
