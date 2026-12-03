--!strict
-- Client entry point: wires up input controllers.

local RespawnInput = require(script.Parent.RespawnInput)
local StuntHud = require(script.Parent.StuntHud)

RespawnInput.start()
StuntHud.start()
