--!strict
-- Public-server browser. Private server invitations remain Roblox-native.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MythicServerBrowserRemotes")
local getServers = remotes:WaitForChild("GetServers") :: RemoteFunction
local joinServer = remotes:WaitForChild("JoinServer") :: RemoteFunction

local gui = Instance.new("ScreenGui")
gui.Name = "MythicServerBrowser"
gui.ResetOnSpawn = false
gui.DisplayOrder = 24
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(48, 42)
toggle.Position = UDim2.new(1, -58, 0, 270)
toggle.Text = "SERV"
toggle.BackgroundColor3 = Color3.fromRGB(39, 44, 47)
toggle.TextColor3 = Color3.fromRGB(240, 240, 230)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 11
toggle.Parent = gui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(280, 300)
panel.Position = UDim2.new(0.5, -140, 0.5, -150)
panel.BackgroundColor3 = Color3.fromRGB(22, 26, 29)
panel.Visible = false
panel.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 28)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Text = "PUBLIC SERVERS"
title.TextColor3 = Color3.fromRGB(240, 240, 230)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = panel

local refresh = Instance.new("TextButton")
refresh.Size = UDim2.fromOffset(76, 26)
refresh.Position = UDim2.new(1, -84, 0, 7)
refresh.Text = "Refresh"
refresh.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -16, 1, -46)
list.Position = UDim2.fromOffset(8, 40)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list

local function showServers()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") and child ~= layout then child:Destroy() end
	end
	local ok, servers = pcall(function() return getServers:InvokeServer() end)
	if not ok or typeof(servers) ~= "table" then
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -4, 0, 40)
		label.Text = "Server list is temporarily unavailable."
		label.TextColor3 = Color3.fromRGB(230, 230, 220)
		label.BackgroundTransparency = 1
		label.Parent = list
		return
	end
	if #servers == 0 then
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -4, 0, 40)
		label.Text = "No other public servers are available."
		label.TextColor3 = Color3.fromRGB(230, 230, 220)
		label.BackgroundTransparency = 1
		label.Parent = list
		return
	end
	for _, server in servers do
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, -4, 0, 38)
		button.Text = tostring(server.PlayerCount) .. "/" .. tostring(server.MaxPlayers) .. " players  •  Join"
		button.BackgroundColor3 = Color3.fromRGB(39, 44, 47)
		button.TextColor3 = Color3.fromRGB(240, 240, 230)
		button.Font = Enum.Font.GothamSemibold
		button.TextSize = 12
		button.Parent = list
		button.Activated:Connect(function()
			button.Text = "Joining..."
			local joined, message = joinServer:InvokeServer(server.JobId)
			if not joined then button.Text = tostring(message or "Join failed") end
		end)
	end
end

toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then showServers() end
end)
refresh.Activated:Connect(showServers)
