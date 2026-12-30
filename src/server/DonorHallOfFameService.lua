--!strict
-- Global Top 100 donor board with Top 3 avatar podiums. Tag one anchored BasePart with "DonorHallOfFame".
-- Donor totals are read from the server-owned OrderedDataStore written by DonationReceiptService.
-- This module only displays verified totals; it never accepts client-supplied scores.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = require(script.Parent.LocalTestDataStores)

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
local nameCache: {[number]: string} = {}
local nameWaiters: {[number]: {TextLabel}} = {}
local nameQueue: {number} = {}
local nameWorkerRunning = false

local function resolveName(userId: number, label: TextLabel)
	if nameCache[userId] then
		label.Text = nameCache[userId]
		return
	end
	label.Text = "Player " .. tostring(userId)
	if not nameWaiters[userId] then
		nameWaiters[userId] = {}
		table.insert(nameQueue, userId)
	end
	table.insert(nameWaiters[userId], label)
	if nameWorkerRunning then return end
	nameWorkerRunning = true
	task.spawn(function()
		while #nameQueue > 0 do
			local nextUserId = table.remove(nameQueue, 1)
			local ok, result = pcall(function()
				return Players:GetNameFromUserIdAsync(nextUserId)
			end)
			local resolvedName = if ok and typeof(result) == "string" then result else ("Player " .. tostring(nextUserId))
			if ok and typeof(result) == "string" then nameCache[nextUserId] = result end
			for _, waitingLabel in nameWaiters[nextUserId] or {} do
				if waitingLabel.Parent then waitingLabel.Text = resolvedName end
			end
			nameWaiters[nextUserId] = nil
			task.wait(0.1)
		end
		nameWorkerRunning = false
	end)
end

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

	local oldGui = board:FindFirstChild("DonorHallOfFameSign")
	if oldGui then oldGui:Destroy() end
	local sign = Instance.new("SurfaceGui")
	sign.Name = "DonorHallOfFameSign"
	sign.Face = Enum.NormalId.Front
	sign.CanvasSize = Vector2.new(1600, 900)
	sign.LightInfluence = 0
	sign.Active = true
	sign.PixelsPerStud = 55
	sign.Parent = board

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(24, 30, 38)
	root.BorderSizePixel = 0
	root.Parent = sign

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(1, 0, 0, 10)
	accent.BackgroundColor3 = Color3.fromRGB(238, 195, 91)
	accent.BorderSizePixel = 0
	accent.Parent = root

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(34, 20)
	title.Size = UDim2.new(1, -68, 0, 72)
	title.Font = Enum.Font.GothamBlack
	title.Text = "MYTHIC SUMMIT  •  DONOR HALL OF FAME"
	title.TextSize = 43
	title.TextColor3 = Color3.fromRGB(238, 219, 166)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = root

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.BackgroundTransparency = 1
	subtitle.Position = UDim2.fromOffset(36, 92)
	subtitle.Size = UDim2.new(1, -72, 0, 42)
	subtitle.Font = Enum.Font.GothamBold
	subtitle.Text = "TOP 100 DONORS  •  GLOBAL  •  ROBUX CONTRIBUTIONS"
	subtitle.TextSize = 23
	subtitle.TextColor3 = Color3.fromRGB(183, 198, 207)
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Parent = root

	local columns = Instance.new("Frame")
	columns.Name = "Columns"
	columns.BackgroundTransparency = 1
	columns.Position = UDim2.fromOffset(38, 145)
	columns.Size = UDim2.new(1, -76, 0, 32)
	columns.Parent = root

	local function columnLabel(name: string, text: string, x: number, width: number, align: Enum.TextXAlignment?)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(x, 0)
		label.Size = UDim2.fromOffset(width, 32)
		label.Font = Enum.Font.GothamBold
		label.Text = text
		label.TextSize = 18
		label.TextColor3 = Color3.fromRGB(238, 195, 91)
		label.TextXAlignment = align or Enum.TextXAlignment.Left
		label.Parent = columns
	end
	columnLabel("RankHeader", "RANK", 10, 130)
	columnLabel("DonorHeader", "DONOR", 165, 850)
	columnLabel("TotalHeader", "TOTAL DONATED", 1050, 440, Enum.TextXAlignment.Right)

	local rows = Instance.new("ScrollingFrame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.BorderSizePixel = 0
	rows.Position = UDim2.fromOffset(30, 185)
	rows.Size = UDim2.new(1, -60, 1, -205)
	rows.CanvasSize = UDim2.new(0, 0, 0, 0)
	rows.ScrollBarThickness = 14
	rows.ScrollBarImageColor3 = Color3.fromRGB(238, 195, 91)
	rows.ScrollingDirection = Enum.ScrollingDirection.Y
	rows.Active = true
	rows.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 3)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = rows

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
			return donorStore:GetSortedAsync(false, 100):GetCurrentPage()
		end)
		if ok and typeof(page) == "table" then
			for _, child in rows:GetChildren() do
				if child:IsA("Frame") then child:Destroy() end
			end

			for rank, entry in page do
				local userId = tonumber(entry.key)
				local amount = math.max(0, math.floor(tonumber(entry.value) or 0))
				if userId and amount > 0 then
					local row = Instance.new("Frame")
					row.Name = "DonorRank" .. tostring(rank)
					row.Size = UDim2.new(1, -8, 0, 39)
					row.BackgroundColor3 = if rank <= 3 then Color3.fromRGB(63, 62, 52) else Color3.fromRGB(43, 53, 63)
					row.BackgroundTransparency = 0.08
					row.BorderSizePixel = 0
					row.LayoutOrder = rank
					row.Parent = rows

					local rankLabel = Instance.new("TextLabel")
					rankLabel.Name = "Rank"
					rankLabel.BackgroundTransparency = 1
					rankLabel.Position = UDim2.fromOffset(14, 0)
					rankLabel.Size = UDim2.fromOffset(125, 39)
					rankLabel.Font = Enum.Font.GothamBlack
					rankLabel.Text = string.format("#%03d", rank)
					rankLabel.TextSize = 20
					rankLabel.TextColor3 = if rank == 1 then RANKS[1].Color elseif rank == 2 then RANKS[2].Color elseif rank == 3 then RANKS[3].Color else Color3.fromRGB(218, 225, 230)
					rankLabel.TextXAlignment = Enum.TextXAlignment.Left
					rankLabel.Parent = row

					local donorLabel = Instance.new("TextLabel")
					donorLabel.Name = "Donor"
					donorLabel.BackgroundTransparency = 1
					donorLabel.Position = UDim2.fromOffset(165, 0)
					donorLabel.Size = UDim2.new(1, -650, 1, 0)
					donorLabel.Font = Enum.Font.GothamBold
					donorLabel.TextSize = 19
					donorLabel.TextColor3 = Color3.fromRGB(240, 244, 246)
					donorLabel.TextXAlignment = Enum.TextXAlignment.Left
					donorLabel.TextTruncate = Enum.TextTruncate.AtEnd
					donorLabel.Parent = row
					resolveName(userId, donorLabel)

					local totalLabel = Instance.new("TextLabel")
					totalLabel.Name = "Total"
					totalLabel.BackgroundTransparency = 1
					totalLabel.Position = UDim2.new(1, -470, 0, 0)
					totalLabel.Size = UDim2.fromOffset(445, 39)
					totalLabel.Font = Enum.Font.GothamBlack
					totalLabel.Text = "R$ " .. tostring(amount)
					totalLabel.TextSize = 19
					totalLabel.TextColor3 = Color3.fromRGB(238, 219, 166)
					totalLabel.TextXAlignment = Enum.TextXAlignment.Right
					totalLabel.Parent = row

				end
			end
			rows.CanvasSize = UDim2.new(0, 0, 0, math.max(rows.AbsoluteSize.Y, #page * 42 + 10))

			for rank = 1, 3 do
				local entry = page[rank]
				local userId = if entry then tonumber(entry.key) else nil
				local amount = if entry then math.max(0, math.floor(tonumber(entry.value) or 0)) else 0
				if userId and amount > 0 then
					local existing = states[rank]
					if not existing or existing.UserId ~= userId then
						if existing then existing.Model:Destroy() end
						states[rank] = nil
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
				elseif states[rank] then
					states[rank].Model:Destroy()
					states[rank] = nil
				end
			end
		else
			warn("MYTHIC SUMMIT: donor leaderboard refresh failed", page)
		end
		task.wait(REFRESH_SECONDS)
	end
	for _, state in states do state.Model:Destroy() end
	folder:Destroy()
	sign:Destroy()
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
		local sign = instance:FindFirstChild("DonorHallOfFameSign")
		if sign then sign:Destroy() end
	end)
end

return Service
