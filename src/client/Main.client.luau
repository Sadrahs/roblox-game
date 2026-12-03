--!strict
-- Client entry point: wires up input controllers.

local ChallengesUi = require(script.Parent.ChallengesUi)
local ChatTags = require(script.Parent.ChatTags)
local DailyRewardUi = require(script.Parent.DailyRewardUi)
local Effects = require(script.Parent.Effects)
local RespawnInput = require(script.Parent.RespawnInput)
local ShopUi = require(script.Parent.ShopUi)
local StuntHud = require(script.Parent.StuntHud)
local StuntRunUi = require(script.Parent.StuntRunUi)
local TrickCallouts = require(script.Parent.TrickCallouts)
local TutorialHints = require(script.Parent.TutorialHints)

RespawnInput.start()
StuntHud.start()
ShopUi.start()
StuntRunUi.start()
ChallengesUi.start()
Effects.start()
TrickCallouts.start()
ChatTags.start()
DailyRewardUi.start()
task.spawn(TutorialHints.start) -- runs for a while; don't block
