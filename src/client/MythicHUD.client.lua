--!strict
-- Minimal responsive progress HUD with inactivity auto-hide and explicit Hide UI.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local TOTAL_CHECKPOINTS = 18
local AUTO_HIDE_SECONDS = 12

local gui = Instance.new("ScreenGui")
gui.Name = "MythicSummitHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.Parent = playerGui

local function makePanel(name: string, position: UDim2, size: UDim2): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.Position = position
	panel.Size = size
	panel.BackgroundColor3 = Color3.fromRGB(16, 22, 28)
	panel.BackgroundTransparency = 0.12
	panel.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = panel
	return panel
end

local stats = makePanel("Progress", UDim2.fromOffset(12, 12), UDim2.fromOffset(220, 186))
local statsText = Instance.new("TextLabel")
statsText.BackgroundTransparency = 1
statsText.Position = UDim2.fromOffset(10, 7)
statsText.Size = UDim2.new(1, -20, 0, 76)
statsText.Font = Enum.Font.GothamBold
statsText.TextSize = 12
statsText.TextColor3 = Color3.fromRGB(240, 245, 248)
statsText.TextXAlignment = Enum.TextXAlignment.Left
statsText.TextYAlignment = Enum.TextYAlignment.Top
statsText.TextWrapped = true
statsText.Parent = stats

local signals = playerGui:FindFirstChild("MythicHUDSignals") or Instance.new("Folder")
signals.Name = "MythicHUDSignals"
signals.Parent = playerGui
local function getSignal(name: string): BindableEvent
	local signal = signals:FindFirstChild(name) or Instance.new("BindableEvent")
	signal.Name = name
	signal.Parent = signals
	return signal :: BindableEvent
end
local openJournalSignal = getSignal("OpenJournal")
local openMysteriesSignal = getSignal("OpenMysteries")
local openAchievementsSignal = getSignal("OpenAchievements")
local openInventorySignal = getSignal("OpenInventory")
local visibilitySignal = getSignal("VisibilityChanged")

local function makeNavButton(name: string, text: string, position: UDim2, size: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = Color3.fromRGB(42, 58, 65)
	button.TextColor3 = Color3.fromRGB(183, 243, 107)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 11
	button.Text = text
	button.Parent = stats
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
	return button
end

local journalButton = makeNavButton("OpenJournal", "MEMORIES", UDim2.fromOffset(10, 92), UDim2.fromOffset(92, 26))
local mysteriesButton = makeNavButton("OpenMysteries", "MYSTERIES", UDim2.fromOffset(108, 92), UDim2.fromOffset(100, 26))
local achievementsButton = makeNavButton("OpenAchievements", "ACHIEVEMENTS", UDim2.fromOffset(10, 122), UDim2.fromOffset(198, 26))
local inventoryButton = makeNavButton("OpenInventory", "INVENTORY", UDim2.fromOffset(10, 152), UDim2.fromOffset(198, 26))

local timerPanel = makePanel("SpeedrunTimer", UDim2.new(1, -172, 0, 12), UDim2.fromOffset(160, 54))
local timerText = Instance.new("TextLabel")
timerText.BackgroundTransparency = 1
timerText.Size = UDim2.fromScale(1, 1)
timerText.Font = Enum.Font.GothamBlack
timerText.TextSize = 20
timerText.TextColor3 = Color3.fromRGB(183, 243, 107)
timerText.Text = "--:--"
timerText.Parent = timerPanel

local hideButton = Instance.new("TextButton")
hideButton.Name = "HideUI"
hideButton.AnchorPoint = Vector2.new(0, 0)
hideButton.Position = UDim2.fromOffset(12, 204)
hideButton.Size = UDim2.fromOffset(66, 28)
hideButton.BackgroundColor3 = Color3.fromRGB(35, 45, 54)
hideButton.TextColor3 = Color3.fromRGB(235, 242, 246)
hideButton.Font = Enum.Font.GothamBold
hideButton.TextSize = 11
hideButton.Text = "HIDE UI"
hideButton.Parent = gui
Instance.new("UICorner", hideButton).CornerRadius = UDim.new(0, 8)

local showButton = Instance.new("TextButton")
showButton.Name = "ShowUI"
showButton.AnchorPoint = Vector2.new(0, 0)
showButton.Position = UDim2.fromOffset(12, 12)
showButton.Size = UDim2.fromOffset(76, 34)
showButton.BackgroundColor3 = Color3.fromRGB(31, 48, 58)
showButton.TextColor3 = Color3.fromRGB(235, 244, 248)
showButton.Font = Enum.Font.GothamBold
showButton.TextSize = 12
showButton.Text = "SHOW UI"
showButton.Visible = false
showButton.Parent = gui
Instance.new("UICorner", showButton).CornerRadius = UDim.new(0, 8)

local userHidden = false
local autoHidden = false
local lastActivity = os.clock()

local function setHidden(hidden: boolean)
	autoHidden = hidden
	stats.Visible = not hidden and not userHidden
	timerPanel.Visible = not hidden and not userHidden
	hideButton.Visible = not hidden and not userHidden
	showButton.Visible = hidden or userHidden
	visibilitySignal:Fire(not hidden and not userHidden)
end

journalButton.Activated:Connect(function()
	lastActivity = os.clock()
	if autoHidden then setHidden(false) end
	openJournalSignal:Fire()
end)
mysteriesButton.Activated:Connect(function()
	lastActivity = os.clock()
	if autoHidden then setHidden(false) end
	openMysteriesSignal:Fire()
end)
achievementsButton.Activated:Connect(function()
	lastActivity = os.clock()
	if autoHidden then setHidden(false) end
	openAchievementsSignal:Fire()
end)
inventoryButton.Activated:Connect(function()
	lastActivity = os.clock()
	if autoHidden then setHidden(false) end
	openInventorySignal:Fire()
end)

local function formatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local remainder = seconds % 60
	if hours > 0 then return string.format("%02d:%02d:%02d", hours, minutes, remainder) end
	return string.format("%02d:%02d", minutes, remainder)
end

local function refresh()
	local summits = math.max(0, math.floor(tonumber(player:GetAttribute("Summits")) or 0))
	local checkpoint = math.clamp(math.floor(tonumber(player:GetAttribute("CheckpointId")) or 0), 0, TOTAL_CHECKPOINTS)
	local checkpointName = tostring(player:GetAttribute("CheckpointName") or "Base Camp")
	local zone = tostring(player:GetAttribute("CurrentMountainZone") or "Base Camp")
	statsText.Text = string.format("SUMMITS  %d\nCHECKPOINT  %d / %d\n%s\n%s", summits, checkpoint, TOTAL_CHECKPOINTS, checkpointName, zone)

	local runStarted = player:GetAttribute("RunStarted") == true
	local startAt = tonumber(player:GetAttribute("RunStartedAtUnix"))
	if runStarted and startAt then
		timerText.Text = formatTime(os.time() - startAt)
		timerPanel.Visible = not userHidden and not autoHidden
	else
		timerText.Text = "--:--"
		timerPanel.Visible = false
	end
end

hideButton.Activated:Connect(function()
	userHidden = true
	stats.Visible = false
	timerPanel.Visible = false
	hideButton.Visible = false
	showButton.Visible = true
	visibilitySignal:Fire(false)
end)
showButton.Activated:Connect(function()
	userHidden = false
	lastActivity = os.clock()
	setHidden(false)
	refresh()
end)

local function registerActivity()
	if userHidden then return end
	lastActivity = os.clock()
	if autoHidden then setHidden(false) end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed then registerActivity() end
end)
UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
		registerActivity()
	end
end)

for _, attribute in {"Summits", "CheckpointId", "CheckpointName", "CurrentMountainZone", "RunStarted", "RunStartedAtUnix"} do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end

task.spawn(function()
	while true do
		refresh()
		if not userHidden and not autoHidden and os.clock() - lastActivity >= AUTO_HIDE_SECONDS then
			setHidden(true)
		end
		task.wait(1)
	end
end)
