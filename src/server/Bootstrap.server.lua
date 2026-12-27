--!strict
-- Place this Script directly inside ServerScriptService.
local PlayerDataService = require(script.Parent.PlayerDataService)
local SummitService = require(script.Parent.SummitService)
local LeaderboardBoardService = require(script.Parent.LeaderboardBoardService)
local RegionService = require(script.Parent.RegionService)
local MonetizationService = require(script.Parent.MonetizationService)
local DonationReceiptService = require(script.Parent.DonationReceiptService)

PlayerDataService.Init()
SummitService.Init()
LeaderboardBoardService.Init()
RegionService.Init()
MonetizationService.Init()
DonationReceiptService.Init()
