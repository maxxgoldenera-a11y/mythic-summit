--!strict
-- Fantasy Explorer Journal UI. Progress and discovery decisions are server-owned.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MythicMysteryRemotes")
local getJournal = remotes:WaitForChild("GetJournal") :: RemoteFunction
local journalEvent = remotes:WaitForChild("JournalEvent") :: RemoteEvent

local ZONES = {
	{Full="Whispering Forest", Short="Forest"},
	{Full="Azure Falls", Short="Azure"},
	{Full="Forgotten Ridge", Short="Ridge"},
	{Full="Frozen Reverie", Short="Frozen"},
	{Full="Heaven's Edge", Short="Heaven"},
	{Full="Celestial Summit", Short="Summit"},
}

local gui = Instance.new("ScreenGui")
gui.Name = "MythicMysteryJournal"
gui.ResetOnSpawn = false
gui.DisplayOrder = 24
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(54, 36)
toggle.Position = UDim2.new(1, -64, 0, 130)
toggle.Text = "BOOK"
toggle.BackgroundColor3 = Color3.fromRGB(72, 54, 36)
toggle.TextColor3 = Color3.fromRGB(255, 229, 174)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 11
toggle.Parent = gui
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(340, 390)
panel.Position = UDim2.new(0.5, -170, 0.5, -195)
panel.BackgroundColor3 = Color3.fromRGB(52, 39, 29)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(190, 151, 83)
stroke.Thickness = 2
stroke.Parent = panel

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -48, 0, 32)
header.Position = UDim2.fromOffset(12, 5)
header.BackgroundTransparency = 1
header.Text = "MYSTERY JOURNAL"
header.TextColor3 = Color3.fromRGB(246, 218, 164)
header.Font = Enum.Font.GothamBold
header.TextSize = 15
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = panel

local archiveButton = Instance.new("TextButton")
archiveButton.Size = UDim2.fromOffset(68, 24)
archiveButton.Position = UDim2.new(1, -112, 0, 8)
archiveButton.Text = "ARCHIVE"
archiveButton.BackgroundColor3 = Color3.fromRGB(82, 61, 44)
archiveButton.TextColor3 = Color3.fromRGB(255, 230, 185)
archiveButton.Font = Enum.Font.GothamBold
archiveButton.TextSize = 9
archiveButton.Parent = panel
Instance.new("UICorner", archiveButton).CornerRadius = UDim.new(0, 5)

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(30, 28)
close.Position = UDim2.new(1, -36, 0, 6)
close.Text = "×"
close.BackgroundColor3 = Color3.fromRGB(82, 61, 44)
close.TextColor3 = Color3.fromRGB(255, 238, 204)
close.Font = Enum.Font.GothamBold
close.TextSize = 20
close.Parent = panel

local zoneProgressLabel = Instance.new("TextLabel")
zoneProgressLabel.Size = UDim2.new(1, -16, 0, 16)
zoneProgressLabel.Position = UDim2.fromOffset(8, 94)
zoneProgressLabel.BackgroundTransparency = 1
zoneProgressLabel.Text = "0 / 0 • 0%"
zoneProgressLabel.TextColor3 = Color3.fromRGB(255, 224, 164)
zoneProgressLabel.Font = Enum.Font.GothamBold
zoneProgressLabel.TextSize = 10
zoneProgressLabel.TextXAlignment = Enum.TextXAlignment.Left
zoneProgressLabel.Parent = panel

local totalProgress = Instance.new("TextLabel")
totalProgress.Size = UDim2.new(1, -20, 0, 22)
totalProgress.Position = UDim2.fromOffset(10, 38)
totalProgress.BackgroundTransparency = 1
totalProgress.Text = "Discoveries: 0 / 0 (0%)"
totalProgress.TextColor3 = Color3.fromRGB(225, 210, 185)
totalProgress.Font = Enum.Font.Gotham
totalProgress.TextSize = 11
totalProgress.TextXAlignment = Enum.TextXAlignment.Left
totalProgress.Parent = panel

local zoneBar = Instance.new("Frame")
zoneBar.Size = UDim2.new(1, -16, 0, 30)
zoneBar.Position = UDim2.fromOffset(8, 64)
zoneBar.BackgroundTransparency = 1
zoneBar.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.fromOffset(132, 250)
list.Position = UDim2.fromOffset(8, 112)
list.BackgroundColor3 = Color3.fromRGB(65, 49, 36)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new()
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 7)
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.Parent = list
listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	list.CanvasSize = UDim2.fromOffset(0, listLayout.AbsoluteContentSize.Y + 8)
end)

local detail = Instance.new("Frame")
detail.Size = UDim2.fromOffset(184, 250)
detail.Position = UDim2.fromOffset(148, 112)
detail.BackgroundColor3 = Color3.fromRGB(72, 55, 40)
detail.Parent = panel
Instance.new("UICorner", detail).CornerRadius = UDim.new(0, 7)

local image = Instance.new("ImageLabel")
image.Size = UDim2.new(1, -16, 0, 112)
image.Position = UDim2.fromOffset(8, 8)
image.BackgroundColor3 = Color3.fromRGB(20, 18, 17)
image.BorderSizePixel = 0
image.ScaleType = Enum.ScaleType.Fit
image.Parent = detail
Instance.new("UICorner", image).CornerRadius = UDim.new(0, 6)

local question = Instance.new("TextLabel")
question.Size = UDim2.fromScale(1, 1)
question.BackgroundTransparency = 1
question.Text = "?"
question.TextColor3 = Color3.fromRGB(205, 190, 165)
question.Font = Enum.Font.GothamBold
question.TextSize = 54
question.Parent = image

local detailName = Instance.new("TextLabel")
detailName.Size = UDim2.new(1, -16, 0, 38)
detailName.Position = UDim2.fromOffset(8, 126)
detailName.BackgroundTransparency = 1
detailName.Text = "Undiscovered Mystery"
detailName.TextColor3 = Color3.fromRGB(255, 226, 170)
detailName.Font = Enum.Font.GothamBold
detailName.TextSize = 13
detailName.TextWrapped = true
detailName.TextXAlignment = Enum.TextXAlignment.Left
detailName.Parent = detail

local category = Instance.new("TextLabel")
category.Size = UDim2.new(1, -16, 0, 20)
category.Position = UDim2.fromOffset(8, 164)
category.BackgroundTransparency = 1
category.Text = "Unknown Category"
category.TextColor3 = Color3.fromRGB(204, 180, 140)
category.Font = Enum.Font.Gotham
category.TextSize = 10
category.TextXAlignment = Enum.TextXAlignment.Left
category.Parent = detail

local description = Instance.new("TextLabel")
description.Size = UDim2.new(1, -16, 1, -190)
description.Position = UDim2.fromOffset(8, 188)
description.BackgroundTransparency = 1
description.Text = "Explore the mountain to uncover its secrets."
description.TextColor3 = Color3.fromRGB(230, 220, 202)
description.Font = Enum.Font.Gotham
description.TextSize = 11
description.TextWrapped = true
description.TextYAlignment = Enum.TextYAlignment.Top
description.TextXAlignment = Enum.TextXAlignment.Left
description.Parent = detail

local archiveFrame = Instance.new("Frame")
archiveFrame.Size = UDim2.new(1, -16, 0, 298)
archiveFrame.Position = UDim2.fromOffset(8, 64)
archiveFrame.BackgroundTransparency = 1
archiveFrame.Visible = false
archiveFrame.Parent = panel

local archiveList = Instance.new("ScrollingFrame")
archiveList.Size = UDim2.fromOffset(132, 294)
archiveList.BackgroundColor3 = Color3.fromRGB(65, 49, 36)
archiveList.BorderSizePixel = 0
archiveList.ScrollBarThickness = 4
archiveList.CanvasSize = UDim2.new()
archiveList.Parent = archiveFrame
Instance.new("UICorner", archiveList).CornerRadius = UDim.new(0, 7)
local archiveLayout = Instance.new("UIListLayout")
archiveLayout.Padding = UDim.new(0, 4)
archiveLayout.Parent = archiveList
archiveLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	archiveList.CanvasSize = UDim2.fromOffset(0, archiveLayout.AbsoluteContentSize.Y + 8)
end)

local archiveDetail = Instance.new("Frame")
archiveDetail.Size = UDim2.fromOffset(184, 294)
archiveDetail.Position = UDim2.fromOffset(140, 0)
archiveDetail.BackgroundColor3 = Color3.fromRGB(72, 55, 40)
archiveDetail.Parent = archiveFrame
Instance.new("UICorner", archiveDetail).CornerRadius = UDim.new(0, 7)

local archiveName = Instance.new("TextLabel")
archiveName.Size = UDim2.new(1, -16, 0, 38)
archiveName.Position = UDim2.fromOffset(8, 8)
archiveName.BackgroundTransparency = 1
archiveName.Text = "Story Archive"
archiveName.TextColor3 = Color3.fromRGB(255, 226, 170)
archiveName.Font = Enum.Font.GothamBold
archiveName.TextSize = 13
archiveName.TextWrapped = true
archiveName.TextXAlignment = Enum.TextXAlignment.Left
archiveName.Parent = archiveDetail

local archiveText = Instance.new("TextLabel")
archiveText.Size = UDim2.new(1, -16, 1, -56)
archiveText.Position = UDim2.fromOffset(8, 48)
archiveText.BackgroundTransparency = 1
archiveText.Text = "Completed story dialogue will be kept here."
archiveText.TextColor3 = Color3.fromRGB(230, 220, 202)
archiveText.Font = Enum.Font.Gotham
archiveText.TextSize = 11
archiveText.TextWrapped = true
archiveText.TextYAlignment = Enum.TextYAlignment.Top
archiveText.TextXAlignment = Enum.TextXAlignment.Left
archiveText.Parent = archiveDetail

local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -16, 0, 18)
footer.Position = UDim2.new(0, 8, 1, -22)
footer.BackgroundTransparency = 1
footer.Text = "Six mystery categories • Personal discoveries"
footer.TextColor3 = Color3.fromRGB(194, 172, 140)
footer.Font = Enum.Font.Gotham
footer.TextSize = 9
footer.Parent = panel

local notice = Instance.new("TextLabel")
notice.Size = UDim2.fromOffset(300, 44)
notice.Position = UDim2.new(0.5, -150, 0, 55)
notice.BackgroundColor3 = Color3.fromRGB(55, 43, 31)
notice.TextColor3 = Color3.fromRGB(255, 224, 164)
notice.Font = Enum.Font.GothamBold
notice.TextSize = 13
notice.TextWrapped = true
notice.Visible = false
notice.Parent = gui
Instance.new("UICorner", notice).CornerRadius = UDim.new(0, 8)

local journalData: any = nil
local selectedZone = ZONES[1].Full
local selectedId: string? = nil
local archiveSelectedId: string? = nil
local archiveMode = false
local noticeToken = 0

local function showNotice(message: string)
	noticeToken += 1
	local token = noticeToken
	notice.Text = message
	notice.Visible = true
	notice.TextTransparency = 0
	task.delay(4, function()
		if noticeToken == token then
			local tween = TweenService:Create(notice, TweenInfo.new(0.25), {TextTransparency=1})
			tween:Play()
			tween.Completed:Wait()
			if noticeToken == token then notice.Visible = false end
		end
	end)
end

local function hideMystery(mysteryId: string)
	for _, tag in {"MysteryProximity", "MysteryInteractable"} do
		for _, instance in CollectionService:GetTagged(tag) do
			if instance:GetAttribute("MysteryId") == mysteryId then
				if instance:IsA("BasePart") then instance.LocalTransparencyModifier = 1 end
				for _, descendant in instance:GetDescendants() do
					if descendant:IsA("BasePart") then descendant.LocalTransparencyModifier = 1 end
					if descendant:IsA("Decal") or descendant:IsA("Texture") then descendant.Transparency = 1 end
					if descendant:IsA("ParticleEmitter") or descendant:IsA("PointLight") or descendant:IsA("Beam") or descendant:IsA("Trail") then descendant.Enabled = false end
					if descendant:IsA("SurfaceGui") or descendant:IsA("BillboardGui") then descendant.Enabled = false end
					if descendant:IsA("ProximityPrompt") and descendant.Name == "MysteryDiscoverPrompt" then descendant.Enabled = false end
				end
			end
		end
	end
end

local function setDetail(entry: any)
	selectedId = entry.Id
	if entry.Discovered then
		detailName.Text = entry.Name or "Discovered Mystery"
		description.Text = entry.Description or ""
		category.Text = entry.Category
		question.Visible = false
		image.Image = ""
		if typeof(entry.ImageId) == "string" and entry.ImageId ~= "" then
			image.Image = if string.find(entry.ImageId, "rbxassetid://", 1, true) then entry.ImageId else "rbxassetid://" .. entry.ImageId
		end
		image.ImageTransparency = 1
		TweenService:Create(image, TweenInfo.new(0.45), {ImageTransparency=0}):Play()
	else
		detailName.Text = "Undiscovered Mystery"
		description.Text = "Keep exploring. Its name and story will be revealed when you discover it."
		category.Text = entry.Category
		question.Visible = true
		image.Image = ""
		image.ImageTransparency = 0
	end
end

local function render()
	if not journalData then return end
	if archiveMode then renderArchive(); return end
	archiveFrame.Visible = false
	archiveButton.Text = "ARCHIVE"
	zoneBar.Visible = true
	zoneProgressLabel.Visible = true
	list.Visible = true
	detail.Visible = true
	if archiveMode then renderArchive(); return end
	archiveFrame.Visible = false
	archiveButton.Text = "ARCHIVE"
	zoneBar.Visible = true
	zoneProgressLabel.Visible = true
	list.Visible = true
	detail.Visible = true
	local found, total = journalData.Found or 0, journalData.Total or 0
	local percent = if total > 0 then math.floor((found / total) * 100 + 0.5) else 0
	totalProgress.Text = string.format("Discoveries: %d / %d (%d%%)", found, total, journalData.TotalPercent or percent)

	for _, child in zoneBar:GetChildren() do child:Destroy() end
	for index, zone in ZONES do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(51, 28)
		button.Position = UDim2.fromOffset((index - 1) * 53, 0)
		button.Text = zone.Short
		button.TextSize = 9
		button.Font = Enum.Font.GothamBold
		button.BackgroundColor3 = if selectedZone == zone.Full then Color3.fromRGB(145, 104, 52) else Color3.fromRGB(80, 62, 46)
		button.TextColor3 = Color3.fromRGB(255, 233, 195)
		button.Parent = zoneBar
		button.Activated:Connect(function()
			selectedZone = zone.Full
			render()
		end)
	end

	local zoneProgress = nil
	for _, zone in journalData.Zones or {} do
		if zone.Name == selectedZone then zoneProgress = zone break end
	end
	local zoneFound = if zoneProgress then zoneProgress.Found else 0
	local zoneTotal = if zoneProgress then zoneProgress.Total else 0
	local zonePercent = if zoneProgress then zoneProgress.Percent else 0
	zoneProgressLabel.Text = string.format("%s • %d/%d • %d%%", selectedZone, zoneFound, zoneTotal, zonePercent)

	for _, child in list:GetChildren() do
		if child:IsA("TextButton") then child:Destroy() end
	end
	local visibleEntries = {}
	for _, entry in journalData.Entries or {} do
		if entry.ZoneName == selectedZone then table.insert(visibleEntries, entry) end
	end
	table.sort(visibleEntries, function(a, b)
		if a.Discovered ~= b.Discovered then return a.Discovered end
		return a.Id < b.Id
	end)
	for _, entry in visibleEntries do
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, -8, 0, 34)
		row.BackgroundColor3 = if entry.Id == selectedId then Color3.fromRGB(127, 91, 49) else Color3.fromRGB(86, 66, 48)
		row.TextColor3 = Color3.fromRGB(240, 225, 200)
		row.Font = Enum.Font.Gotham
		row.TextSize = 10
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = if entry.Discovered then "  " .. tostring(entry.Name) else "  ?????????"
		row.Parent = list
		row.Activated:Connect(function() setDetail(entry) end)
	end
	list.CanvasPosition = Vector2.zero
	if selectedId then
		for _, entry in visibleEntries do
			if entry.Id == selectedId then setDetail(entry) return end
		end
	end
	if visibleEntries[1] then
		setDetail(visibleEntries[1])
	else
		selectedId = nil
		detailName.Text = "No mysteries configured"
		description.Text = "Mystery entries will appear here when the zone is populated in Studio."
		category.Text = "Mystery Journal"
		question.Visible = true
		image.Image = ""
	end
end

local function refresh()
	local ok, data = pcall(function() return getJournal:InvokeServer() end)
	if not ok or typeof(data) ~= "table" then
		showNotice("Journal data is temporarily unavailable.")
		return
	end
	journalData = data
	for _, entry in data.Entries or {} do
		if entry.Discovered then hideMystery(entry.Id) end
	end
	render()
end

local function openJournal()
	archiveMode = false
	panel.Visible = true
	panel.Size = UDim2.fromOffset(320, 370)
	TweenService:Create(panel, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size=UDim2.fromOffset(340, 390)}):Play()
	refresh()
end

archiveButton.Activated:Connect(function()
	archiveMode = not archiveMode
	if journalData then render() else refresh() end
end)

toggle.Activated:Connect(function()
	if panel.Visible then panel.Visible = false else openJournal() end
end)
close.Activated:Connect(function() panel.Visible = false end)

journalEvent.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Discovered" and typeof(data) == "table" then
		hideMystery(tostring(data.Id))
		showNotice("Mystery Discovered: " .. tostring(data.Name))
		if panel.Visible then refresh() end
	elseif action == "ZoneComplete" and typeof(data) == "table" then
		showNotice(tostring(data.ZoneName) .. " Mysteries Completed!")
		if panel.Visible then refresh() end
	elseif action == "GlobalComplete" then
		showNotice("All Mysteries Discovered — Master of Mysteries unlocked!")
		if panel.Visible then refresh() end
	end
end)

local function connectBook(instance: Instance)
	if not instance:IsA("Tool") or instance.Name ~= "Mystery Journal" then return end
	if instance:GetAttribute("JournalClientConnected") then return end
	instance:SetAttribute("JournalClientConnected", true)
	instance.Activated:Connect(openJournal)
end

local backpack = player:WaitForChild("Backpack")
backpack.ChildAdded:Connect(connectBook)
for _, child in backpack:GetChildren() do connectBook(child) end
player.CharacterAdded:Connect(function(character)
	character.ChildAdded:Connect(connectBook)
	for _, child in character:GetChildren() do connectBook(child) end
end)
if player.Character then
	player.Character.ChildAdded:Connect(connectBook)
	for _, child in player.Character:GetChildren() do connectBook(child) end
end

refresh()
