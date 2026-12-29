--!strict
-- Small server-status toast for checkpoint saves and progression validation.
-- Install as a LocalScript in StarterPlayerScripts.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "CheckpointStatusGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "Toast"
frame.AnchorPoint = Vector2.new(0.5, 0)
frame.Position = UDim2.new(0.5, 0, 0, 28)
frame.Size = UDim2.new(0.86, 0, 0, 54)
frame.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
frame.BackgroundTransparency = 0.08
frame.BorderSizePixel = 0
frame.Visible = false
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(183, 198, 207)
stroke.Transparency = 0.45
stroke.Thickness = 1
stroke.Parent = frame

local label = Instance.new("TextLabel")
label.BackgroundTransparency = 1
label.Position = UDim2.fromOffset(14, 5)
label.Size = UDim2.new(1, -28, 1, -10)
label.Font = Enum.Font.GothamMedium
label.TextSize = 14
label.TextWrapped = true
label.TextColor3 = Color3.fromRGB(245, 247, 249)
label.Text = ""
label.Parent = frame

local revision = 0
local function show(message: string, isError: boolean)
	if message == "" then return end
	revision += 1
	local current = revision
	label.Text = message
	label.TextColor3 = if isError then Color3.fromRGB(255, 190, 170) else Color3.fromRGB(220, 245, 205)
	stroke.Color = if isError then Color3.fromRGB(230, 120, 95) else Color3.fromRGB(183, 243, 107)
	frame.Visible = true
	frame.BackgroundTransparency = 0.08
	label.TextTransparency = 0
	stroke.Transparency = 0.45

	task.delay(3.2, function()
		if current ~= revision then return end
		local fade = TweenService:Create(frame, TweenInfo.new(0.25), {BackgroundTransparency = 1})
		local textFade = TweenService:Create(label, TweenInfo.new(0.25), {TextTransparency = 1})
		local strokeFade = TweenService:Create(stroke, TweenInfo.new(0.25), {Transparency = 1})
		fade:Play()
		textFade:Play()
		strokeFade:Play()
		fade.Completed:Wait()
		if current == revision then frame.Visible = false end
	end)
end

player:GetAttributeChangedSignal("CheckpointNotice"):Connect(function()
	local notice = player:GetAttribute("CheckpointNotice")
	if typeof(notice) == "string" and notice ~= "" then
		show("Checkpoint saved  •  " .. notice, false)
	end
end)

player:GetAttributeChangedSignal("CheckpointStatus"):Connect(function()
	local status = player:GetAttribute("CheckpointStatus")
	if typeof(status) == "string" and status ~= "" and status ~= "Ready" and status ~= "Saved" then
		show(status, true)
	end
end)

player:GetAttributeChangedSignal("BestTimeNotice"):Connect(function()
	local notice = player:GetAttribute("BestTimeNotice")
	if typeof(notice) == "string" and notice ~= "" then
		show(notice, false)
	end
end)

local initialBestTimeNotice = player:GetAttribute("BestTimeNotice")
if typeof(initialBestTimeNotice) == "string" and initialBestTimeNotice ~= "" then
	show(initialBestTimeNotice, false)
end

local initialStatus = player:GetAttribute("CheckpointStatus")
if typeof(initialStatus) == "string" and initialStatus ~= "" and initialStatus ~= "Ready" and initialStatus ~= "Saved" then
	show(initialStatus, true)
end

player:GetAttributeChangedSignal("VIPAccessNotice"):Connect(function()
	local notice = player:GetAttribute("VIPAccessNotice")
	if typeof(notice) == "string" and notice ~= "" then
		show(notice, true)
		player:SetAttribute("VIPAccessNotice", nil)
	end
end)
