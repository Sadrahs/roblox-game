--!strict
-- Server entry point: builds the world and starts services.

local AirControl = require(script.Parent.AirControl)
local BoostPadService = require(script.Parent.BoostPadService)
local KartService = require(script.Parent.KartService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local PaintService = require(script.Parent.PaintService)
local ParkBuilder = require(script.Parent.ParkBuilder)
local PlayerData = require(script.Parent.PlayerData)
local ScoreService = require(script.Parent.ScoreService)
local StuntDetector = require(script.Parent.StuntDetector)
local UpgradeService = require(script.Parent.UpgradeService)

local park = ParkBuilder.build()
PlayerData.start()
UpgradeService.start()
KartService.start()
PaintService.start()
BoostPadService.start(park)
StuntDetector.start()
AirControl.start()
ScoreService.start()
LeaderboardService.start(park)
