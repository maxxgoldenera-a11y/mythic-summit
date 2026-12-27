--!strict
-- Physical global Top 100 summit board.
-- Tag a Workspace BasePart with CollectionService tag "TopSummitsBoard".

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local LeaderboardService = require(script.Parent.LeaderboardService)

local BoardService = {}
local REFRESH_SECONDS = 60
local MAX_ROWS = 100
local ROW_HEIGHT = 42
local nameCache: {[number]: string} = {}

local function getName(userId: number): string
	if nameCache[userId] then return nameCache[userId] end
	local success, result = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local name = if success and typeof(result) == "string" then result else ("Player " .. tostring(userId))
	nameCache[userId] = name
	return name
end

local function makeLabel(parent: Instance, name: string, text: string, size: UDim2, position: UDim2, font: Enum.Font, textSize: number, color: Color3)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.Font = font
	label.Text = text
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

local function buildGui(part: BasePart): (SurfaceGui, ScrollingFrame, UIListLayout)
	local old = part:FindFirstChild("MythicSummitLeaderboard")
	if old then old:Destroy() end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "MythicSummitLeaderboard"
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(1600, 900)
	gui.LightInfluence = 0
	gui.PixelsPerStud = 55
	gui.Parent = part

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(24, 34, 42)
	root.BorderSizePixel = 0
	root.Parent = gui

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(1, 0, 0, 10)
	accent.BackgroundColor3 = Color3.fromRGB(232, 201, 157)
	accent.BorderSizePixel = 0
	accent.Parent = root

	makeLabel(root, "Title", "MYTHIC SUMMIT", UDim2.new(1, -70, 0, 76), UDim2.fromOffset(35, 24), Enum.Font.GothamBlack, 48, Color3.fromRGB(233, 244, 241))
	makeLabel(root, "Subtitle", "TOP 100 SUMMITS  •  GLOBAL", UDim2.new(1, -70, 0, 42), UDim2.fromOffset(35, 105), Enum.Font.GothamBold, 27, Color3.fromRGB(169, 200, 200))
	makeLabel(root, "ColumnRank", "RANK", UDim2.fromOffset(130, 34), UDim2.fromOffset(42, 160), Enum.Font.GothamBold, 19, Color3.fromRGB(232, 201, 157))
	makeLabel(root, "ColumnPlayer", "PLAYER", UDim2.new(1, -390, 0, 34), UDim2.fromOffset(190, 160), Enum.Font.GothamBold, 19, Color3.fromRGB(232, 201, 157))
	local scoreHeader = makeLabel(root, "ColumnSummits", "SUMMITS", UDim2.fromOffset(170, 34), UDim2.new(1, -210, 0, 160), Enum.Font.GothamBold, 19, Color3.fromRGB(232, 201, 157))
	scoreHeader.TextXAlignment = Enum.TextXAlignment.Right

	local list = Instance.new("ScrollingFrame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(35, 200)
	list.Size = UDim2.new(1, -70, 1, -225)
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.ScrollBarThickness = 14
	list.ScrollBarImageColor3 = Color3.fromRGB(232, 201, 157)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Active = true
	list.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	return gui, list, layout
end

local function refresh(part: BasePart)
	if not part.Parent then return end
	local gui = part:FindFirstChild("MythicSummitLeaderboard") :: SurfaceGui?
	local list: ScrollingFrame?
	local layout: UIListLayout?
	if not gui then
		gui, list, layout = buildGui(part)
	else
		local root = gui:FindFirstChild("Root")
		list = root and root:FindFirstChild("Rows") :: ScrollingFrame?
		layout = list and list:FindFirstChildOfClass("UIListLayout")
	end
	if not list or not layout then return end

	for _, child in list:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
	end

	local entries, err = LeaderboardService.GetTopSummits(MAX_ROWS)
	if not entries then
		makeLabel(list, "Unavailable", err or "Leaderboard unavailable", UDim2.new(1, 0, 0, 65), UDim2.new(), Enum.Font.Gotham, 24, Color3.fromRGB(255, 190, 150))
		list.CanvasSize = UDim2.new(0, 0, 0, 80)
		return
	end

	if #entries == 0 then
		makeLabel(list, "Empty", "No summit records yet. Be the first!", UDim2.new(1, 0, 0, 65), UDim2.new(), Enum.Font.Gotham, 24, Color3.fromRGB(233, 244, 241))
		list.CanvasSize = UDim2.new(0, 0, 0, 80)
		return
	end

	for rank, entry in entries do
		local row = Instance.new("Frame")
		row.Name = "Rank" .. tostring(rank)
		row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
		row.BackgroundColor3 = if rank <= 3 then Color3.fromRGB(58, 67, 69) else Color3.fromRGB(43, 57, 66)
		row.BackgroundTransparency = 0.08
		row.BorderSizePixel = 0
		row.LayoutOrder = rank
		row.Parent = list

		local rankColor = if rank == 1 then Color3.fromRGB(255, 211, 105) elseif rank == 2 then Color3.fromRGB(205, 216, 225) elseif rank == 3 then Color3.fromRGB(210, 151, 112) else Color3.fromRGB(232, 201, 157)
		makeLabel(row, "Rank", string.format("#%03d", rank), UDim2.fromOffset(125, ROW_HEIGHT), UDim2.fromOffset(16, 0), Enum.Font.GothamBlack, 20, rankColor)
		makeLabel(row, "Player", getName(entry.UserId), UDim2.new(1, -360, 1, 0), UDim2.fromOffset(155, 0), Enum.Font.GothamBold, 19, Color3.fromRGB(233, 244, 241))
		local score = makeLabel(row, "Summits", tostring(entry.Summits), UDim2.fromOffset(160, ROW_HEIGHT), UDim2.new(1, -185, 0, 0), Enum.Font.GothamBlack, 20, Color3.fromRGB(185, 217, 208))
		score.TextXAlignment = Enum.TextXAlignment.Right
	end

	list.CanvasSize = UDim2.new(0, 0, 0, math.max(list.AbsoluteSize.Y, layout.AbsoluteContentSize.Y + 12))
end

function BoardService.Init()
	local boards: {[Instance]: boolean} = {}
	local function register(instance: Instance)
		if boards[instance] then return end
		if not instance:IsA("BasePart") then
			warn("TopSummitsBoard tag must be applied to a BasePart:", instance:GetFullName())
			return
		end
		boards[instance] = true
		task.spawn(function()
			while instance.Parent do
				refresh(instance)
				task.wait(REFRESH_SECONDS)
			end
			boards[instance] = nil
		end)
	end

	for _, instance in CollectionService:GetTagged("TopSummitsBoard") do register(instance) end
	CollectionService:GetInstanceAddedSignal("TopSummitsBoard"):Connect(register)
end

return BoardService
