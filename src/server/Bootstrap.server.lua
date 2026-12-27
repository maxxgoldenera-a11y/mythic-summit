--!strict
-- Place this Script directly inside ServerScriptService.
local PlayerDataService = require(script.Parent.PlayerDataService)
local SummitService = require(script.Parent.SummitService)
local LeaderboardBoardService = require(script.Parent.LeaderboardBoardService)

PlayerDataService.Init()
SummitService.Init()
LeaderboardBoardService.Init()
