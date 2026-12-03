--!strict
-- Daily login streak: playing on consecutive UTC days grows the streak and
-- the coin reward (Config.LoginStreak.Rewards). Missing a day resets it.
-- Remote: DailyReward (server -> client) with the streak and reward.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local LoginStreakService = {}

local SECONDS_PER_DAY = 86400

function LoginStreakService.start()
	local dailyReward = Remotes.event("DailyReward") -- server -> client only
	dailyReward.OnServerEvent:Connect(function() end)

	PlayerData.loaded:connect(function(player, data)
		local today = os.time() // SECONDS_PER_DAY
		if data.loginDay == today then
			return -- already rewarded today
		end
		local streak = if data.loginDay == today - 1 then data.loginStreak + 1 else 1
		local rewards = Config.LoginStreak.Rewards
		local reward = rewards[math.min(streak, #rewards)]

		PlayerData.update(player, function(d)
			d.loginDay = today
			d.loginStreak = streak
			d.coins += reward
		end)

		task.delay(Config.LoginStreak.ShowDelay, function()
			if player.Parent then
				dailyReward:FireClient(player, { streak = streak, reward = reward, rewards = rewards })
			end
		end)
	end)
end

return LoginStreakService
