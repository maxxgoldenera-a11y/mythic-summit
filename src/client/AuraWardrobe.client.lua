--!strict
-- Place as LocalScript in StarterPlayer/StarterPlayerScripts.
-- Creates a compact, touch-friendly wardrobe UI. All ownership/equip decisions stay server-side.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("AuraRemotes")
local request = remotes:WaitForChild("AuraRequest") :: RemoteFunction
local changed = remotes:WaitForChild("AuraChanged") :: RemoteEvent

local PASS_IDS = {
	Premium = 0, -- Replace with Config.GamePasses.Aura.
	eternal_cosmos = 0,
	seraphim_requiem = 0,
	genesis_overlord = 0,
}

local gui = Instance.new("ScreenGui")
gui.Name = "MythicWardrobe"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local openButton = Instance.new("TextButton")
openButton.Name = "OpenWardrobe"
openButton.AnchorPoint = Vector2.new(1, 1)
openButton.Position = UDim2.new(1, -16, 1, -18)
openButton.Size = UDim2.fromOffset(150, 44)
openButton.BackgroundColor3 = Color3.fromRGB(25, 31, 42)
openButton.TextColor3 = Color3.fromRGB(235, 242, 255)
openButton.Font = Enum.Font.GothamBold
openButton.TextSize = 15
openButton.Text = "AURA WARDROBE"
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 10)

local panel = Instance.new("Frame")
panel.Name = "WardrobePanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.88, 0.72)
panel.BackgroundColor3 = Color3.fromRGB(17, 22, 32)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(560, 620)
sizeConstraint.MinSize = Vector2.new(290, 300)
sizeConstraint.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromScale(0.05, 0.025)
title.Size = UDim2.fromScale(0.7, 0.09)
title.Text = "MYTHIC WARDROBE"
title.TextColor3 = Color3.fromRGB(245, 248, 255)
title.Font = Enum.Font.GothamBold
title.TextScaled = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.fromScale(0.96, 0.025)
close.Size = UDim2.fromScale(0.1, 0.09)
close.Text = "×"
close.TextScaled = true
close.Font = Enum.Font.GothamBold
close.TextColor3 = Color3.new(1, 1, 1)
close.BackgroundColor3 = Color3.fromRGB(55, 63, 78)
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.fromScale(0.05, 0.12)
status.Size = UDim2.fromScale(0.9, 0.06)
status.Text = "Loading collection..."
status.TextColor3 = Color3.fromRGB(180, 194, 215)
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Name = "AuraList"
list.Position = UDim2.fromScale(0.04, 0.2)
list.Size = UDim2.fromScale(0.92, 0.7)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local padding = Instance.new("UIPadding")
padding.PaddingBottom = UDim.new(0, 8)
padding.Parent = list

local function colorFrom(data): Color3
	local color = data.Color
	if typeof(color) == "table" then return Color3.new(color[1] or 1, color[2] or 1, color[3] or 1) end
	return Color3.new(1, 1, 1)
end

local function promptPurchase(item)
	local passId = if item.Tier == "Premium" then PASS_IDS.Premium else PASS_IDS[item.Id]
	if passId and passId > 0 then
		MarketplaceService:PromptGamePassPurchase(player, passId)
	else
		status.Text = "Purchase ID belum dikonfigurasi oleh Creator."
	end
end

local function buildItem(item, order: number)
	local row = Instance.new("Frame")
	row.Name = item.Id
	row.Size = UDim2.new(1, -4, 0, 58)
	row.BackgroundColor3 = Color3.fromRGB(29, 37, 51)
	row.LayoutOrder = order
	row.Parent = list
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)

	local swatch = Instance.new("Frame")
	swatch.Position = UDim2.fromScale(0.025, 0.18)
	swatch.Size = UDim2.fromScale(0.075, 0.64)
	swatch.BackgroundColor3 = colorFrom(item)
	swatch.Parent = row
	Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromScale(0.12, 0.1)
	name.Size = UDim2.fromScale(0.5, 0.42)
	name.Text = item.Name
	name.TextColor3 = Color3.fromRGB(240, 244, 252)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 13
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = row

	local tier = Instance.new("TextLabel")
	tier.BackgroundTransparency = 1
	tier.Position = UDim2.fromScale(0.12, 0.53)
	tier.Size = UDim2.fromScale(0.42, 0.3)
	tier.Text = string.upper(item.Tier)
	tier.TextColor3 = Color3.fromRGB(164, 180, 205)
	tier.Font = Enum.Font.Gotham
	tier.TextSize = 10
	tier.TextXAlignment = Enum.TextXAlignment.Left
	tier.Parent = row

	local action = Instance.new("TextButton")
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Position = UDim2.fromScale(0.97, 0.5)
	action.Size = UDim2.fromScale(0.28, 0.66)
	action.BackgroundColor3 = Color3.fromRGB(105, 145, 175)
	action.TextColor3 = Color3.new(1, 1, 1)
	action.Font = Enum.Font.GothamBold
	action.TextSize = 11
	action.Parent = row
	Instance.new("UICorner", action).CornerRadius = UDim.new(0, 7)

	if item.Equipped then
		action.Text = "EQUIPPED"
		action.BackgroundColor3 = Color3.fromRGB(65, 125, 95)
	elseif item.Owned then
		action.Text = "EQUIP"
	else
		action.Text = if item.Acquisition == "StoryReward" then "STORY" elseif item.Tier == "Free" then "LOCKED" else "UNLOCK"
		action.BackgroundColor3 = Color3.fromRGB(78, 84, 100)
	end

	action.Activated:Connect(function()
		if item.Equipped then
			local result = request:InvokeServer("Unequip")
			status.Text = result.message or "Aura dilepas."
		elseif item.Owned then
			local result = request:InvokeServer("Equip", item.Id)
			status.Text = result.message or "Aura berhasil dipasang."
		elseif item.Tier ~= "Free" and item.Acquisition ~= "StoryReward" then
			promptPurchase(item)
			return
		else
			status.Text = if item.Acquisition == "StoryReward" then "Selesaikan rahasia cerita The Lonely Soul." else "Lanjutkan progres pendakian untuk membuka Aura ini."
			return
		end
		task.defer(function()
			local latest = request:InvokeServer("GetState")
			if latest.ok then
				for _, child in list:GetChildren() do if child:IsA("Frame") then child:Destroy() end end
				for index, entry in latest.catalog do buildItem(entry, index) end
			end
		end)
	end)
end

local function refresh()
	local ok, result = pcall(function() return request:InvokeServer("GetState") end)
	if not ok or not result or not result.ok then
		status.Text = "Aura collection belum siap. Coba lagi."
		return
	end
	for _, child in list:GetChildren() do if child:IsA("Frame") then child:Destroy() end end
	for index, item in result.catalog do buildItem(item, index) end
	status.Text = tostring(#result.catalog) .. " Auras · Adaptive Aura · Full Visibility"
end

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then refresh() end
end)
close.Activated:Connect(function() panel.Visible = false end)
changed.OnClientEvent:Connect(refresh)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_player, _passId, purchased)
	if purchased then
		task.wait(1)
		pcall(function() request:InvokeServer("RefreshEntitlements") end)
		refresh()
	end
end)

-- Compact keyboard shortcut for PC; mobile uses the visible button.
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.K then
		panel.Visible = not panel.Visible
		if panel.Visible then refresh() end
	end
end)
