--!strict
-- Global Top 3 donor display. Tag one anchored BasePart with "DonorHallOfFame".
-- Donor totals are read from the server-owned OrderedDataStore written by DonationReceiptService.
-- This module only displays verified totals; it never accepts client-supplied scores.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(script.Parent.Config)
local donorStore = DataStoreService:GetOrderedDataStore(Config.DataStores.DonorTotals)

local Service = {}
local REFRESH_SECONDS = 90
local R6_IDLE_ANIMATION_ID = "rbxassetid://180435571"
local R15_IDLE_ANIMATION_ID = "rbxassetid://507766666"
local RANKS = {
	{Offset = 0, Height = 3.1, Color = Color3.fromRGB(238, 195, 91), Name = "GOLDEN SUMMIT"},
	{Offset = -8, Height = 2.2, Color = Color3.fromRGB(185, 195, 205), Name = "SILVER HORIZON"},
	{Offset = 8, Height = 1.6, Color = Color3.fromRGB(190, 125, 82), Name = "BRONZE TRAIL"},
}

type DisplayState = {UserId: number, Model: Model, Amount: number}
local activeBoards: {[Instance]: boolean} = {}
local boardThreads: {[Instance]: thread} = {}

local function makeBillboard(head: BasePart, rank: number, username: string, amount: number)
	local old = head:FindFirstChild("DonorNameplate")
	if old then old:Destroy() end
	local gui = Instance.new("BillboardGui")
	gui.Name = "DonorNameplate"
	gui.Size = UDim2.fromOffset(250, 76)
	gui.StudsOffset = Vector3.new(0, 2.8, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 180
	gui.Parent = head
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 38)
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 24
	title.TextColor3 = RANKS[rank].Color
	title.TextStrokeTransparency = 0.35
	title.Text = "#" .. tostring(rank) .. "  " .. username
	title.Parent = gui
	local total = Instance.new("TextLabel")
	total.BackgroundTransparency = 1
	total.Position = UDim2.fromOffset(0, 36)
	total.Size = UDim2.new(1, 0, 0, 34)
	total.Font = Enum.Font.GothamBold
	total.TextSize = 20
	total.TextColor3 = Color3.fromRGB(245, 245, 238)
	total.TextStrokeTransparency = 0.45
	total.Text = string.format("%s  •  R$ %s", RANKS[rank].Name, tostring(amount))
	total.Parent = gui
end

local function addIdleAnimation(humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = if humanoid.RigType == Enum.HumanoidRigType.R6 then R6_IDLE_ANIMATION_ID else R15_IDLE_ANIMATION_ID
	local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
	if ok and track then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Idle
		track:Play(0.25)
	end
	animation:Destroy()
end

local function createAvatar(board: BasePart, folder: Folder, rank: number, userId: number, amount: number): Model?
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromUserIdAsync(userId)
	end)
	if not ok or not model or not model:IsA("Model") then
		warn("MYTHIC SUMMIT: could not load donor avatar", userId, model)
		return nil
	end
	model.Name = "DonorRank" .. tostring(rank) .. "_" .. tostring(userId)
	model.Parent = folder
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			if descendant ~= root then descendant.Massless = true end
		end
	end
	root.Anchored = true
	local podium = folder:FindFirstChild("Podium" .. tostring(rank)) :: BasePart?
	if podium then
		local standPosition = podium.Position + Vector3.new(0, podium.Size.Y / 2 + 3, 0)
		local front = board.CFrame.LookVector
		model:PivotTo(CFrame.lookAt(standPosition, standPosition + front))
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local nameOk, username = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
		makeBillboard(head, rank, if nameOk then username else ("Player " .. tostring(userId)), amount)
	end
	addIdleAnimation(humanoid)
	return model
end

local function setupBoard(board: BasePart)
	local folder = board:FindFirstChild("DonorHallOfFameDisplays") :: Folder?
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "DonorHallOfFameDisplays"
		folder.Parent = board
	end
	local sign = board:FindFirstChildWhichIsA("SurfaceGui")
	if not sign then
		local newSign = Instance.new("SurfaceGui")
		newSign.Name = "DonorHallOfFameSign"
		newSign.Face = Enum.NormalId.Front
		newSign.CanvasSize = Vector2.new(900, 220)
		newSign.LightInfluence = 0
		newSign.Parent = board
		sign = newSign
	end
	local title = sign:FindFirstChildWhichIsA("TextLabel", true) :: TextLabel?
	if not title then
		title = Instance.new("TextLabel")
		title.Name = "DonorHallOfFameTitle"
		title.BackgroundTransparency = 1
		title.Size = UDim2.fromScale(1, 1)
		title.Font = Enum.Font.GothamBlack
		title.TextScaled = true
		title.Parent = sign
	end
	title.Text = "MYTHIC SUMMIT  •  DONOR HALL OF FAME"
	title.TextColor3 = Color3.fromRGB(238, 219, 166)
	title.TextStrokeTransparency = 0.35
	local base = board.Position - board.CFrame.UpVector * (board.Size.Y / 2 + 3.5)
	local states: {[number]: DisplayState} = {}
	for rank, definition in RANKS do
		local podium = folder:FindFirstChild("Podium" .. tostring(rank)) :: Part?
		if not podium then
			podium = Instance.new("Part")
			podium.Name = "Podium" .. tostring(rank)
			podium.Anchored = true
			podium.CanCollide = true
			podium.Material = Enum.Material.Slate
			podium.Size = Vector3.new(5.5, definition.Height, 5.5)
			podium.Color = definition.Color
			podium.Parent = folder
		end
		local position = base + board.CFrame.RightVector * definition.Offset + board.CFrame.UpVector * (definition.Height / 2)
		podium.CFrame = CFrame.lookAt(position, position + board.CFrame.LookVector)
	end

	while board.Parent and CollectionService:HasTag(board, "DonorHallOfFame") do
		local ok, page = pcall(function()
			return donorStore:GetSortedAsync(false, 3):GetCurrentPage()
		end)
		if ok and typeof(page) == "table" then
			local seen: {[number]: boolean} = {}
			for rank, entry in page do
				local userId = tonumber(entry.key)
				local amount = math.max(0, math.floor(tonumber(entry.value) or 0))
				if userId and amount > 0 and RANKS[rank] then
					seen[rank] = true
					local existing = states[rank]
					if not existing or existing.UserId ~= userId then
						if existing then existing.Model:Destroy() end
						local avatar = createAvatar(board, folder, rank, userId, amount)
						if avatar then states[rank] = {UserId = userId, Model = avatar, Amount = amount} end
					elseif existing.Amount ~= amount then
						local head = existing.Model:FindFirstChild("Head")
						if head and head:IsA("BasePart") then
							local nameOk, username = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
						makeBillboard(head, rank, if nameOk then username else ("Player " .. tostring(userId)), amount)
						end
						existing.Amount = amount
					end
				end
			end
			for rank, existing in states do
				if not seen[rank] then existing.Model:Destroy(); states[rank] = nil end
			end
		else
			warn("MYTHIC SUMMIT: donor leaderboard refresh failed", page)
		end
		task.wait(REFRESH_SECONDS)
	end
	for _, state in states do state.Model:Destroy() end
	folder:Destroy()
end

function Service.Init()
	local function register(instance: Instance)
		if activeBoards[instance] then return end
		if not instance:IsA("BasePart") then
			warn("MYTHIC SUMMIT: DonorHallOfFame tag must be applied to a BasePart", instance:GetFullName())
			return
		end
		activeBoards[instance] = true
		local thread = task.spawn(function()
			setupBoard(instance)
			activeBoards[instance] = nil
			boardThreads[instance] = nil
		end)
		boardThreads[instance] = thread
	end
	for _, instance in CollectionService:GetTagged("DonorHallOfFame") do register(instance) end
	CollectionService:GetInstanceAddedSignal("DonorHallOfFame"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("DonorHallOfFame"):Connect(function(instance)
		activeBoards[instance] = nil
		local thread = boardThreads[instance]
		boardThreads[instance] = nil
		if thread then
			pcall(task.cancel, thread)
		end
		local folder = instance:FindFirstChild("DonorHallOfFameDisplays")
		if folder then folder:Destroy() end
	end)
end

return Service
