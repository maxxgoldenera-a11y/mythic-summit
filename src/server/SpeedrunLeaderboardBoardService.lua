--!strict
-- Tag a Workspace BasePart with "TopSpeedrunBoard" to create the global Top 100 board.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local SpeedrunLeaderboardService = require(script.Parent.SpeedrunLeaderboardService)

local Service = {}
local REFRESH_SECONDS = 60
local boards: {[Instance]: boolean} = {}
local nameCache: {[number]: string} = {}

local function getName(userId: number): string
	if nameCache[userId] then return nameCache[userId] end
	local ok, result = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
	local name = if ok and typeof(result) == "string" then result else ("Player " .. tostring(userId))
	nameCache[userId] = name
	return name
end

local function formatTime(ms: number): string
	local total = math.floor(ms / 1000)
	return string.format("%02d:%02d.%03d", math.floor(total / 60), total % 60, ms % 1000)
end

local function label(parent: Instance, name: string, value: string, size: UDim2, position: UDim2, textSize: number, color: Color3)
	local item = Instance.new("TextLabel")
	item.Name, item.Text = name, value
	item.BackgroundTransparency = 1
	item.Size, item.Position = size, position
	item.Font = Enum.Font.GothamBold
	item.TextSize, item.TextColor3 = textSize, color
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.Parent = parent
	return item
end

local function build(part: BasePart): SurfaceGui
	local old = part:FindFirstChild("MythicTopSpeedruns")
	if old then old:Destroy() end
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face = "MythicTopSpeedruns", Enum.NormalId.Front
	gui.CanvasSize, gui.PixelsPerStud = Vector2.new(900, 2200), 50
	gui.LightInfluence = 0
	gui.Parent = part
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
	root.BorderSizePixel = 0
	root.Parent = gui
	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(1, 0, 0, 12)
	accent.BackgroundColor3 = Color3.fromRGB(183, 243, 107)
	accent.BorderSizePixel = 0
	accent.Parent = root
	label(root, "Title", "MYTHIC SUMMIT", UDim2.new(1, -64, 0, 75), UDim2.fromOffset(32, 25), 42, Color3.fromRGB(245, 247, 249))
	label(root, "Subtitle", "GLOBAL TOP 100  •  SPEEDRUN", UDim2.new(1, -64, 0, 48), UDim2.fromOffset(32, 100), 24, Color3.fromRGB(183, 243, 107))
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name, scroll.Position = "Rows", UDim2.fromOffset(28, 165)
	scroll.Size = UDim2.new(1, -56, 1, -185)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	return gui
end

local function refresh(part: BasePart)
	if not part.Parent then return end
	local gui = part:FindFirstChild("MythicTopSpeedruns") :: SurfaceGui?
	if not gui then gui = build(part) end
	local scroll = gui:FindFirstChild("Root") and gui.Root:FindFirstChild("Rows")
	if not scroll or not scroll:IsA("ScrollingFrame") then return end
	for _, child in scroll:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
	end
	local entries, err = SpeedrunLeaderboardService.GetTop(100)
	if not entries then
		label(scroll, "Unavailable", err or "Unavailable", UDim2.new(1, 0, 0, 42), UDim2.new(), 18, Color3.fromRGB(255, 190, 170))
		return
	end
	if #entries == 0 then
		label(scroll, "Empty", "No verified speedrun records yet.", UDim2.new(1, 0, 0, 42), UDim2.new(), 18, Color3.fromRGB(245, 247, 249))
		return
	end
	for rank, entry in entries do
		local row = Instance.new("Frame")
		row.Name, row.LayoutOrder = "Rank" .. tostring(rank), rank
		row.Size = UDim2.new(1, -8, 0, 40)
		row.BackgroundColor3 = Color3.fromRGB(38, 46, 54)
		row.BackgroundTransparency = 0.12
		row.BorderSizePixel = 0
		row.Parent = scroll
		label(row, "Rank", string.format("%02d", rank), UDim2.fromOffset(55, 40), UDim2.fromOffset(10, 0), 17, Color3.fromRGB(183, 243, 107))
		label(row, "Player", getName(entry.UserId), UDim2.new(1, -190, 1, 0), UDim2.fromOffset(72, 0), 16, Color3.fromRGB(245, 247, 249))
		local time = label(row, "Time", formatTime(entry.BestTimeMs), UDim2.fromOffset(110, 40), UDim2.new(1, -122, 0, 0), 16, Color3.fromRGB(183, 243, 107))
		time.TextXAlignment = Enum.TextXAlignment.Right
	end
end

local function register(instance: Instance)
	if boards[instance] then return end
	if not instance:IsA("BasePart") then
		warn("TopSpeedrunBoard tag must be applied to a BasePart:", instance:GetFullName())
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

function Service.Init()
	for _, instance in CollectionService:GetTagged("TopSpeedrunBoard") do register(instance) end
	CollectionService:GetInstanceAddedSignal("TopSpeedrunBoard"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("TopSpeedrunBoard"):Connect(function(instance)
		boards[instance] = nil
	end)
end

return Service
