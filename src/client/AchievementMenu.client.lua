--!strict
-- Dedicated achievement HUD button, list/detail menu, and up-to-three HUD tracker.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MythicAchievementRemotes")
local getState = remotes:WaitForChild("GetState") :: RemoteFunction
local setTracked = remotes:WaitForChild("SetTracked") :: RemoteFunction
local achievementEvent = remotes:WaitForChild("AchievementEvent") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "MythicAchievementMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(54, 36)
toggle.Position = UDim2.new(1, -64, 0, 170)
toggle.Text = "ACH 0/18"
toggle.BackgroundColor3 = Color3.fromRGB(55, 61, 65)
toggle.TextColor3 = Color3.fromRGB(240, 235, 220)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 9
toggle.Parent = gui
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)

local tracker = Instance.new("Frame")
tracker.Size = UDim2.fromOffset(210, 116)
tracker.Position = UDim2.fromOffset(10, 105)
tracker.BackgroundColor3 = Color3.fromRGB(24, 28, 31)
tracker.BackgroundTransparency = 0.3
tracker.Visible = false
tracker.Parent = gui
Instance.new("UICorner", tracker).CornerRadius = UDim.new(0, 8)

local trackerTitle = Instance.new("TextLabel")
trackerTitle.Size = UDim2.new(1, -12, 0, 20)
trackerTitle.Position = UDim2.fromOffset(6, 4)
trackerTitle.BackgroundTransparency = 1
trackerTitle.Text = "TRACKED ACHIEVEMENTS"
trackerTitle.TextColor3 = Color3.fromRGB(232, 211, 164)
trackerTitle.Font = Enum.Font.GothamBold
trackerTitle.TextSize = 9
trackerTitle.TextXAlignment = Enum.TextXAlignment.Left
trackerTitle.Parent = tracker

local trackerRows = {}
for index = 1, 3 do
	local row = Instance.new("TextLabel")
	row.Size = UDim2.new(1, -12, 0, 27)
	row.Position = UDim2.fromOffset(6, 24 + (index - 1) * 28)
	row.BackgroundTransparency = 1
	row.Text = ""
	row.TextColor3 = Color3.fromRGB(238, 238, 228)
	row.Font = Enum.Font.Gotham
	row.TextSize = 10
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextTruncate = Enum.TextTruncate.AtEnd
	row.Parent = tracker
	trackerRows[index] = row
end

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(350, 390)
panel.Position = UDim2.new(0.5, -175, 0.5, -195)
panel.BackgroundColor3 = Color3.fromRGB(25, 29, 32)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(165, 148, 108)
stroke.Parent = panel

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -50, 0, 30)
header.Position = UDim2.fromOffset(12, 5)
header.BackgroundTransparency = 1
header.Text = "ACHIEVEMENTS"
header.TextColor3 = Color3.fromRGB(240, 229, 202)
header.Font = Enum.Font.GothamBold
header.TextSize = 15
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

local countLabel = Instance.new("TextLabel")
countLabel.Size = UDim2.new(1, -20, 0, 20)
countLabel.Position = UDim2.fromOffset(10, 37)
countLabel.BackgroundTransparency = 1
countLabel.Text = "0 / 18 completed"
countLabel.TextColor3 = Color3.fromRGB(198, 202, 197)
countLabel.Font = Enum.Font.Gotham
countLabel.TextSize = 11
countLabel.TextXAlignment = Enum.TextXAlignment.Left
countLabel.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.fromOffset(158, 314)
list.Position = UDim2.fromOffset(8, 65)
list.BackgroundColor3 = Color3.fromRGB(38, 44, 47)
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

local detail = Instance.new("Frame")
detail.Size = UDim2.fromOffset(168, 314)
detail.Position = UDim2.fromOffset(174, 65)
detail.BackgroundColor3 = Color3.fromRGB(36, 42, 45)
detail.Parent = panel
Instance.new("UICorner", detail).CornerRadius = UDim.new(0, 6)

local icon = Instance.new("TextLabel")
icon.Size = UDim2.new(1, -16, 0, 48)
icon.Position = UDim2.fromOffset(8, 6)
icon.BackgroundTransparency = 1
icon.Text = "🏔️"
icon.TextSize = 30
icon.Parent = detail

local nameLabel = Instance.new("TextLabel")
nameLabel.Size = UDim2.new(1, -16, 0, 42)
nameLabel.Position = UDim2.fromOffset(8, 54)
nameLabel.BackgroundTransparency = 1
nameLabel.Text = "Select an achievement"
nameLabel.TextColor3 = Color3.fromRGB(245, 230, 195)
nameLabel.Font = Enum.Font.GothamBold
nameLabel.TextSize = 12
nameLabel.TextWrapped = true
nameLabel.Parent = detail

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 20)
statusLabel.Position = UDim2.fromOffset(8, 98)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Locked"
statusLabel.TextColor3 = Color3.fromRGB(190, 190, 180)
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 10
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = detail

local description = Instance.new("TextLabel")
description.Size = UDim2.new(1, -16, 0, 72)
description.Position = UDim2.fromOffset(8, 122)
description.BackgroundTransparency = 1
description.Text = ""
description.TextColor3 = Color3.fromRGB(215, 220, 215)
description.Font = Enum.Font.Gotham
description.TextSize = 10
description.TextWrapped = true
description.TextYAlignment = Enum.TextYAlignment.Top
description.Parent = detail

local requirement = Instance.new("TextLabel")
requirement.Size = UDim2.new(1, -16, 0, 44)
requirement.Position = UDim2.fromOffset(8, 198)
requirement.BackgroundTransparency = 1
requirement.Text = ""
requirement.TextColor3 = Color3.fromRGB(205, 190, 155)
requirement.Font = Enum.Font.Gotham
requirement.TextSize = 10
requirement.TextWrapped = true
requirement.TextYAlignment = Enum.TextYAlignment.Top
requirement.Parent = detail

local progressLabel = Instance.new("TextLabel")
progressLabel.Size = UDim2.new(1, -16, 0, 20)
progressLabel.Position = UDim2.fromOffset(8, 246)
progressLabel.BackgroundTransparency = 1
progressLabel.Text = "0 / 1"
progressLabel.TextColor3 = Color3.fromRGB(210, 210, 200)
progressLabel.Font = Enum.Font.Gotham
progressLabel.TextSize = 10
progressLabel.Parent = detail

local progressBack = Instance.new("Frame")
progressBack.Size = UDim2.new(1, -16, 0, 7)
progressBack.Position = UDim2.fromOffset(8, 268)
progressBack.BackgroundColor3 = Color3.fromRGB(62, 67, 67)
progressBack.Parent = detail
Instance.new("UICorner", progressBack).CornerRadius = UDim.new(1, 0)
local progressFill = Instance.new("Frame")
progressFill.Size = UDim2.new(0, 0, 1, 0)
progressFill.BackgroundColor3 = Color3.fromRGB(185, 213, 143)
progressFill.Parent = progressBack
Instance.new("UICorner", progressFill).CornerRadius = UDim.new(1, 0)

local trackButton = Instance.new("TextButton")
trackButton.Size = UDim2.new(1, -16, 0, 30)
trackButton.Position = UDim2.fromOffset(8, 278)
trackButton.Text = "Track"
trackButton.BackgroundColor3 = Color3.fromRGB(83, 97, 81)
trackButton.TextColor3 = Color3.fromRGB(245, 245, 235)
trackButton.Font = Enum.Font.GothamBold
trackButton.TextSize = 11
trackButton.Parent = detail
Instance.new("UICorner", trackButton).CornerRadius = UDim.new(0, 6)

local notice = Instance.new("TextLabel")
notice.Size = UDim2.fromOffset(290, 42)
notice.Position = UDim2.new(0.5, -145, 0, 55)
notice.BackgroundColor3 = Color3.fromRGB(34, 39, 41)
notice.TextColor3 = Color3.fromRGB(245, 225, 175)
notice.Font = Enum.Font.GothamBold
notice.TextSize = 12
notice.TextWrapped = true
notice.Visible = false
notice.Parent = gui
Instance.new("UICorner", notice).CornerRadius = UDim.new(0, 7)

local state: any = nil
local selectedId: string? = nil
local noticeToken = 0

local function showNotice(message: string)
	noticeToken += 1
	local token = noticeToken
	notice.Text = message
	notice.Visible = true
	task.delay(4, function()
		if noticeToken == token then
			TweenService:Create(notice, TweenInfo.new(0.25), {TextTransparency=1}):Play()
			task.wait(0.3)
			if noticeToken == token then notice.Visible = false; notice.TextTransparency = 0 end
		end
	end)
end

local function refreshTracker()
	if not state then return end
	local selected = state.SelectedAchievements or {}
	tracker.Visible = #selected > 0
	for index = 1, 3 do
		local row = trackerRows[index]
		local id = selected[index]
		local item = nil
		for _, achievement in state.Achievements do if achievement.Id == id then item = achievement break end end
		row.Text = if item then string.format("%s  %s  %d/%d", item.Icon, item.Name, item.Progress, item.Target) else ""
	end
end

local function setDetail(item: any)
	selectedId = item.Id
	icon.Text = item.Icon
	nameLabel.Text = item.Name
	statusLabel.Text = item.Status
	description.Text = item.Description
	requirement.Text = "Requirement: " .. item.Requirement
	progressLabel.Text = string.format("%d / %d", item.Progress, item.Target)
	local ratio = if item.Target > 0 then math.clamp(item.Progress / item.Target, 0, 1) else 0
	progressFill.Size = UDim2.new(ratio, 0, 1, 0)
	local selected = table.find(state.SelectedAchievements or {}, item.Id) ~= nil
	if item.Status == "Completed" then
		trackButton.Text = "Completed"
		trackButton.BackgroundColor3 = Color3.fromRGB(65, 72, 65)
	elseif selected then
		trackButton.Text = "Untrack"
		trackButton.BackgroundColor3 = Color3.fromRGB(88, 76, 60)
	else
		trackButton.Text = "Track"
		trackButton.BackgroundColor3 = Color3.fromRGB(83, 97, 81)
	end
end

local function render()
	if not state then return end
	for _, child in list:GetChildren() do
		if child:IsA("TextButton") then child:Destroy() end
	end
	countLabel.Text = string.format("%d / %d completed", state.CompletedCount or 0, #state.Achievements)
	for _, item in state.Achievements do
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, -6, 0, 36)
		row.BackgroundColor3 = if item.Id == selectedId then Color3.fromRGB(80, 91, 80) else Color3.fromRGB(48, 55, 57)
		row.TextColor3 = Color3.fromRGB(235, 235, 225)
		row.Font = Enum.Font.Gotham
		row.TextSize = 9
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = string.format(" %s  %s\n %s", item.Icon, item.Name, item.Status)
		row.Parent = list
		row.Activated:Connect(function() setDetail(item); render() end)
	end
	if selectedId then
		for _, item in state.Achievements do
			if item.Id == selectedId then setDetail(item); refreshTracker(); return end
		end
	end
	if state.Achievements[1] then setDetail(state.Achievements[1]) end
	refreshTracker()
end

local function refresh()
	local ok, result = pcall(function() return getState:InvokeServer() end)
	if not ok or typeof(result) ~= "table" then showNotice("Achievement data is temporarily unavailable."); return end
	state = result
	render()
	toggle.Text = string.format("ACH %d/%d", state.CompletedCount or 0, #state.Achievements)
end

local function openMenu()
	panel.Visible = true
	refresh()
end

toggle.Activated:Connect(function()
	if panel.Visible then panel.Visible = false else openMenu() end
end)
close.Activated:Connect(function() panel.Visible = false end)

trackButton.Activated:Connect(function()
	if not state or not selectedId then return end
	local selected = table.clone(state.SelectedAchievements or {})
	local index = table.find(selected, selectedId)
	if index then
		table.remove(selected, index)
	else
		if #selected >= 3 then showNotice("You can track up to three achievements."); return end
		table.insert(selected, selectedId)
	end
	local ok, saved = pcall(function() return setTracked:InvokeServer(selected) end)
	if ok and saved then refresh() else showNotice("Could not update tracked achievements.") end
end)

achievementEvent.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Unlocked" and typeof(data) == "table" then
		showNotice("Achievement Unlocked: " .. tostring(data.Name))
		refresh()
	elseif action == "ProgressBatch" or action == "Tracked" then
		refresh()
	end
end)

player:GetAttributeChangedSignal("AchievementCompletedCount"):Connect(function()
	local count = player:GetAttribute("AchievementCompletedCount") or 0
	toggle.Text = string.format("ACH %d/18", count)
end)

refresh()
