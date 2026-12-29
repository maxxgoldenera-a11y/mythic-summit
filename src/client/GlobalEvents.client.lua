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
