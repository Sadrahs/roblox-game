--!strict
-- Server entry point: builds the world and starts services.

local KartService = require(script.Parent.KartService)
local ParkBuilder = require(script.Parent.ParkBuilder)
local PlayerData = require(script.Parent.PlayerData)
local ScoreService = require(script.Parent.ScoreService)
local StuntDetector = require(script.Parent.StuntDetector)

ParkBuilder.build()
PlayerData.start()
KartService.start()
StuntDetector.start()
ScoreService.start()
