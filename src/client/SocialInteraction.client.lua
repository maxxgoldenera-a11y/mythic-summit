--!strict
-- Touch-first social UI. Server remains authoritative for proximity, consent,
-- animation availability, and the six-player Group Emote limit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MythicSocialRemotes")
local action = remotes:WaitForChild("Action") :: RemoteEvent
local notice = remotes:WaitForChild("Notice") :: RemoteEvent
local prompt = remotes:WaitForChild("Prompt") :: RemoteEvent
local catalogRemote = remotes:WaitForChild("Catalog") :: RemoteFunction

local catalog
local ok, result = pcall(function() return catalogRemote:InvokeServer() end)
if ok and typeof(result) == "table" then catalog = result end

local gui = Instance.new("ScreenGui")
gui.Name = "MythicSocialUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.Parent = player:WaitForChild("PlayerGui")

local function styleButton(button: TextButton)
	button.BackgroundColor3 = Color3.fromRGB(39, 44, 47)
	button.TextColor3 = Color3.fromRGB(240, 240, 230)
	button.Font = Enum.Font.GothamSemibold
	button.TextSize = 12
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = button
end

local toggle = Instance.new("TextButton")
toggle.Name = "SocialButton"
toggle.Size = UDim2.fromOffset(48, 42)
toggle.Position = UDim2.new(1, -58, 0, 170)
toggle.Text = "SOC"
styleButton(toggle)
toggle.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "SocialPanel"
panel.Size = UDim2.fromOffset(290, 330)
panel.Position = UDim2.new(0.5, -145, 0.5, -165)
panel.BackgroundColor3 = Color3.fromRGB(22, 26, 29)
panel.BackgroundTransparency = 0.08
panel.Visible = false
panel.Parent = gui
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 10)
panelCorner.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 30)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Text = "SOCIAL"
title.TextColor3 = Color3.fromRGB(240, 240, 230)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.Parent = panel

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -16, 0, 30)
tabBar.Position = UDim2.fromOffset(8, 38)
tabBar.BackgroundTransparency = 1
tabBar.Parent = panel

local contentFrame = Instance.new("ScrollingFrame")
contentFrame.Size = UDim2.new(1, -16, 1, -78)
contentFrame.Position = UDim2.fromOffset(8, 72)
contentFrame.BackgroundTransparency = 1
contentFrame.BorderSizePixel = 0
contentFrame.ScrollBarThickness = 4
contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentFrame.CanvasSize = UDim2.new()
contentFrame.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = contentFrame

local selectedEmote = "wave"
local currentTab = "Emotes"
local function clearContent()
	for _, child in contentFrame:GetChildren() do
		if child:IsA("GuiObject") and child ~= layout then child:Destroy() end
	end
end

local function addButton(text: string, callback: () -> (), height: number?)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -4, 0, height or 34)
	button.Text = text
	styleButton(button)
	button.Parent = contentFrame
	button.Activated:Connect(callback)
	return button
end

local function nearestPlayers(maxDistance: number)
	local list = {}
	local myCharacter = player.Character
	local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")
	if not myRoot or not myRoot:IsA("BasePart") then return list end
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			local root = other.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local distance = (root.Position - myRoot.Position).Magnitude
				if distance <= maxDistance then table.insert(list, {Player=other, Distance=distance}) end
			end
		end
	end
	table.sort(list, function(a, b) return a.Distance < b.Distance end)
	return list
end

local function renderEmotes()
	clearContent()
	if not catalog then
		addButton("Social service unavailable. Please rejoin.", function() end)
		return
	end
	for _, emote in catalog.Emotes do
		local status = if emote.Available then "" else "  • setup pending"
		addButton(emote.Name .. status, function()
			selectedEmote = emote.Id
			action:FireServer("PlayEmote", emote.Id)
		end)
	end
	addButton("Create Group Emote (max 6)", function() action:FireServer("CreateGroup") end)
	addButton("Play Selected Emote With Group", function()
		action:FireServer("PlayGroupEmote", selectedEmote)
	end)
	addButton("Invite Nearest Players", function()
		local nearby = nearestPlayers(24)
		if #nearby == 0 then
			addButton("No nearby players.", function() end)
			return
		end
		for _, entry in nearby do
			addButton("Invite " .. entry.Player.DisplayName, function()
				action:FireServer("InviteGroup", entry.Player.UserId)
			end)
		end
	end)
	addButton("Leave Group Emote", function() action:FireServer("LeaveGroup") end)
end

local interactionKinds = {
	{Id="high_five", Name="High Five"},
	{Id="handshake", Name="Handshake"},
	{Id="wave", Name="Wave"},
	{Id="fist_bump", Name="Fist Bump"},
	{Id="friendly_greeting", Name="Friendly Greeting"},
}

local function renderInteractions()
	clearContent()
	for _, entry in nearestPlayers(12) do
		local other = entry.Player
		addButton(other.DisplayName .. " (" .. tostring(math.floor(entry.Distance)) .. " studs)", function() end)
		for _, kind in interactionKinds do
			addButton(kind.Name .. " → " .. other.DisplayName, function()
				action:FireServer("RequestInteraction", other.UserId, kind.Id)
			end, 30)
		end
	end
	if #nearestPlayers(12) == 0 then addButton("No players nearby.", function() end) end
end

local function renderGroup()
	clearContent()
	addButton("Create Group Emote", function() action:FireServer("CreateGroup") end)
	addButton("Invite nearest players (24 studs)", function()
		for _, entry in nearestPlayers(24) do
			local other = entry.Player
			addButton("Invite " .. other.DisplayName, function()
				action:FireServer("InviteGroup", other.UserId)
			end)
		end
	end)
	addButton("Play selected group emote: " .. selectedEmote, function()
		action:FireServer("PlayGroupEmote", selectedEmote)
	end)
	addButton("Leave Group", function() action:FireServer("LeaveGroup") end)
end

local function setTab(tab: string)
	currentTab = tab
	if tab == "Emotes" then renderEmotes()
	elseif tab == "Interact" then renderInteractions()
	else renderGroup() end
end

for index, tab in {"Emotes", "Interact", "Group"} do
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1/3, -4, 1, 0)
	button.Position = UDim2.new((index - 1)/3, 0, 0, 0)
	button.Text = tab
	styleButton(button)
	button.Parent = tabBar
	button.Activated:Connect(function() setTab(tab) end)
end

local noticeLabel = Instance.new("TextLabel")
noticeLabel.Size = UDim2.new(1, -24, 0, 42)
noticeLabel.Position = UDim2.new(0, 12, 1, -54)
noticeLabel.BackgroundColor3 = Color3.fromRGB(22, 26, 29)
noticeLabel.BackgroundTransparency = 0.08
noticeLabel.TextColor3 = Color3.fromRGB(240, 240, 230)
noticeLabel.Font = Enum.Font.Gotham
noticeLabel.TextSize = 12
noticeLabel.TextWrapped = true
noticeLabel.Visible = false
noticeLabel.Parent = gui

local noticeToken = 0
notice.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "string" then return end
	noticeToken += 1
	local token = noticeToken
	noticeLabel.Text = message
	noticeLabel.Visible = true
	task.delay(3.5, function()
		if noticeToken == token then noticeLabel.Visible = false end
	end)
end)

local promptFrame = Instance.new("Frame")
promptFrame.Size = UDim2.fromOffset(270, 112)
promptFrame.Position = UDim2.new(0.5, -135, 0.72, 0)
promptFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 29)
promptFrame.Visible = false
promptFrame.Parent = gui
local promptCorner = Instance.new("UICorner")
promptCorner.CornerRadius = UDim.new(0, 10)
promptCorner.Parent = promptFrame
local promptText = Instance.new("TextLabel")
promptText.Size = UDim2.new(1, -12, 0, 54)
promptText.Position = UDim2.fromOffset(6, 4)
promptText.BackgroundTransparency = 1
promptText.TextColor3 = Color3.fromRGB(240, 240, 230)
promptText.TextWrapped = true
promptText.Font = Enum.Font.Gotham
promptText.TextSize = 13
promptText.Parent = promptFrame

local accept = Instance.new("TextButton")
accept.Size = UDim2.new(0.48, -6, 0, 34)
accept.Position = UDim2.new(0, 6, 1, -40)
accept.Text = "Accept"
styleButton(accept)
accept.Parent = promptFrame
local decline = Instance.new("TextButton")
decline.Size = UDim2.new(0.48, -6, 0, 34)
decline.Position = UDim2.new(0.52, 0, 1, -40)
decline.Text = "Decline"
styleButton(decline)
decline.Parent = promptFrame

local pendingPromptType: string? = nil
prompt.OnClientEvent:Connect(function(kind, data)
	if typeof(kind) ~= "string" or typeof(data) ~= "table" then return end
	pendingPromptType = kind
	if kind == "Group" then
		promptText.Text = tostring(data.HostName) .. " invited you to a Group Emote."
	elseif kind == "Interaction" then
		promptText.Text = tostring(data.FromName) .. " requested: " .. tostring(data.Name) .. "."
	else
		return
	end
	promptFrame.Visible = true
end)

accept.Activated:Connect(function()
	if pendingPromptType == "Group" then
		action:FireServer("RespondGroup", true)
	elseif pendingPromptType == "Interaction" then
		action:FireServer("RespondInteraction", true)
	end
	pendingPromptType = nil
	promptFrame.Visible = false
end)
decline.Activated:Connect(function()
	if pendingPromptType == "Group" then
		action:FireServer("RespondGroup", false)
	elseif pendingPromptType == "Interaction" then
		action:FireServer("RespondInteraction", false)
	end
	pendingPromptType = nil
	promptFrame.Visible = false
end)

toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then setTab(currentTab) end
end)
setTab("Emotes")
