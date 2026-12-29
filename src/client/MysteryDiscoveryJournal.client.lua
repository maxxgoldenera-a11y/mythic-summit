--!strict
-- Six-zone Mystery Journal. Locked entries never receive names or artwork from the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local signals = playerGui:WaitForChild("MythicHUDSignals")
local openSignal = signals:WaitForChild("OpenMysteries") :: BindableEvent
local visibilitySignal = signals:WaitForChild("VisibilityChanged") :: BindableEvent
local remotes = ReplicatedStorage:WaitForChild("MysteryDiscoveryRemotes")
local getCatalog = remotes:WaitForChild("GetCatalog") :: RemoteFunction
local discoveredEvent = remotes:WaitForChild("Discovered") :: RemoteEvent
local titleEvent = remotes:WaitForChild("TitleUnlocked") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "MythicMysteryDiscoveryJournal"
gui.ResetOnSpawn = false
gui.DisplayOrder = 36
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.86, 0)
panel.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local constraint = Instance.new("UISizeConstraint")
constraint.MaxSize = Vector2.new(680, 720)
constraint.MinSize = Vector2.new(300, 390)
constraint.Parent = panel

local heading = Instance.new("TextLabel")
heading.BackgroundTransparency = 1
heading.Position = UDim2.fromOffset(14, 8)
heading.Size = UDim2.new(1, -90, 0, 30)
heading.Font = Enum.Font.GothamBlack
heading.TextSize = 18
heading.TextColor3 = Color3.fromRGB(245, 247, 249)
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.Text = "MYSTERY JOURNAL"
heading.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -66, 0, 8)
close.Size = UDim2.fromOffset(52, 30)
close.BackgroundColor3 = Color3.fromRGB(44, 55, 65)
close.TextColor3 = Color3.fromRGB(245, 247, 249)
close.Font = Enum.Font.GothamBold
close.TextSize = 12
close.Text = "CLOSE"
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local progress = Instance.new("TextLabel")
progress.BackgroundTransparency = 1
progress.Position = UDim2.fromOffset(14, 42)
progress.Size = UDim2.new(1, -28, 0, 22)
progress.Font = Enum.Font.GothamBold
progress.TextSize = 12
progress.TextColor3 = Color3.fromRGB(183, 243, 107)
progress.TextXAlignment = Enum.TextXAlignment.Left
progress.Text = "DISCOVERED  -- / --"
progress.Parent = panel

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(14, 64)
status.Size = UDim2.new(1, -28, 0, 20)
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.TextColor3 = Color3.fromRGB(170, 185, 195)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Explore the mountain to uncover its secrets."
status.Parent = panel

local zoneBar = Instance.new("ScrollingFrame")
zoneBar.Position = UDim2.fromOffset(12, 88)
zoneBar.Size = UDim2.new(1, -24, 0, 42)
zoneBar.BackgroundTransparency = 1
zoneBar.BorderSizePixel = 0
zoneBar.ScrollBarThickness = 3
zoneBar.ScrollingDirection = Enum.ScrollingDirection.X
zoneBar.AutomaticCanvasSize = Enum.AutomaticSize.X
zoneBar.CanvasSize = UDim2.new()
zoneBar.Parent = panel
local zoneLayout = Instance.new("UIListLayout")
zoneLayout.FillDirection = Enum.FillDirection.Horizontal
zoneLayout.Padding = UDim.new(0, 6)
zoneLayout.Parent = zoneBar

local categoryBar = Instance.new("ScrollingFrame")
categoryBar.Position = UDim2.fromOffset(12, 134)
categoryBar.Size = UDim2.new(1, -24, 0, 38)
categoryBar.BackgroundTransparency = 1
categoryBar.BorderSizePixel = 0
categoryBar.ScrollBarThickness = 3
categoryBar.ScrollingDirection = Enum.ScrollingDirection.X
categoryBar.AutomaticCanvasSize = Enum.AutomaticSize.X
categoryBar.CanvasSize = UDim2.new()
categoryBar.Parent = panel
local categoryLayout = Instance.new("UIListLayout")
categoryLayout.FillDirection = Enum.FillDirection.Horizontal
categoryLayout.Padding = UDim.new(0, 5)
categoryLayout.Parent = categoryBar

local entries = Instance.new("ScrollingFrame")
entries.Position = UDim2.fromOffset(12, 178)
entries.Size = UDim2.new(1, -24, 1, -190)
entries.BackgroundTransparency = 1
entries.BorderSizePixel = 0
entries.ScrollBarThickness = 5
entries.AutomaticCanvasSize = Enum.AutomaticSize.Y
entries.CanvasSize = UDim2.new()
entries.Parent = panel
local entriesLayout = Instance.new("UIListLayout")
entriesLayout.Padding = UDim.new(0, 7)
entriesLayout.SortOrder = Enum.SortOrder.LayoutOrder
entriesLayout.Parent = entries

local selectedZone = "whispering_forest"
local selectedCategory = "All"
local catalog: any = nil
local isRefreshing = false

local function clearFrames(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
	end
end

local function render()
	if not catalog then return end
	clearFrames(zoneBar)
	clearFrames(categoryBar)
	clearFrames(entries)

	for _, zone in catalog.Zones do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(132, 36)
		button.BackgroundColor3 = if zone.Id == selectedZone then Color3.fromRGB(183, 243, 107) else Color3.fromRGB(39, 49, 57)
		button.TextColor3 = if zone.Id == selectedZone then Color3.fromRGB(18, 23, 29) else Color3.fromRGB(235, 240, 244)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 10
		button.Text = string.format("%s  %d/%d", zone.Name, zone.Discovered, zone.Total)
		button.Parent = zoneBar
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
		button.Activated:Connect(function() selectedZone = zone.Id; render() end)
	end

	local categories = {"All"}
	for _, category in catalog.Categories do table.insert(categories, category) end
	for _, category in categories do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(if category == "All" then 64 else 142, 32)
		button.BackgroundColor3 = if category == selectedCategory then Color3.fromRGB(58, 78, 65) else Color3.fromRGB(35, 43, 51)
		button.TextColor3 = Color3.fromRGB(235, 240, 244)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 10
		button.Text = category
		button.Parent = categoryBar
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
		button.Activated:Connect(function() selectedCategory = category; render() end)
	end

	local currentZone = nil
	for _, zone in catalog.Zones do if zone.Id == selectedZone then currentZone = zone break end end
	if not currentZone then
		status.Text = "No mystery entries have been configured in this zone yet."
		return
	end
	local visibleCount = 0
	for _, item in currentZone.Items do
		if selectedCategory == "All" or item.Category == selectedCategory then
			visibleCount += 1
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -6, 0, 96)
			row.BackgroundColor3 = Color3.fromRGB(34, 42, 50)
			row.BorderSizePixel = 0
			row.LayoutOrder = visibleCount
			row.Parent = entries
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)

			local art = Instance.new("ImageLabel")
			art.Position = UDim2.fromOffset(8, 8)
			art.Size = UDim2.fromOffset(80, 80)
			art.BackgroundColor3 = Color3.fromRGB(8, 10, 13)
			art.BorderSizePixel = 0
			art.ScaleType = Enum.ScaleType.Crop
			art.Parent = row
			Instance.new("UICorner", art).CornerRadius = UDim.new(0, 7)
			local text = Instance.new("TextLabel")
			text.Position = UDim2.fromOffset(98, 8)
			text.Size = UDim2.new(1, -108, 1, -16)
			text.BackgroundTransparency = 1
			text.Font = Enum.Font.Gotham
			text.TextSize = 11
			text.TextColor3 = Color3.fromRGB(235, 240, 244)
			text.TextWrapped = true
			text.TextXAlignment = Enum.TextXAlignment.Left
			text.TextYAlignment = Enum.TextYAlignment.Center
			text.Parent = row
			if item.Discovered then
				art.Image = item.Illustration or ""
				text.Text = item.Name .. "\n" .. item.Description .. "\n" .. item.Category
			else
				art.Image = ""
				text.Text = "❓  UNDISCOVERED MYSTERY\n" .. item.Category .. "\nFind it to reveal its illustration and story."
			end
		end
	end
	if visibleCount == 0 then status.Text = "No entries in this category yet." else status.Text = currentZone.Name .. " • " .. currentZone.Percent .. "% discovered" end
end

local function refresh()
	if isRefreshing then return end
	isRefreshing = true
	local ok, result = pcall(function() return getCatalog:InvokeServer() end)
	isRefreshing = false
	if not ok or typeof(result) ~= "table" then
		status.Text = "Mystery data unavailable. Please try again."
		return
	end
	catalog = result
	progress.Text = string.format("DISCOVERED  %d / %d  •  %d%%", result.Discovered, result.Total, result.Percent)
	if result.MasterTitleUnlocked then
		status.Text = "MASTER OF MYSTERIES • permanent title unlocked"
	elseif result.Total == 0 then
		status.Text = "Mystery entries will appear here when the six-zone registry is configured."
	else
		status.Text = "Find every registered mystery across all six zones."
	end
	render()
end

local function open()
	panel.Visible = true
	refresh()
end
close.Activated:Connect(function() panel.Visible = false end)
openSignal.Event:Connect(open)
visibilitySignal.Event:Connect(function(visible) if not visible then panel.Visible = false end end)
discoveredEvent.OnClientEvent:Connect(function(id, name, zone, category)
	if panel.Visible then
		status.Text = "DISCOVERED  " .. tostring(name) .. "  •  " .. tostring(zone)
		task.delay(2.5, refresh)
	end
end)
titleEvent.OnClientEvent:Connect(function(title)
	if panel.Visible then status.Text = "TITLE UNLOCKED  •  " .. tostring(title); task.delay(2.5, refresh) end
end)
