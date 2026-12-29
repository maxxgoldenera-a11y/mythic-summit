--!strict
-- Local overhead title display. Titles are server-authorized Player attributes.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local playerGuis: {[Player]: BillboardGui} = {}

local function clearTitle(player: Player)
	local gui = playerGuis[player]
	if gui then gui:Destroy() end
	playerGuis[player] = nil
end

local function updateTitle(player: Player)
	local character = player.Character
	if not character then return end
	local head = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
	if not head or not head:IsA("BasePart") then return end
	local titleId = player:GetAttribute("EquippedTitle")
	local hidden = player:GetAttribute("TitlesHidden") == true
	local visible = typeof(titleId) == "string" and titleId ~= "" and not hidden
	local gui = playerGuis[player]
	if not gui or gui.Adornee ~= head then
		clearTitle(player)
		gui = Instance.new("BillboardGui")
		gui.Name = "MythicPlayerTitle"
		gui.Size = UDim2.fromOffset(220, 28)
		gui.StudsOffset = Vector3.new(0, 3.8, 0)
		gui.AlwaysOnTop = false
		gui.LightInfluence = 0
		gui.MaxDistance = 110
		gui.Adornee = head
		gui.Parent = head
		playerGuis[player] = gui
		local label = Instance.new("TextLabel")
		label.Name = "TitleText"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 13
		label.TextStrokeTransparency = 0.55
		label.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 0.5
		stroke.Transparency = 0.55
		stroke.Parent = label
	end
	local label = gui:FindFirstChild("TitleText") :: TextLabel?
	if not label then return end
	local titleNames = {
		MasterOfMysteries="Master of Mysteries",
		TheWinner="The Winner",
	}
	label.Text = tostring(player:GetAttribute("EquippedTitleName") or titleNames[titleId] or titleId)
	if titleId == "MasterOfMysteries" then
		label.TextColor3 = Color3.fromRGB(238, 198, 104)
		label.TextStrokeColor3 = Color3.fromRGB(74, 55, 24)
		local gradient = label:FindFirstChildOfClass("UIGradient")
		if not gradient then
			gradient = Instance.new("UIGradient")
			gradient.Parent = label
			TweenService:Create(gradient, TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false), {Rotation=360}):Play()
		end
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 231, 158)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(198, 151, 63)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 240, 190)),
		})
	else
		label.TextColor3 = Color3.fromRGB(242, 238, 224)
		label.TextStrokeColor3 = Color3.fromRGB(20, 22, 22)
		local gradient = label:FindFirstChildOfClass("UIGradient")
		if gradient then gradient:Destroy() end
	end
	gui.Enabled = visible
end

local function watchPlayer(player: Player)
	local function watchCharacter(character: Model)
		character:WaitForChild("Head", 5)
		updateTitle(player)
	end
	player.CharacterAdded:Connect(watchCharacter)
	player:GetAttributeChangedSignal("EquippedTitle"):Connect(function() updateTitle(player) end)
	player:GetAttributeChangedSignal("EquippedTitleName"):Connect(function() updateTitle(player) end)
	player:GetAttributeChangedSignal("TitlesHidden"):Connect(function() updateTitle(player) end)
	if player.Character then task.spawn(watchCharacter, player.Character) end
end

for _, player in Players:GetPlayers() do watchPlayer(player) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(clearTitle)
