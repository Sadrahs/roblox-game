--!strict
-- Kart paints: buying with coins, equipping, and painting the kart.
-- Handles the PaintAction RemoteFunction: (action: "buy" | "equip", id: string).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local KartService = require(script.Parent.KartService)
local Paints = require(ReplicatedStorage.Shared.Paints)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local PaintService = {}

local lastRequest: { [Player]: number } = {}

-- Extra rule hook for paints that need more than coins (e.g. VIP).
-- Returns an error message if the player may not use the paint.
local function lockedReason(_player: Player, paint: Paints.Paint): string?
	if paint.vip then
		return "VIP only."
	end
	return nil
end

function PaintService.setLockRule(rule: (Player, Paints.Paint) -> string?)
	lockedReason = rule
end

local function applyTo(kart: KartService.Kart, paintId: string)
	local paint = Paints.get(paintId) or Paints.get(Config.DefaultPaint)
	if not paint then
		return
	end
	kart.chassis.Color = paint.color
	kart.chassis.Material = paint.material or Enum.Material.Metal
end

function PaintService.repaint(player: Player)
	local data = PlayerData.get(player)
	local kart = KartService.getKarts()[player]
	if data and kart then
		applyTo(kart, data.paint)
	end
end

local function buy(player: Player, paint: Paints.Paint): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Your data is still loading."
	end
	if data.paints[paint.id] then
		return false, "You already own this."
	end
	local reason = lockedReason(player, paint)
	if reason then
		return false, reason
	end
	if data.coins < paint.cost then
		return false, "Not enough coins."
	end
	PlayerData.update(player, function(d)
		d.coins -= paint.cost
		d.paints[paint.id] = true
		d.paint = paint.id -- equip right away
	end)
	PaintService.repaint(player)
	return true, "Unlocked " .. paint.name .. "!"
end

local function equip(player: Player, paint: Paints.Paint): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Your data is still loading."
	end
	if not data.paints[paint.id] then
		return false, "You don't own this yet."
	end
	PlayerData.update(player, function(d)
		d.paint = paint.id
	end)
	PaintService.repaint(player)
	return true, "Equipped " .. paint.name .. "."
end

local function onPaintAction(player: Player, action: unknown, id: unknown, ...: unknown): (boolean, string)
	if select("#", ...) > 0 or typeof(action) ~= "string" or typeof(id) ~= "string" then
		return false, "Invalid request."
	end
	local paint = Paints.get(id)
	if not paint then
		return false, "Unknown paint."
	end
	local now = os.clock()
	local last = lastRequest[player]
	if last and now - last < Config.Remotes.PaintActionCooldown then
		return false, "Slow down!"
	end
	lastRequest[player] = now

	if action == "buy" then
		return buy(player, paint)
	elseif action == "equip" then
		return equip(player, paint)
	end
	return false, "Invalid request."
end

function PaintService.start()
	Remotes.func("PaintAction").OnServerInvoke = onPaintAction

	KartService.kartSpawned:connect(function(player, kart)
		local data = PlayerData.get(player)
		applyTo(kart, if data then data.paint else Config.DefaultPaint)
	end)
	PlayerData.loaded:connect(function(player)
		PaintService.repaint(player) -- kart may have spawned before data loaded
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return PaintService
