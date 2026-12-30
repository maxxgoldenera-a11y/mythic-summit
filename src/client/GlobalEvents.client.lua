--!strict
-- Small non-blocking announcement and event notifications.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("MythicEventRemotes"):WaitForChild("ClientEvent") :: RemoteEvent
local gui = Instance.new("ScreenGui")
gui.Name = "MythicGlobalEvents"
gui.ResetOnSpawn = false
gui.DisplayOrder = 28
gui.Parent = player:WaitForChild("PlayerGui")

local banner = Instance.new("Frame")
banner.Size = UDim2.new(1, -32, 0, 82)
banner.Position = UDim2.new(0, 16, 0, 18)
banner.BackgroundColor3 = Color3.fromRGB(25, 29, 32)
banner.BackgroundTransparency = 0.08
banner.Visible = false
banner.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = banner

local heading = Instance.new("TextLabel")
heading.Size = UDim2.new(1, -20, 0, 24)
heading.Position = UDim2.fromOffset(10, 7)
heading.BackgroundTransparency = 1
heading.TextColor3 = Color3.fromRGB(232, 210, 160)
heading.Font = Enum.Font.GothamBold
heading.TextSize = 14
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.Parent = banner

local body = Instance.new("TextLabel")
body.Size = UDim2.new(1, -20, 0, 38)
body.Position = UDim2.fromOffset(10, 34)
body.BackgroundTransparency = 1
body.TextColor3 = Color3.fromRGB(238, 238, 230)
body.Font = Enum.Font.Gotham
body.TextSize = 12
body.TextWrapped = true
body.TextXAlignment = Enum.TextXAlignment.Left
body.Parent = banner

local token = 0
remote.OnClientEvent:Connect(function(kind, data)
	if typeof(kind) ~= "string" or typeof(data) ~= "table" then return end
	token += 1
	local current = token
	if kind == "Announcement" then
		heading.Text = tostring(data.Title or "MYTHIC SUMMIT")
		body.Text = tostring(data.Body or "")
	elseif kind == "LiveEvent" then
		if data.Ended == true then
			heading.Text = "Event Ended"
			body.Text = "Thanks for joining the event."
		else
			heading.Text = tostring(data.Name or "Live Event")
			body.Text = tostring(data.Theme or "A global event is active.")
		end
	else
		return
	end
	banner.Visible = true
	task.delay(8, function()
		if token == current then banner.Visible = false end
	end)
end)


-- Creator-only controls. The server independently verifies every action.
local adminRemotes = ReplicatedStorage:WaitForChild("MythicEventRemotes")
local adminStatus = adminRemotes:WaitForChild("AdminStatus") :: RemoteFunction
local adminAction = adminRemotes:WaitForChild("AdminAction") :: RemoteFunction
local adminOk, isAdmin = pcall(function() return adminStatus:InvokeServer() end)

if adminOk and isAdmin == true then
	local adminToggle = Instance.new("TextButton")
	adminToggle.Size = UDim2.fromOffset(48, 34)
	adminToggle.Position = UDim2.new(1, -58, 0, 330)
	adminToggle.Text = "ADMIN"
	adminToggle.BackgroundColor3 = Color3.fromRGB(75, 65, 42)
	adminToggle.TextColor3 = Color3.fromRGB(250, 240, 215)
	adminToggle.Font = Enum.Font.GothamBold
	adminToggle.TextSize = 10
	adminToggle.Parent = gui

	local adminPanel = Instance.new("Frame")
	adminPanel.Size = UDim2.fromOffset(300, 392)
	adminPanel.Position = UDim2.new(0.5, -150, 0.5, -196)
	adminPanel.BackgroundColor3 = Color3.fromRGB(24, 27, 30)
	adminPanel.Visible = false
	adminPanel.Parent = gui
	local adminCorner = Instance.new("UICorner")
	adminCorner.CornerRadius = UDim.new(0, 10)
	adminCorner.Parent = adminPanel

	local function addField(name: string, placeholder: string, y: number, height: number?)
		local field = Instance.new("TextBox")
		field.Name = name
		field.Size = UDim2.new(1, -16, 0, height or 30)
		field.Position = UDim2.fromOffset(8, y)
		field.PlaceholderText = placeholder
		field.Text = ""
		field.ClearTextOnFocus = false
		field.BackgroundColor3 = Color3.fromRGB(42, 46, 48)
		field.TextColor3 = Color3.fromRGB(240, 240, 230)
		field.PlaceholderColor3 = Color3.fromRGB(165, 170, 165)
		field.Font = Enum.Font.Gotham
		field.TextSize = 12
		field.Parent = adminPanel
		return field
	end

	local adminTitle = Instance.new("TextLabel")
	adminTitle.Size = UDim2.new(1, -16, 0, 24)
	adminTitle.Position = UDim2.fromOffset(8, 4)
	adminTitle.BackgroundTransparency = 1
	adminTitle.Text = "CREATOR CONTROL"
	adminTitle.TextColor3 = Color3.fromRGB(232, 210, 160)
	adminTitle.Font = Enum.Font.GothamBold
	adminTitle.TextSize = 14
	adminTitle.Parent = adminPanel

	local titleField = addField("Title", "Announcement title", 32)
	local bodyField = addField("Body", "Announcement message", 66, 42)
	local target = "all"
	local targetButton = Instance.new("TextButton")
	targetButton.Size = UDim2.new(1, -16, 0, 28)
	targetButton.Position = UDim2.fromOffset(8, 112)
	targetButton.Text = "Target: All Servers"
	targetButton.Parent = adminPanel
	targetButton.Activated:Connect(function()
		target = if target == "all" then "public" elseif target == "public" then "server" else "all"
		targetButton.Text = if target == "all" then "Target: All Servers" elseif target == "public" then "Target: Public Servers" else "Target: This Server"
	end)

	local scheduleAt = addField("ScheduleAt", "Schedule time (Unix timestamp)", 146)
	local eventName = addField("EventName", "Live event name", 182)
	local eventTheme = addField("EventTheme", "Event theme / description", 218)
	local eventStart = addField("EventStart", "Event start (Unix timestamp)", 254)
	local eventEnd = addField("EventEnd", "Event end (Unix timestamp)", 290)

	local function sendAction(actionName: string, payload: {[string]: any})
		local ok, success, message = pcall(function()
			return adminAction:InvokeServer(actionName, payload)
		end)
		heading.Text = "CREATOR CONTROL"
		body.Text = if ok then tostring(message) else "Admin action failed. Check server connectivity."
		banner.Visible = true
		token += 1
		local current = token
		task.delay(5, function()
			if token == current then banner.Visible = false end
		end)
	end

	local function addAdminButton(text: string, x: number, y: number, width: number, callback: () -> ())
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(width, 28)
		button.Position = UDim2.fromOffset(x, y)
		button.Text = text
		button.BackgroundColor3 = Color3.fromRGB(58, 63, 63)
		button.TextColor3 = Color3.fromRGB(245, 245, 235)
		button.Font = Enum.Font.GothamSemibold
		button.TextSize = 11
		button.Parent = adminPanel
		button.Activated:Connect(callback)
	end

	addAdminButton("Send Now", 8, 324, 88, function()
		sendAction("Announce", {Title=titleField.Text, Body=bodyField.Text, Target=target, JobId=if target == "server" then game.JobId else nil})
	end)
	addAdminButton("Schedule", 104, 324, 88, function()
		sendAction("Schedule", {Title=titleField.Text, Body=bodyField.Text, Target=target, JobId=if target == "server" then game.JobId else nil, At=tonumber(scheduleAt.Text)})
	end)
	addAdminButton("Start Event", 200, 324, 92, function()
		if target == "server" then
			heading.Text = "CREATOR CONTROL"
			body.Text = "Live Events target all servers or public servers only."
			banner.Visible = true
			return
		end
		sendAction("StartEvent", {
			Name=eventName.Text,
			Theme=eventTheme.Text,
			Target=if target == "public" then "public" else "all",
			StartAt=tonumber(eventStart.Text) or os.time(),
			EndAt=tonumber(eventEnd.Text),
		})
	end)
	addAdminButton("End Event", 8, 354, 88, function()
		sendAction("EndEvent", {})
	end)

	adminToggle.Activated:Connect(function() adminPanel.Visible = not adminPanel.Visible end)
end
