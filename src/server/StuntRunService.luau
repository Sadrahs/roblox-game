--!strict
-- Timed Stunt Run: a fresh kart at the spawn, a countdown, then every scored
-- landing for Config.StuntRun.Duration seconds adds to one run score.
-- At the end the best run is saved and bonus coins are paid out.
-- Remotes: StuntRunRequest (client -> server, no payload),
--          StuntRunEvent (server -> client, phase updates).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local KartService = require(script.Parent.KartService)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local ScoreService = require(script.Parent.ScoreService)
local Signal = require(ReplicatedStorage.Shared.Signal)

type Run = {
	id: number,
	live: boolean, -- false during the countdown
	score: number,
}

local StuntRunService = {}

-- Fires (player, score) when a run ends normally.
StuntRunService.finished = Signal.new() :: Signal.Signal<Player, number>

local runs: { [Player]: Run } = {}
local lastRequest: { [Player]: number } = {}
local nextRunId = 0
local runEvent: RemoteEvent

function StuntRunService.isRunning(player: Player): boolean
	return runs[player] ~= nil
end

local function finish(player: Player, run: Run)
	if runs[player] ~= run then
		return -- cancelled or replaced
	end
	runs[player] = nil

	local cfg = Config.StuntRun
	local data = PlayerData.get(player)
	local previousBest = if data then data.bestRun else 0
	local newBest = run.score > previousBest
	local coins = run.score // cfg.PointsPerBonusCoin + (if newBest and run.score > 0 then cfg.NewBestBonus else 0)

	PlayerData.update(player, function(d)
		d.coins += coins
		if newBest then
			d.bestRun = run.score
		end
	end)

	runEvent:FireClient(player, {
		phase = "result",
		score = run.score,
		best = math.max(previousBest, run.score),
		newBest = newBest,
		coins = coins,
	})
	StuntRunService.finished:fire(player, run.score)
end

local function start(player: Player)
	nextRunId += 1
	local run: Run = { id = nextRunId, live = false, score = 0 }
	runs[player] = run

	KartService.spawnKart(player) -- everyone starts fresh at the spawn
	local cfg = Config.StuntRun
	runEvent:FireClient(player, { phase = "countdown", seconds = cfg.Countdown })

	task.delay(cfg.Countdown, function()
		if runs[player] ~= run then
			return
		end
		run.live = true
		runEvent:FireClient(player, { phase = "go", duration = cfg.Duration })
		task.delay(cfg.Duration, finish, player, run)
	end)
end

local function cancel(player: Player)
	if runs[player] then
		runs[player] = nil
		if player.Parent == Players then
			runEvent:FireClient(player, { phase = "cancelled" })
		end
	end
end

local function onRequest(player: Player, ...: unknown)
	if select("#", ...) > 0 then
		return
	end
	local now = os.clock()
	local last = lastRequest[player]
	if last and now - last < Config.StuntRun.RequestCooldown then
		return
	end
	lastRequest[player] = now

	if runs[player] or not PlayerData.isLoaded(player) then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	start(player)
end

function StuntRunService.start()
	runEvent = Remotes.event("StuntRunEvent") -- server -> client only
	runEvent.OnServerEvent:Connect(function() end)
	Remotes.event("StuntRunRequest").OnServerEvent:Connect(onRequest)

	ScoreService.scored:connect(function(player, landing)
		local run = runs[player]
		if run and run.live then
			run.score += landing.points
			runEvent:FireClient(player, { phase = "score", score = run.score })
		end
	end)

	local function watchCharacter(player: Player)
		local function hook(character: Model)
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			humanoid.Died:Connect(function()
				cancel(player)
			end)
		end
		player.CharacterAdded:Connect(hook)
		if player.Character then
			task.spawn(hook, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watchCharacter)
	for _, player in Players:GetPlayers() do
		watchCharacter(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		cancel(player)
		lastRequest[player] = nil
	end)
end

return StuntRunService
