--!strict
-- Physical Top Summits board.
-- Tag a Workspace BasePart with CollectionService tag "TopSummitsBoard".
-- The board is generated on the server; no client RemoteEvent is required.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local LeaderboardService = require(script.Parent.LeaderboardService)

local BoardService = {}
local REFRESH_SECONDS = 60
local MAX_ROWS = 10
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

local function buildGui(part: BasePart): SurfaceGui
	local old = part:FindFirstChild("MythicSummitLeaderboard")
	if old then old:Destroy() end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "MythicSummitLeaderboard"
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(900, 1100)
	gui.LightInfluence = 0
	gui.PixelsPerStud = 50
	gui.Parent = part

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(24, 34, 42)
	root.BorderSizePixel = 0
	root.Parent = gui

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(1, 0, 0, 12)
	accent.BackgroundColor3 = Color3.fromRGB(232, 201, 157)
	accent.BorderSizePixel = 0
	accent.Parent = root

	makeLabel(root, "Title", "MYTHIC SUMMIT", UDim2.new(1, -70, 0, 90), UDim2.fromOffset(35, 35), Enum.Font.GothamBlack, 48, Color3.fromRGB(233, 244, 241))
	makeLabel(root, "Subtitle", "TOP SUMMITS  •  GLOBAL", UDim2.new(1, -70, 0, 55), UDim2.fromOffset(35, 125), Enum.Font.GothamBold, 28, Color3.fromRGB(169, 200, 200))

	local list = Instance.new("Frame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(35, 215)
	list.Size = UDim2.new(1, -70, 1, -245)
	list.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	return gui
end

local function refresh(part: BasePart)
	if not part.Parent then return end
	local gui = part:FindFirstChild("MythicSummitLeaderboard") :: SurfaceGui?
	if not gui then gui = buildGui(part) end
	local root = gui:FindFirstChild("Root")
	local list = root and root:FindFirstChild("Rows")
	if not list then return end

	for _, child in list:GetChildren() do
		if child:IsA("Frame") then child:Destroy() end
	end

	local entries, err = LeaderboardService.GetTopSummits(MAX_ROWS)
	if not entries then
		makeLabel(list, "Unavailable", err or "Leaderboard unavailable", UDim2.new(1, 0, 0, 65), UDim2.new(), Enum.Font.Gotham, 24, Color3.fromRGB(255, 190, 150))
		return
	end

	if #entries == 0 then
		makeLabel(list, "Empty", "No summit records yet. Be the first!", UDim2.new(1, 0, 0, 65), UDim2.new(), Enum.Font.Gotham, 24, Color3.fromRGB(233, 244, 241))
		return
	end

	for rank, entry in entries do
		local row = Instance.new("Frame")
		row.Name = "Rank" .. tostring(rank)
		row.Size = UDim2.new(1, 0, 0, 68)
		row.BackgroundColor3 = Color3.fromRGB(43, 57, 66)
		row.BackgroundTransparency = 0.12
		row.BorderSizePixel = 0
		row.LayoutOrder = rank
		row.Parent = list

		makeLabel(row, "Rank", string.format("%02d", rank), UDim2.fromOffset(75, 68), UDim2.fromOffset(14, 0), Enum.Font.GothamBlack, 27, Color3.fromRGB(232, 201, 157))
		makeLabel(row, "Player", getName(entry.UserId), UDim2.new(1, -260, 1, 0), UDim2.fromOffset(100, 0), Enum.Font.GothamBold, 25, Color3.fromRGB(233, 244, 241))
		local score = makeLabel(row, "Summits", tostring(entry.Summits), UDim2.fromOffset(120, 68), UDim2.new(1, -135, 0, 0), Enum.Font.GothamBlack, 27, Color3.fromRGB(185, 217, 208))
		score.TextXAlignment = Enum.TextXAlignment.Right
	end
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

	for _, instance in CollectionService:GetTagged("TopSummitsBoard") do
		register(instance)
	end
	CollectionService:GetInstanceAddedSignal("TopSummitsBoard"):Connect(register)
end

return BoardService
