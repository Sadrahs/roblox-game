--!strict
-- Client entry point: wires up input controllers.

local ChallengesUi = require(script.Parent.ChallengesUi)
local RespawnInput = require(script.Parent.RespawnInput)
local ShopUi = require(script.Parent.ShopUi)
local StuntHud = require(script.Parent.StuntHud)
local StuntRunUi = require(script.Parent.StuntRunUi)

RespawnInput.start()
StuntHud.start()
ShopUi.start()
StuntRunUi.start()
ChallengesUi.start()
