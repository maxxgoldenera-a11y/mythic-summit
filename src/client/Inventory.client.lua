--!strict
-- Read-only inventory overview. Item balances are server-published player attributes;
-- item spending remains in the dedicated Trail Hint and Revive server handlers.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local signals = playerGui:WaitForChild("MythicHUDSignals")
local openSignal = signals:WaitForChild("OpenInventory") :: BindableEvent

local gui = Instance.new("ScreenGui")
gui.Name = "MythicInventory"
gui.ResetOnSpawn = false
gui.DisplayOrder = 19
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "InventoryPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.88, 0, 0, 250)
panel.BackgroundColor3 = Color3.fromRGB(18, 23, 29)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local heading = Instance.new("TextLabel")
heading.BackgroundTransparency = 1
heading.Position = UDim2.fromOffset(14, 8)
heading.Size = UDim2.new(1, -64, 0, 36)
heading.Font = Enum.Font.GothamBold
heading.TextSize = 17
heading.TextColor3 = Color3.fromRGB(183, 243, 107)
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.Text = "INVENTORY"
heading.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(36, 34)
close.Position = UDim2.new(1, -46, 0, 8)
close.BackgroundColor3 = Color3.fromRGB(55, 62, 70)
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 14
close.Text = "X"
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local function makeItemCard(name: string, y: number, description: string): (Frame, TextLabel)
	local card = Instance.new("Frame")
	card.Name = name
	card.Position = UDim2.fromOffset(12, y)
	card.Size = UDim2.new(1, -24, 0, 76)
	card.BackgroundColor3 = Color3.fromRGB(35, 43, 50)
	card.Parent = panel
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(10, 7)
	title.Size = UDim2.new(1, -80, 0, 22)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextColor3 = Color3.fromRGB(240, 245, 248)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = name
	title.Parent = card

	local detail = Instance.new("TextLabel")
	detail.BackgroundTransparency = 1
	detail.Position = UDim2.fromOffset(10, 30)
	detail.Size = UDim2.new(1, -20, 0, 38)
	detail.Font = Enum.Font.Gotham
	detail.TextSize = 11
	detail.TextWrapped = true
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.TextColor3 = Color3.fromRGB(180, 194, 202)
	detail.Text = description
	detail.Parent = card

	local count = Instance.new("TextLabel")
	count.Name = "Count"
	count.AnchorPoint = Vector2.new(1, 0.5)
	count.Position = UDim2.new(1, -10, 0.5, 0)
	count.Size = UDim2.fromOffset(58, 34)
	count.BackgroundColor3 = Color3.fromRGB(25, 34, 40)
	count.TextColor3 = Color3.fromRGB(183, 243, 107)
	count.Font = Enum.Font.GothamBlack
	count.TextSize = 18
	count.Text = "—"
	count.Parent = card
	Instance.new("UICorner", count).CornerRadius = UDim.new(0, 7)
	return card, count
end

local _, reviveCount = makeItemCard("REVIVE", 54, "Use after a fall to return through your saved checkpoint.")
local _, hintCount = makeItemCard("TRAIL HINT", 138, "Use near a hidden mystery to reveal a clue for 10 minutes.")

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 14, 1, -28)
status.Size = UDim2.new(1, -28, 0, 18)
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.TextColor3 = Color3.fromRGB(150, 168, 178)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Balances are synced from the server."
status.Parent = panel

local function readCount(attribute: string): (string, boolean)
	local value = player:GetAttribute(attribute)
	if typeof(value) ~= "number" or value < 0 then return "—", false end
	return tostring(math.floor(value)), true
end

local function refresh()
	local revive, reviveReady = readCount("Consumable_revive")
	local hint, hintReady = readCount("Consumable_trail_hint")
	reviveCount.Text = revive
	hintCount.Text = hint
	if reviveReady and hintReady then
		status.Text = "Balances are synced from the server."
	else
		status.Text = "Inventory is loading or temporarily unavailable."
	end
end

openSignal.Event:Connect(function()
	panel.Visible = true
	refresh()
end)
close.Activated:Connect(function() panel.Visible = false end)
player:GetAttributeChangedSignal("Consumable_revive"):Connect(refresh)
player:GetAttributeChangedSignal("Consumable_trail_hint"):Connect(refresh)
task.spawn(function()
	while true do
		if panel.Visible then refresh() end
		task.wait(2)
	end
end)
