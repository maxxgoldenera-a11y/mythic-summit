--!strict
-- Lightweight, touch-friendly achievement and title collection panel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local hudSignals = playerGui:WaitForChild("MythicHUDSignals")
local openAchievementsSignal = hudSignals:WaitForChild("OpenAchievements") :: BindableEvent
local remotes = ReplicatedStorage:WaitForChild("MythicAchievementRemotes")
local getCatalog = remotes:WaitForChild("GetCatalog") :: RemoteFunction
local equipEvent = remotes:WaitForChild("EquipTitle") :: RemoteEvent
local unlockedEvent = remotes:WaitForChild("Unlocked") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "MythicTitleCollection"
gui.ResetOnSpawn = false
gui.DisplayOrder = 18
gui.Parent = playerGui

local open = Instance.new("TextButton")
open.Name = "OpenTitles"
open.Size = UDim2.fromOffset(116, 38)
open.Position = UDim2.new(1, -130, 0, 18)
open.BackgroundColor3 = Color3.fromRGB(30, 38, 44)
open.TextColor3 = Color3.fromRGB(183, 243, 107)
open.Font = Enum.Font.GothamBold
open.TextSize = 14
open.Text = "TITLES"
open.Parent = gui
Instance.new("UICorner", open).CornerRadius = UDim.new(0, 9)

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0.82, 0, 0.68, 0)
panel.Position = UDim2.fromScale(0.09, 0.16)
panel.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local heading = Instance.new("TextLabel")
heading.Size = UDim2.new(1, -56, 0, 48)
heading.Position = UDim2.fromOffset(16, 4)
heading.BackgroundTransparency = 1
heading.Text = "ACHIEVEMENTS & TITLES"
heading.TextColor3 = Color3.fromRGB(183, 243, 107)
heading.Font = Enum.Font.GothamBold
heading.TextSize = 16
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(36, 36)
close.Position = UDim2.new(1, -44, 0, 8)
close.Text = "X"
close.TextColor3 = Color3.new(1,1,1)
close.BackgroundColor3 = Color3.fromRGB(55, 62, 70)
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local hide = Instance.new("TextButton")
hide.Name = "HideTitle"
hide.Size = UDim2.fromOffset(112, 34)
hide.Position = UDim2.new(1, -164, 0, 10)
hide.BackgroundColor3 = Color3.fromRGB(65, 72, 78)
hide.TextColor3 = Color3.new(1,1,1)
hide.Font = Enum.Font.GothamBold
hide.TextSize = 11
hide.Text = "HIDE TITLE"
hide.Parent = panel
Instance.new("UICorner", hide).CornerRadius = UDim.new(0, 8)

local list = Instance.new("ScrollingFrame")
list.Name = "Entries"
list.Position = UDim2.fromOffset(12, 58)
list.Size = UDim2.new(1, -24, 1, -70)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.Parent = list

local function refresh()
	for _, child in list:GetChildren() do if child:IsA("Frame") then child:Destroy() end end
	local ok, catalog = pcall(function() return getCatalog:InvokeServer() end)
	if not ok or typeof(catalog) ~= "table" then return end
	for _, item in catalog do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 70)
		row.BackgroundColor3 = Color3.fromRGB(35, 43, 50)
		row.Parent = list
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
		local text = Instance.new("TextLabel")
		text.Size = UDim2.new(1, -124, 1, -8)
		text.Position = UDim2.fromOffset(10, 4)
		text.BackgroundTransparency = 1
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextYAlignment = Enum.TextYAlignment.Center
		text.TextWrapped = true
		text.Font = Enum.Font.Gotham
		text.TextSize = 12
		text.TextColor3 = Color3.new(1,1,1)
		text.Text = (item.Unlocked and "✓ " or "🔒 ") .. (item.Category and (item.Category .. "  •  ") or "") .. item.Name .. "\n" .. item.Description .. (item.Unlocked and item.Title ~= "" and ("  •  " .. item.Title) or "")
		text.Parent = row
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(102, 38)
		button.Position = UDim2.new(1, -110, 0.5, -19)
		button.BackgroundColor3 = Color3.fromRGB(183, 243, 107)
		button.TextColor3 = Color3.fromRGB(18, 23, 29)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 11
		local canEquip = item.Unlocked and item.Title ~= ""
		button.Text = item.Equipped and "EQUIPPED" or (canEquip and "EQUIP" or (item.Unlocked and "UNLOCKED" or "LOCKED"))
		button.Active = canEquip and not item.Equipped
		button.AutoButtonColor = canEquip and not item.Equipped
		button.Parent = row
		button.Activated:Connect(function()
			if item.Unlocked and item.Title ~= "" and not item.Equipped then equipEvent:FireServer(item.Title); task.wait(0.2); refresh() end
		end)
	end
end

local function showPanel()
	panel.Visible = true
	refresh()
end

hide.Activated:Connect(function()
	equipEvent:FireServer("")
	task.wait(0.2)
	if panel.Visible then refresh() end
end)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then refresh() end
end)
close.Activated:Connect(function() panel.Visible = false end)
openAchievementsSignal.Event:Connect(showPanel)
unlockedEvent.OnClientEvent:Connect(function(id, name, title)
	if panel.Visible then refresh() end
end)
player:GetAttributeChangedSignal("TitleCollectionUpdatedAt"):Connect(function()
	if panel.Visible then refresh() end
end)
