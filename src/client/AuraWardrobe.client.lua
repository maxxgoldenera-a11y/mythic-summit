--!strict
-- Place as LocalScript in StarterPlayer/StarterPlayerScripts.
-- Creates a compact, touch-friendly wardrobe UI. All ownership/equip decisions stay server-side.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("AuraRemotes")
local request = remotes:WaitForChild("AuraRequest") :: RemoteFunction
local changed = remotes:WaitForChild("AuraChanged") :: RemoteEvent
local sanctuaryOpen = remotes:WaitForChild("OpenSanctuary") :: RemoteEvent

local function requestAura(action: string, value: any?)
	local ok, result = pcall(function()
		return request:InvokeServer(action, value)
	end)
	if not ok or typeof(result) ~= "table" then
		return {ok = false, message = "Server Aura sedang tidak tersedia. Coba lagi."}
	end
	return result
end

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

local qualityButton = Instance.new("TextButton")
qualityButton.Position = UDim2.fromScale(0.05, 0.88)
qualityButton.Size = UDim2.fromScale(0.9, 0.08)
qualityButton.BackgroundColor3 = Color3.fromRGB(38, 48, 65)
qualityButton.TextColor3 = Color3.fromRGB(220, 232, 248)
qualityButton.Font = Enum.Font.GothamBold
qualityButton.TextSize = 12
qualityButton.Text = "AURA QUALITY: FULL"
qualityButton.Parent = panel
Instance.new("UICorner", qualityButton).CornerRadius = UDim.new(0, 8)

local list = Instance.new("ScrollingFrame")
list.Name = "AuraList"
list.Position = UDim2.fromScale(0.04, 0.2)
list.Size = UDim2.fromScale(0.92, 0.66)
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

local qualityModes = {"Full", "Balanced", "Performance"}
local qualityIndex = 1

local function applyLocalQuality(character: Model)
	local multiplier = if qualityIndex == 1 then 1 elseif qualityIndex == 2 then 0.55 else 0.25
	for _, descendant in character:GetDescendants() do
		-- The replicated Aura folder is a sibling of the character's body parts,
		-- not an ancestor of their Attachments. Resolve it from the character Model.
		local characterModel = descendant:FindFirstAncestorOfClass("Model")
		local auraFolder = characterModel and characterModel:FindFirstChild("MythicSummitAura")
		local state = auraFolder and auraFolder:GetAttribute("AdaptiveState") or "Idle"
		local stateMultiplier = if state == "Jump" then 1.35 elseif state == "Landing" then 1.6 elseif state == "Movement" then 1.15 else 0.72
		local zone = auraFolder and auraFolder:GetAttribute("EnvironmentZone") or "Base Camp"
		local zoneMultipliers = {
			["Whispering Forest"] = 0.92,
			["Azure Falls"] = 0.9,
			["Forgotten Ridge"] = 1,
			["Frozen Reverie"] = 0.82,
			["Heaven's Edge"] = 1.08,
			["Celestial Summit"] = 1.15,
			["Base Camp"] = 1,
		}
		local environmentMultiplier = zoneMultipliers[zone] or 1
		if descendant:IsA("ParticleEmitter") and descendant.Name == "AuraParticle" then
			local baseRate = descendant:GetAttribute("BaseRate")
			if typeof(baseRate) == "number" then
				descendant.Rate = math.max(1, math.floor(baseRate * multiplier * stateMultiplier * environmentMultiplier))
			end
		elseif descendant:IsA("PointLight") and descendant.Name == "AuraLight" then
			local baseBrightness = descendant:GetAttribute("BaseBrightness")
			if typeof(baseBrightness) == "number" then
				local landingBoost = if state == "Landing" then 1.2 else 1
				descendant.Brightness = baseBrightness * multiplier * landingBoost
			end
		end
	end
end

local function previewAura(item)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then status.Text = "Karakter belum siap untuk preview."; return end
	local old = root:FindFirstChild("AuraLocalPreview")
	if old then old:Destroy() end
	local attachment = Instance.new("Attachment")
	attachment.Name = "AuraLocalPreview"
	attachment.Parent = root
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "AuraPreviewParticle"
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	local color = colorFrom(item)
	emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	emitter.LightEmission = 1
	emitter.Rate = if item.Tier == "Mythic" then 22 elseif item.Tier == "Premium" then 14 else 7
	emitter.Lifetime = NumberRange.new(0.8, 1.5)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.55, 0)
	emitter.Parent = attachment
	Debris:AddItem(attachment, 4)
	status.Text = "Preview: " .. item.Name .. " · hanya terlihat olehmu"
end

local function promptPurchase(item)
	local passId = tonumber(item.PurchasePassId) or 0
	if passId > 0 then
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
	name.Size = UDim2.fromScale(0.43, 0.42)
	name.Text = item.Name
	name.TextColor3 = Color3.fromRGB(240, 244, 252)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 13
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = row

	local preview = Instance.new("TextButton")
	preview.Position = UDim2.fromScale(0.58, 0.2)
	preview.Size = UDim2.fromScale(0.12, 0.6)
	preview.BackgroundColor3 = Color3.fromRGB(65, 83, 108)
	preview.TextColor3 = Color3.new(1, 1, 1)
	preview.Font = Enum.Font.GothamBold
	preview.TextSize = 10
	preview.Text = "VIEW"
	preview.Parent = row
	Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 7)
	preview.Activated:Connect(function() previewAura(item) end)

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
	action.Size = UDim2.fromScale(0.25, 0.66)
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
			local result = requestAura("Unequip")
			status.Text = result.message or "Aura dilepas."
		elseif item.Owned then
			local result = requestAura("Equip", item.Id)
			status.Text = result.message or "Aura berhasil dipasang."
		elseif item.Tier ~= "Free" and item.Acquisition ~= "StoryReward" then
			promptPurchase(item)
			return
		else
			status.Text = if item.Acquisition == "StoryReward" then "Selesaikan rahasia cerita The Lonely Soul." else "Lanjutkan progres pendakian untuk membuka Aura ini."
			return
		end
		task.defer(function()
			local latest = requestAura("GetState")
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

sanctuaryOpen.OnClientEvent:Connect(function()
	panel.Visible = true
	refresh()
end)

player:GetAttributeChangedSignal("AuraSanctuaryNotice"):Connect(function()
	local notice = player:GetAttribute("AuraSanctuaryNotice")
	if typeof(notice) == "string" and notice ~= "" then
		status.Text = notice
		player:SetAttribute("AuraSanctuaryNotice", nil)
	end
end)
close.Activated:Connect(function() panel.Visible = false end)
qualityButton.Activated:Connect(function()
	qualityIndex = qualityIndex % #qualityModes + 1
	qualityButton.Text = "AURA QUALITY: " .. string.upper(qualityModes[qualityIndex])
	for _, other in Players:GetPlayers() do
		if other.Character then applyLocalQuality(other.Character) end
	end
end)
changed.OnClientEvent:Connect(refresh)
local watchedAuraFolders: {[Instance]: boolean} = {}

local function watchAuraFolder(folder: Instance)
	if not folder:IsA("Folder") or folder.Name ~= "MythicSummitAura" or watchedAuraFolders[folder] then return end
	watchedAuraFolders[folder] = true
	local function refreshCharacterQuality()
		local currentCharacter = folder.Parent
		if currentCharacter and currentCharacter:IsA("Model") then applyLocalQuality(currentCharacter) end
	end
	refreshCharacterQuality()
	folder:GetAttributeChangedSignal("AdaptiveState"):Connect(refreshCharacterQuality)
	folder:GetAttributeChangedSignal("EnvironmentZone"):Connect(refreshCharacterQuality)
end
workspace.DescendantAdded:Connect(function(descendant)
	if (descendant:IsA("ParticleEmitter") and descendant.Name == "AuraParticle")
		or (descendant:IsA("PointLight") and descendant.Name == "AuraLight") then
		task.defer(function()
			local character = descendant:FindFirstAncestorOfClass("Model")
			if character then applyLocalQuality(character) end
		end)
	elseif descendant:IsA("Folder") and descendant.Name == "MythicSummitAura" then
		watchAuraFolder(descendant)
	end
end)
for _, other in Players:GetPlayers() do
	if other.Character then
		applyLocalQuality(other.Character)
		local existingFolder = other.Character:FindFirstChild("MythicSummitAura")
		if existingFolder then watchAuraFolder(existingFolder) end
	end
end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_player, _passId, purchased)
	if purchased then
		task.wait(1)
		requestAura("RefreshEntitlements")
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
