--!strict
-- Six-region Memory Journal viewer backed by MemoryFragmentService player attributes.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local signals = playerGui:WaitForChild("MythicHUDSignals")
local openSignal = signals:WaitForChild("OpenJournal") :: BindableEvent
local visibilitySignal = signals:WaitForChild("VisibilityChanged") :: BindableEvent

local FRAGMENTS = {
	{Id = "whispering_forest", Name = "Whispering Forest"},
	{Id = "azure_falls", Name = "Azure Falls"},
	{Id = "forgotten_ridge", Name = "Forgotten Ridge"},
	{Id = "frozen_reverie", Name = "Frozen Reverie"},
	{Id = "heavens_edge", Name = "Heaven's Edge"},
	{Id = "celestial_summit", Name = "Celestial Summit"},
}

local gui = Instance.new("ScreenGui")
gui.Name = "MythicMemoryJournal"
gui.ResetOnSpawn = false
gui.DisplayOrder = 35
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.9, 0, 0.88, 0)
panel.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local size = Instance.new("UISizeConstraint")
size.MaxSize = Vector2.new(520, 600)
size.MinSize = Vector2.new(290, 320)
size.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 10)
title.Size = UDim2.new(1, -78, 0, 30)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextColor3 = Color3.fromRGB(245, 247, 249)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "MEMORY JOURNAL"
title.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -62, 0, 8)
close.Size = UDim2.fromOffset(48, 30)
close.BackgroundColor3 = Color3.fromRGB(44, 55, 65)
close.TextColor3 = Color3.fromRGB(245, 247, 249)
close.Font = Enum.Font.GothamBold
close.TextSize = 12
close.Text = "CLOSE"
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local progress = Instance.new("TextLabel")
progress.BackgroundTransparency = 1
progress.Position = UDim2.fromOffset(14, 44)
progress.Size = UDim2.new(1, -28, 0, 26)
progress.Font = Enum.Font.GothamBold
progress.TextSize = 13
progress.TextColor3 = Color3.fromRGB(183, 243, 107)
progress.TextXAlignment = Enum.TextXAlignment.Left
progress.Parent = panel

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(14, 72)
status.Size = UDim2.new(1, -28, 0, 24)
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(170, 185, 195)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Collect the six memories hidden across the mountain."
status.Parent = panel

local list = Instance.new("Frame")
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(14, 100)
list.Size = UDim2.new(1, -28, 0, 150)
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local rows = {}
for index, fragment in FRAGMENTS do
	local row = Instance.new("Frame")
	row.Name = fragment.Id
	row.Size = UDim2.new(1, 0, 0, 22)
	row.BackgroundColor3 = Color3.fromRGB(35, 43, 51)
	row.BorderSizePixel = 0
	row.LayoutOrder = index
	row.Parent = list
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(10, 0)
	name.Size = UDim2.new(1, -105, 1, 0)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 11
	name.TextColor3 = Color3.fromRGB(235, 240, 244)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = fragment.Name
	name.Parent = row
	local state = Instance.new("TextLabel")
	state.Name = "State"
	state.BackgroundTransparency = 1
	state.Position = UDim2.new(1, -96, 0, 0)
	state.Size = UDim2.fromOffset(86, 22)
	state.Font = Enum.Font.GothamBold
	state.TextSize = 9
	state.TextXAlignment = Enum.TextXAlignment.Right
	state.Parent = row
	rows[fragment.Id] = state
end

local epilogue = Instance.new("TextLabel")
epilogue.BackgroundColor3 = Color3.fromRGB(35, 43, 51)
epilogue.Position = UDim2.new(0, 14, 1, -64)
epilogue.Size = UDim2.new(1, -28, 0, 48)
epilogue.Font = Enum.Font.GothamBold
epilogue.TextSize = 12
epilogue.TextWrapped = true
epilogue.TextColor3 = Color3.fromRGB(183, 243, 107)
epilogue.Parent = panel
Instance.new("UICorner", epilogue).CornerRadius = UDim.new(0, 8)

local function refresh()
	local dataState = player:GetAttribute("MemoryFragmentDataUnavailable")
	if dataState == nil then
		status.Text = "Loading your memory collection…"
		progress.Text = "PROGRESS  -- / 6"
		return
	end
	local unavailable = dataState == true
	if unavailable then
		status.Text = "Memory data is temporarily unavailable. Rejoin if this persists."
		progress.Text = "PROGRESS  -- / 6"
		return
	end
	local collected = math.clamp(math.floor(tonumber(player:GetAttribute("MemoryFragmentsCollected")) or 0), 0, 6)
	progress.Text = string.format("PROGRESS  %d / 6", collected)
	for _, fragment in FRAGMENTS do
		local found = player:GetAttribute("MemoryFragment_" .. fragment.Id) == true
		local state = rows[fragment.Id]
		state.Text = if found then "DISCOVERED" else "UNDISCOVERED"
		state.TextColor3 = if found then Color3.fromRGB(183, 243, 107) else Color3.fromRGB(145, 160, 170)
	end
	if player:GetAttribute("LonelySoulEpilogueCompleted") == true then
		epilogue.Text = "THE LONELY SOUL • EPILOGUE COMPLETED"
	elseif player:GetAttribute("LonelySoulEpilogueUnlocked") == true then
		epilogue.Text = "THE LONELY SOUL • EPILOGUE UNLOCKED — return to the summit."
	else
		epilogue.Text = "THE LONELY SOUL • collect all six memories to unlock the epilogue."
	end
	status.Text = "Six memories are hidden across the six mountain regions."
end

local function open()
	refresh()
	panel.Visible = true
end

close.Activated:Connect(function() panel.Visible = false end)
openSignal.Event:Connect(open)
visibilitySignal.Event:Connect(function(visible)
	if not visible then panel.Visible = false end
end)

for _, attribute in {"MemoryFragmentDataUnavailable", "MemoryFragmentsCollected", "LonelySoulEpilogueUnlocked", "LonelySoulEpilogueCompleted"} do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
for _, fragment in FRAGMENTS do
	player:GetAttributeChangedSignal("MemoryFragment_" .. fragment.Id):Connect(refresh)
end
