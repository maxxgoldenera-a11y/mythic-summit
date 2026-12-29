--!strict
-- Informational NPC dialogue and optional Social Hub activity feedback.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MythicHubRemotes")
local dialogueRemote = remotes:WaitForChild("Dialogue") :: RemoteEvent
local noticeRemote = remotes:WaitForChild("Notice") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "MythicSocialHub"
gui.ResetOnSpawn = false
gui.DisplayOrder = 26
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(300, 180)
panel.Position = UDim2.new(0.5, -150, 0.5, -90)
panel.BackgroundColor3 = Color3.fromRGB(28, 30, 32)
panel.BackgroundTransparency = 0.08
panel.Visible = false
panel.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 28)
title.Position = UDim2.fromOffset(10, 8)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(232, 210, 160)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local body = Instance.new("TextLabel")
body.Size = UDim2.new(1, -20, 1, -78)
body.Position = UDim2.fromOffset(10, 40)
body.BackgroundTransparency = 1
body.TextColor3 = Color3.fromRGB(238, 238, 230)
body.Font = Enum.Font.Gotham
body.TextSize = 13
body.TextWrapped = true
body.TextYAlignment = Enum.TextYAlignment.Top
body.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(76, 28)
close.Position = UDim2.new(1, -86, 1, -36)
close.Text = "Close"
close.BackgroundColor3 = Color3.fromRGB(65, 70, 72)
close.TextColor3 = Color3.fromRGB(245, 245, 240)
close.Font = Enum.Font.GothamSemibold
close.TextSize = 12
close.Parent = panel
close.Activated:Connect(function() panel.Visible = false end)

local noticeLabel = Instance.new("TextLabel")
noticeLabel.Size = UDim2.new(1, -24, 0, 38)
noticeLabel.Position = UDim2.new(0, 12, 1, -50)
noticeLabel.BackgroundColor3 = Color3.fromRGB(28, 30, 32)
noticeLabel.TextColor3 = Color3.fromRGB(240, 240, 230)
noticeLabel.TextWrapped = true
noticeLabel.Font = Enum.Font.Gotham
noticeLabel.TextSize = 12
noticeLabel.Visible = false
noticeLabel.Parent = gui

local token = 0
dialogueRemote.OnClientEvent:Connect(function(data)
	if typeof(data) ~= "table" then return end
	title.Text = tostring(data.Title or "Base Camp Guide")
	body.Text = table.concat(data.Lines or {}, "\n\n")
	panel.Visible = true
end)
noticeRemote.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "string" then return end
	token += 1
	local current = token
	noticeLabel.Text = message
	noticeLabel.Visible = true
	task.delay(3, function()
		if token == current then noticeLabel.Visible = false end
	end)
end)
