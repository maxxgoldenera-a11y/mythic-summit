--!strict
-- First Summit badge. The ID remains zero until the experience badge is configured.
-- Badge failures never block a Summit award or the story sequence.
local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local PlayerDataService = require(script.Parent.PlayerDataService)

local Service = {}
local attempted: {[Player]: boolean} = setmetatable({}, {__mode = "k"}) :: any
local inFlight: {[Player]: boolean} = setmetatable({}, {__mode = "k"}) :: any

function Service.TryAward(player: Player): boolean
	local badgeId = Config.Badges.FirstSummit
	if typeof(badgeId) ~= "number" or badgeId <= 0 or badgeId >= math.huge or badgeId % 1 ~= 0 then
		return false
	end
	if attempted[player] or inFlight[player] or not PlayerDataService.IsLoaded(player) or not Session.IsReady(player) then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if not profile or profile.Summits < 1 then return false end

	inFlight[player] = true
	local function finish(success: boolean)
		inFlight[player] = nil
		if success then attempted[player] = true end
	end

	local infoOk, badgeInfo = pcall(function()
		return BadgeService:GetBadgeInfoAsync(badgeId)
	end)
	if not infoOk or typeof(badgeInfo) ~= "table" or badgeInfo.IsEnabled ~= true then
		warn("MYTHIC SUMMIT: First Summit badge is unavailable or disabled", badgeId, badgeInfo)
		finish(false)
		return false
	end
	if not PlayerDataService.IsLoaded(player) or not Session.IsReady(player) then
		finish(false)
		return false
	end

	local hasOk, hasBadge = pcall(function()
		return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
	end)
	if not hasOk then
		warn("MYTHIC SUMMIT: could not verify First Summit badge ownership", player.UserId, hasBadge)
		finish(false)
		return false
	end
	if hasBadge then
		finish(true)
		return true
	end
	if player.Parent ~= Players or not PlayerDataService.IsLoaded(player) or not Session.IsReady(player) then
		finish(false)
		return false
	end

	local awardOk, awarded = pcall(function()
		return BadgeService:AwardBadgeAsync(player.UserId, badgeId)
	end)
	if not awardOk or awarded ~= true then
		warn("MYTHIC SUMMIT: First Summit badge award failed", player.UserId, awarded)
		finish(false)
		return false
	end
	finish(true)
	return true
end

local function tryAfterProfileLoad(player: Player)
	task.spawn(function()
		local deadline = os.clock() + 60
		while player.Parent == Players and not PlayerDataService.IsLoaded(player) and os.clock() < deadline do
			task.wait(0.1)
		end
		if player.Parent == Players then
			Service.TryAward(player)
		end
	end)
end

function Service.Init()
	local badgeId = Config.Badges.FirstSummit
	if typeof(badgeId) ~= "number" or badgeId <= 0 then return end
	Players.PlayerAdded:Connect(tryAfterProfileLoad)
	for _, player in Players:GetPlayers() do
		tryAfterProfileLoad(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		attempted[player] = nil
		inFlight[player] = nil
	end)
end

return Service
