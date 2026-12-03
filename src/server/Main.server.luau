--!strict
-- Server entry point: builds the world and starts services.

local KartService = require(script.Parent.KartService)
local ParkBuilder = require(script.Parent.ParkBuilder)

ParkBuilder.build()
KartService.start()
