--!strict
-- Compact mobile/desktop Revive prompt shown only during the server death window.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("ReviveRemotes"):WaitForChild("Use") :: RemoteFunction

local gui = Instance.new("ScreenGui")
gui.Name = "MythicRevivePrompt"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(250, 92)
panel.Position = UDim2.new(0.5, -125, 0.72, 0)
panel.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local button = Instance.new("TextButton")
button.Size = UDim2.new(1, -16, 0, 42)
button.Position = UDim2.fromOffset(8, 8)
button.BackgroundColor3 = Color3.fromRGB(183, 243, 107)
button.TextColor3 = Color3.fromRGB(18, 23, 29)
button.Font = Enum.Font.GothamBold
button.TextSize = 15
button.Text = "REVIVE AT CHECKPOINT"
button.Parent = panel
Instance.new("UICorner", button).CornerRadius = UDim.new(0, 9)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 28)
status.Position = UDim2.fromOffset(8, 54)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(235, 239, 242)
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.Text = "Uses 1 Revive item"
status.Parent = panel

local busy = false
button.Activated:Connect(function()
	if busy then return end
	busy = true
	button.Text = "REVIVING..."
	local ok, result = pcall(function() return remote:InvokeServer() end)
	if ok and typeof(result) == "table" then
		status.Text = result.message or "Processing..."
		if result.ok then panel.Visible = false else button.Text = "TRY AGAIN" end
	else
		status.Text = "Connection error. Rejoin if recovery is pending."
		button.Text = "TRY AGAIN"
	end
	busy = false
end)

local function update()
	local active = player:GetAttribute("ReviveWindowActive") == true
	panel.Visible = active
	if active then
		button.Text = "REVIVE AT CHECKPOINT"
		status.Text = "Uses 1 Revive item"
	end
end
player:GetAttributeChangedSignal("ReviveWindowActive"):Connect(update)
player:GetAttributeChangedSignal("ReviveUsePending"):Connect(update)
update()
