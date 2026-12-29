--!strict
-- Minimalist single-list Title Collection. No title categories or cards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MythicAchievementRemotes")
local getState = remotes:WaitForChild("GetState") :: RemoteFunction
local setTitle = remotes:WaitForChild("SetTitle") :: RemoteFunction
local setTitlesHidden = remotes:WaitForChild("SetTitlesHidden") :: RemoteFunction

local gui = Instance.new("ScreenGui")
gui.Name = "MythicTitleCollection"
gui.ResetOnSpawn = false
gui.DisplayOrder = 26
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(54, 36)
toggle.Position = UDim2.new(1, -64, 0, 210)
toggle.Text = "TITLE"
toggle.BackgroundColor3 = Color3.fromRGB(70, 62, 46)
toggle.TextColor3 = Color3.fromRGB(245, 222, 165)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 10
toggle.Parent = gui
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(330, 370)
panel.Position = UDim2.new(0.5, -165, 0.5, -185)
panel.BackgroundColor3 = Color3.fromRGB(26, 29, 31)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(174, 149, 94)
stroke.Parent = panel

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -48, 0, 30)
header.Position = UDim2.fromOffset(12, 5)
header.BackgroundTransparency = 1
header.Text = "TITLE COLLECTION"
header.TextColor3 = Color3.fromRGB(245, 224, 177)
header.Font = Enum.Font.GothamBold
header.TextSize = 14
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(30, 28)
close.Position = UDim2.new(1, -36, 0, 6)
close.Text = "×"
close.BackgroundColor3 = Color3.fromRGB(52, 58, 60)
close.TextColor3 = Color3.fromRGB(245, 245, 235)
close.Font = Enum.Font.GothamBold
close.TextSize = 20
close.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -16, 0, 230)
list.Position = UDim2.fromOffset(8, 42)
list.BackgroundColor3 = Color3.fromRGB(37, 43, 45)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new()
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 6)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 3)
layout.Parent = list
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 6)
end)

local detailName = Instance.new("TextLabel")
detailName.Size = UDim2.new(1, -16, 0, 24)
detailName.Position = UDim2.fromOffset(8, 278)
detailName.BackgroundTransparency = 1
detailName.Text = "Select a title"
detailName.TextColor3 = Color3.fromRGB(245, 224, 177)
detailName.Font = Enum.Font.GothamBold
detailName.TextSize = 12
detailName.TextXAlignment = Enum.TextXAlignment.Left
detailName.Parent = panel

local requirement = Instance.new("TextLabel")
requirement.Size = UDim2.new(1, -16, 0, 30)
requirement.Position = UDim2.fromOffset(8, 302)
requirement.BackgroundTransparency = 1
requirement.Text = ""
requirement.TextColor3 = Color3.fromRGB(205, 207, 198)
requirement.Font = Enum.Font.Gotham
requirement.TextSize = 10
requirement.TextWrapped = true
requirement.TextXAlignment = Enum.TextXAlignment.Left
requirement.Parent = panel

local equipButton = Instance.new("TextButton")
equipButton.Size = UDim2.fromOffset(100, 28)
equipButton.Position = UDim2.fromOffset(8, 336)
equipButton.Text = "Equip"
equipButton.BackgroundColor3 = Color3.fromRGB(82, 95, 76)
equipButton.TextColor3 = Color3.fromRGB(245, 245, 235)
equipButton.Font = Enum.Font.GothamBold
equipButton.TextSize = 11
equipButton.Parent = panel
Instance.new("UICorner", equipButton).CornerRadius = UDim.new(0, 6)

local hideButton = Instance.new("TextButton")
hideButton.Size = UDim2.fromOffset(190, 28)
hideButton.Position = UDim2.fromOffset(118, 336)
hideButton.Text = "Hide Title: Off"
hideButton.BackgroundColor3 = Color3.fromRGB(58, 64, 66)
hideButton.TextColor3 = Color3.fromRGB(235, 235, 225)
hideButton.Font = Enum.Font.GothamBold
hideButton.TextSize = 10
hideButton.Parent = panel
Instance.new("UICorner", hideButton).CornerRadius = UDim.new(0, 6)

local state: any = nil
local selectedId: string? = nil

local function setDetail(title: any)
	selectedId = title.Id
	detailName.Text = title.Icon .. "  " .. title.Name .. (title.Unlocked and "  •  Unlocked" or "  •  Locked")
	requirement.Text = title.Requirement or title.Description or ""
	local active = state.EquippedTitle == title.Id
	equipButton.Text = if not title.Unlocked then "Locked" elseif active then "Unequip" else "Equip"
	equipButton.BackgroundColor3 = if not title.Unlocked then Color3.fromRGB(60, 60, 58) else Color3.fromRGB(82, 95, 76)
end

local function refresh()
	local ok, result = pcall(function() return getState:InvokeServer() end)
	if not ok or typeof(result) ~= "table" then return end
	state = result
	for _, child in list:GetChildren() do
		if child:IsA("TextButton") then child:Destroy() end
	end
	hideButton.Text = if state.TitlesHidden then "Hide Title: On" else "Hide Title: Off"
	for _, title in state.Titles do
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, -6, 0, 32)
		row.BackgroundColor3 = if title.Id == selectedId then Color3.fromRGB(93, 83, 58) else Color3.fromRGB(49, 55, 57)
		row.TextColor3 = if title.Unlocked then Color3.fromRGB(240, 230, 205) else Color3.fromRGB(155, 160, 157)
		row.Font = Enum.Font.Gotham
		row.TextSize = 10
		row.TextXAlignment = Enum.TextXAlignment.Left
		local active = state.EquippedTitle == title.Id
		row.Text = string.format(" %s  %s  %s", title.Icon, title.Name, if active then "• Active" elseif title.Unlocked then "• Unlocked" else "• Locked")
		row.Parent = list
		row.Activated:Connect(function() setDetail(title); refresh() end)
	end
	if selectedId then
		for _, title in state.Titles do
			if title.Id == selectedId then setDetail(title); return end
		end
	end
	if state.Titles[1] then setDetail(state.Titles[1]) end
end

toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then refresh() end
end)
close.Activated:Connect(function() panel.Visible = false end)

equipButton.Activated:Connect(function()
	if not state or not selectedId then return end
	local selected = nil
	for _, title in state.Titles do if title.Id == selectedId then selected = title break end end
	if not selected or not selected.Unlocked then return end
	local nextTitle = if state.EquippedTitle == selectedId then nil else selectedId
	local ok, saved = pcall(function() return setTitle:InvokeServer(nextTitle) end)
	if ok and saved then refresh() end
end)

hideButton.Activated:Connect(function()
	if not state then return end
	local nextHidden = not state.TitlesHidden
	local ok, saved = pcall(function() return setTitlesHidden:InvokeServer(nextHidden) end)
	if ok and saved then refresh() end
end)
