--!strict
-- Tag the summit finish BasePart with CollectionService tag "SummitFinish".
-- A character can earn at most one summit per spawn. Respawning allows another run.
-- This is a server-side touch pipeline, not a complete anti-teleport/anti-cheat system.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local PlayerDataService = require(script.Parent.PlayerDataService)
local SummitBadgeService = require(script.Parent.SummitBadgeService)
local Session = require(script.Parent.ProfileSessionCoordinator)
local LeaderboardService = require(script.Parent.LeaderboardService)
local RegionLeaderboardService = require(script.Parent.RegionLeaderboardService)
local SummitStoryService = require(script.Parent.SummitStoryService)
local CheckpointService = require(script.Parent.CheckpointService)

local SummitService = {}
local connections: {[Instance]: RBXScriptConnection} = {}

local function formatDuration(milliseconds: number): string
	local totalSeconds = math.floor(milliseconds / 1000)
	local hours = math.floor(totalSeconds / 3600)
	local minutes = math.floor((totalSeconds % 3600) / 60)
	local seconds = totalSeconds % 60
	local millis = milliseconds % 1000
	if hours > 0 then
		return string.format("%02d:%02d:%02d.%03d", hours, minutes, seconds, millis)
	end
	return string.format("%02d:%02d.%03d", minutes, seconds, millis)
end
-- Weak keys prevent old respawned Character models being retained for the server lifetime.
local awardedCharacters = setmetatable({}, {__mode = "k"}) :: {[Model]: boolean}

local function handleTouch(finishPart: BasePart, hit: BasePart)
	local character = hit:FindFirstAncestorOfClass("Model")
	if not character or awardedCharacters[character] then return end

	local player = Players:GetPlayerFromCharacter(character)
	if not player or player.Character ~= character or not PlayerDataService.IsLoaded(player) then return end
	-- Summit awards require the complete ordered route, not merely touching the finish.
	if CheckpointService.GetCheckpointId(player) < 18 then return end
	-- Require a short server-observed traversal interval after checkpoint 18;
	-- this blocks an instant teleport from the final checkpoint into the finish.
	local finalCheckpointAt = CheckpointService.GetLastCheckpointAt(player)
	if not finalCheckpointAt or os.clock() - finalCheckpointAt < 2.5 then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end

	-- Require the server-observed character root to be close to the tagged finish part.
	local maxDistance = math.max(finishPart.Size.Magnitude, 12)
	if (root.Position - finishPart.Position).Magnitude > maxDistance then return end

	awardedCharacters[character] = true
	local expeditionId = CheckpointService.GetExpeditionId(player)
	if not expeditionId then
		awardedCharacters[character] = nil
		return
	end

	-- Persist an idempotent award receipt first. If checkpoint reset is interrupted,
	-- this expedition can retry without granting a second Summit.
	local runTimeMs = CheckpointService.GetRunTimeMs(player)
	local success, total, _awardedNow, newBest = PlayerDataService.AwardSummitForExpedition(player, expeditionId, runTimeMs)
	if not success or not total then
		awardedCharacters[character] = nil
		return
	end
	if not CheckpointService.ResetAfterSummit(player, expeditionId) or not Session.IsReady(player) then
		awardedCharacters[character] = nil
		return
	end
	if newBest and runTimeMs then
		local bestTime = PlayerDataService.GetBestTimeMs(player)
		if bestTime then
			player:SetAttribute("BestTimeNotice", "New personal best  •  " .. formatDuration(bestTime))
		end
	end
	-- Badge service calls may yield; they never block the Summit or story flow.
	task.spawn(SummitBadgeService.TryAward, player)

	-- Run post-award effects only while this generation still owns the profile.
	-- If the durable award/reset completed just before lease loss, the next valid
	-- session restores the saved state; this stale server must not start the story.
	LeaderboardService.SetSummits(player.UserId, total)
	if not Session.IsReady(player) then return end
	local regionId = player:GetAttribute("RegionId")
	if typeof(regionId) == "string" then
		RegionLeaderboardService.SetSummits(player.UserId, regionId, total)
	end
	if not Session.IsReady(player) then return end
	player:SetAttribute("LastSummitAt", os.time())
	SummitStoryService.OnSummitReached(player)
end

local function register(instance: Instance)
	if connections[instance] then return end
	if not instance:IsA("BasePart") then
		warn("SummitFinish tag must be applied to a BasePart:", instance:GetFullName())
		return
	end

	connections[instance] = instance.Touched:Connect(function(hit)
		handleTouch(instance, hit)
	end)
end

function SummitService.Init()
	for _, instance in CollectionService:GetTagged("SummitFinish") do
		register(instance)
	end
	CollectionService:GetInstanceAddedSignal("SummitFinish"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("SummitFinish"):Connect(function(instance)
		local connection = connections[instance]
		if connection then connection:Disconnect() end
		connections[instance] = nil
	end)

	Players.PlayerRemoving:Connect(function(player)
		local character = player.Character
		if character then awardedCharacters[character] = nil end
	end)
end

return SummitService
