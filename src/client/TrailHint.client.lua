--!strict
-- Client UI for the server-authoritative, 10-minute mystery-only Trail Hint.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("TrailHintRemotes"):WaitForChild("Use") :: RemoteFunction

local gui = Instance.new("ScreenGui")
gui.Name = "TrailHintGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 55
gui.Parent = playerGui

local useButton = Instance.new("TextButton")
useButton.Name = "UseTrailHint"
useButton.AnchorPoint = Vector2.new(1, 0)
useButton.Position = UDim2.new(1, -14, 0, 68)
useButton.Size = UDim2.fromOffset(150, 38)
useButton.BackgroundColor3 = Color3.fromRGB(31, 48, 58)
useButton.TextColor3 = Color3.fromRGB(230, 244, 250)
useButton.Font = Enum.Font.GothamBold
useButton.TextSize = 12
useButton.Text = "TRAIL HINT"
useButton.Visible = false
useButton.Parent = gui
Instance.new("UICorner", useButton).CornerRadius = UDim.new(0, 9)

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 68)
panel.Size = UDim2.new(0.9, 0, 0, 100)
panel.BackgroundColor3 = Color3.fromRGB(18, 25, 31)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 7)
title.Size = UDim2.new(1, -24, 0, 22)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(183, 243, 107)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "MYSTERY HINT"
title.Parent = panel

local message = Instance.new("TextLabel")
message.BackgroundTransparency = 1
message.Position = UDim2.fromOffset(12, 31)
message.Size = UDim2.new(1, -24, 0, 44)
message.Font = Enum.Font.Gotham
message.TextSize = 13
message.TextWrapped = true
message.TextYAlignment = Enum.TextYAlignment.Top
message.TextColor3 = Color3.fromRGB(240, 245, 248)
message.Text = ""
message.Parent = panel

local timer = Instance.new("TextLabel")
timer.BackgroundTransparency = 1
timer.Position = UDim2.new(0, 12, 1, -22)
timer.Size = UDim2.new(1, -24, 0, 16)
timer.Font = Enum.Font.Gotham
timer.TextSize = 10
timer.TextColor3 = Color3.fromRGB(165, 185, 195)
timer.TextXAlignment = Enum.TextXAlignment.Right
timer.Text = ""
timer.Parent = panel

local busy = false
useButton.Activated:Connect(function()
	if busy then return end
	busy = true
	useButton.Text = "LOADING…"
	task.spawn(function()
		local ok, result = pcall(function() return remote:InvokeServer() end)
		if not ok or typeof(result) ~= "table" then
			useButton.Text = "TRAIL HINT"
		elseif typeof(result.message) == "string" then
			useButton.Text = result.message
			task.wait(2.5)
			useButton.Text = "TRAIL HINT"
		end
		busy = false
	end)
end)

local function refresh()
	local count = tonumber(player:GetAttribute("Consumable_trail_hint")) or 0
	useButton.Visible = count > 0 and player:GetAttribute("TrailHintText") == nil
		and player:GetAttribute("TrailHintDataReady") == true and player:GetAttribute("TrailHintPending") ~= true
	local hint = player:GetAttribute("TrailHintText")
	local expiresAt = tonumber(player:GetAttribute("TrailHintExpiresAt"))
	if typeof(hint) == "string" and hint ~= "" and expiresAt then
		panel.Visible = true
		message.Text = hint
		local remaining = math.max(0, expiresAt - os.time())
		timer.Text = string.format("EXPIRES IN %02d:%02d", math.floor(remaining / 60), remaining % 60)
	else
		panel.Visible = false
	end
end

player:GetAttributeChangedSignal("Consumable_trail_hint"):Connect(refresh)
player:GetAttributeChangedSignal("TrailHintText"):Connect(refresh)
player:GetAttributeChangedSignal("TrailHintExpiresAt"):Connect(refresh)
player:GetAttributeChangedSignal("TrailHintDataReady"):Connect(refresh)
player:GetAttributeChangedSignal("TrailHintPending"):Connect(refresh)
task.spawn(function()
	while true do
		refresh()
		task.wait(1)
	end
end)
