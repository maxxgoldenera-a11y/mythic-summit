--!strict
-- Mobile-friendly client for the TextService-filtered Summit Memory Billboard.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("SummitMemoryRemotes")
local openRemote = remotes:WaitForChild("Open") :: RemoteEvent
local requestRemote = remotes:WaitForChild("Request") :: RemoteFunction

local gui = Instance.new("ScreenGui")
gui.Name = "SummitMemoryGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 75
gui.Enabled = false
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.new(0.92, 0, 0.78, 0)
frame.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
frame.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 8)
title.Size = UDim2.new(1, -75, 0, 32)
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextColor3 = Color3.fromRGB(245, 247, 249)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "SUMMIT MEMORIES"
title.Parent = frame

local function button(parent: Instance, name: string, text: string, position: UDim2, size: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name, b.Text = name, text
	b.Position, b.Size = position, size
	b.BackgroundColor3 = Color3.fromRGB(44, 55, 65)
	b.TextColor3 = Color3.fromRGB(245, 247, 249)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

local close = button(frame, "Close", "CLOSE", UDim2.new(1, -66, 0, 8), UDim2.fromOffset(54, 30))
local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 14, 0, 42)
status.Size = UDim2.new(1, -28, 0, 24)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(183, 243, 107)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Your note is filtered before it appears publicly."
status.Parent = frame

local input = Instance.new("TextBox")
input.Name = "MemoryInput"
input.Position = UDim2.new(0, 14, 0, 72)
input.Size = UDim2.new(1, -28, 0, 82)
input.BackgroundColor3 = Color3.fromRGB(35, 43, 51)
input.TextColor3 = Color3.fromRGB(245, 247, 249)
input.PlaceholderColor3 = Color3.fromRGB(160, 175, 185)
input.PlaceholderText = "Leave a short memory of your journey…"
input.ClearTextOnFocus = false
input.MultiLine = true
input.TextWrapped = true
input.TextXAlignment = Enum.TextXAlignment.Left
input.TextYAlignment = Enum.TextYAlignment.Top
input.Font = Enum.Font.Gotham
input.TextSize = 14
input.MaxVisibleGraphemes = -1
input.Parent = frame
local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0, 8)
inputCorner.Parent = input

local save = button(frame, "Save", "SAVE / UPDATE", UDim2.new(0, 14, 0, 162), UDim2.new(0.48, -18, 0, 34))
local delete = button(frame, "Delete", "DELETE MY NOTE", UDim2.new(0.52, 4, 0, 162), UDim2.new(0.48, -18, 0, 34))

local listTitle = Instance.new("TextLabel")
listTitle.BackgroundTransparency = 1
listTitle.Position = UDim2.new(0, 14, 0, 204)
listTitle.Size = UDim2.new(1, -28, 0, 24)
listTitle.Font = Enum.Font.GothamBold
listTitle.TextSize = 13
listTitle.TextColor3 = Color3.fromRGB(183, 243, 107)
listTitle.TextXAlignment = Enum.TextXAlignment.Left
listTitle.Text = "LATEST JOURNEY NOTES"
listTitle.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.new(0, 14, 0, 230)
scroll.Size = UDim2.new(1, -28, 1, -244)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.fromOffset(0, 0)
scroll.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local busy = false
local function renderBoard(entries: {any})
	for _, child in scroll:GetChildren() do
		if child:IsA("Frame") then child:Destroy() end
	end
	for index, entry in entries do
		local card = Instance.new("Frame")
		card.Name = "Memory" .. tostring(index)
		card.Size = UDim2.new(1, -8, 0, 72)
		card.BackgroundColor3 = Color3.fromRGB(35, 43, 51)
		card.BorderSizePixel = 0
		card.LayoutOrder = index
		card.Parent = scroll
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(10, 5)
		name.Size = UDim2.new(1, -20, 0, 20)
		name.Font = Enum.Font.GothamBold
		name.TextSize = 12
		name.TextColor3 = Color3.fromRGB(183, 243, 107)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = tostring(entry.Name or "Mountain Traveler")
		name.Parent = card
		local message = Instance.new("TextLabel")
		message.BackgroundTransparency = 1
		message.Position = UDim2.fromOffset(10, 26)
		message.Size = UDim2.new(1, -20, 1, -30)
		message.Font = Enum.Font.Gotham
		message.TextSize = 12
		message.TextWrapped = true
		message.TextYAlignment = Enum.TextYAlignment.Top
		message.TextColor3 = Color3.fromRGB(235, 240, 244)
		message.Text = tostring(entry.Text or "")
		message.Parent = card
	end
end

local function request(action: string, value: any?): any
	local ok, result = pcall(function()
		return requestRemote:InvokeServer(action, value)
	end)
	if not ok or typeof(result) ~= "table" then
		return {ok = false, message = "Connection unavailable"}
	end
	return result
end

local function refresh()
	if busy then return end
	busy = true
	status.Text = "Loading memories…"
	task.spawn(function()
		local result = request("Get")
		if result.ok then
			input.Text = tostring(result.ownText or "")
			renderBoard(result.entries or {})
			status.Text = "Notes are public and filtered by Roblox."
		else
			status.Text = tostring(result.message or "Board unavailable")
		end
		busy = false
	end)
end

close.Activated:Connect(function() gui.Enabled = false end)
save.Activated:Connect(function()
	if busy then return end
	busy = true
	status.Text = "Filtering and saving…"
	task.spawn(function()
		local result = request("Save", input.Text)
		status.Text = tostring(result.message or "Save failed")
		busy = false
		if result.ok then task.delay(1.6, refresh) end
	end)
end)
delete.Activated:Connect(function()
	if busy then return end
	busy = true
	status.Text = "Deleting your note…"
	task.spawn(function()
		local result = request("Delete")
		status.Text = tostring(result.message or "Delete failed")
		busy = false
		if result.ok then task.delay(1.6, refresh) end
	end)
end)
openRemote.OnClientEvent:Connect(function()
	gui.Enabled = true
	refresh()
end)
