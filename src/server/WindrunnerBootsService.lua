--!strict
-- Free Windrunner Boots. The Tool is an inventory icon only: no shoe mesh is
-- attached to the avatar. A server-observed +10% WalkSpeed baseline is applied
-- while equipped. Ranked/PB eligibility is invalidated if the player disables
-- the boots after a fresh run has started.

local Players = game:GetService("Players")

local Service = {}
local BASE_WALK_SPEED = 16
local SPEED_MULTIPLIER = 1.10
local TOOL_NAME = "Windrunner Boots"
local runningConnections: {[Player]: RBXScriptConnection} = {}

local function setTrailEnabled(character: Model, enabled: boolean)
	for _, instance in character:GetDescendants() do
		if instance:IsA("Trail") and instance.Name == "WindrunnerFootTrail" then
			instance.Enabled = enabled
		end
	end
end

local function createFootTrail(part: BasePart)
	for _, child in part:GetChildren() do
		if child.Name == "WindrunnerAttachmentA" or child.Name == "WindrunnerAttachmentB" or child.Name == "WindrunnerFootTrail" then
			child:Destroy()
		end
	end
	local a = Instance.new("Attachment")
	a.Name = "WindrunnerAttachmentA"
	a.Position = Vector3.new(-0.18, 0, 0)
	a.Parent = part
	local b = Instance.new("Attachment")
	b.Name = "WindrunnerAttachmentB"
	b.Position = Vector3.new(0.18, 0, 0)
	b.Parent = part
	local trail = Instance.new("Trail")
	trail.Name = "WindrunnerFootTrail"
	trail.Attachment0 = a
	trail.Attachment1 = b
	trail.Lifetime = 0.22
	trail.MinLength = 0.08
	trail.FaceCamera = true
	trail.LightEmission = 0.35
	trail.Color = ColorSequence.new(Color3.fromRGB(210, 238, 255), Color3.fromRGB(255, 255, 255))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.Enabled = false
	trail.Parent = part
end

local function applySpeed(player: Player, humanoid: Humanoid)
	local baseSpeed = tonumber(humanoid:GetAttribute("MythicBaseWalkSpeed"))
	if not baseSpeed or baseSpeed ~= baseSpeed or baseSpeed == math.huge or baseSpeed == -math.huge then
		baseSpeed = BASE_WALK_SPEED
		humanoid:SetAttribute("MythicBaseWalkSpeed", baseSpeed)
	end
	local multiplier = if player:GetAttribute("WindrunnerBootsEquipped") == true then SPEED_MULTIPLIER else 1
	local targetSpeed = baseSpeed * multiplier
	humanoid:SetAttribute("MythicAppliedWalkSpeed", targetSpeed)
	humanoid.WalkSpeed = targetSpeed
end

local function applyCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then return end
	if humanoid:GetAttribute("MythicBaseWalkSpeed") == nil then
		humanoid:SetAttribute("MythicBaseWalkSpeed", humanoid.WalkSpeed)
	end
	applySpeed(player, humanoid)
	humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		local applied = tonumber(humanoid:GetAttribute("MythicAppliedWalkSpeed"))
		if applied and math.abs(humanoid.WalkSpeed - applied) < 0.001 then return end
		local multiplier = if player:GetAttribute("WindrunnerBootsEquipped") == true then SPEED_MULTIPLIER else 1
		humanoid:SetAttribute("MythicBaseWalkSpeed", humanoid.WalkSpeed / multiplier)
		applySpeed(player, humanoid)
	end)

	local left = character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg")
	local right = character:FindFirstChild("RightFoot") or character:FindFirstChild("Right Leg")
	if left and left:IsA("BasePart") then createFootTrail(left) end
	if right and right:IsA("BasePart") then createFootTrail(right) end
	setTrailEnabled(character, false)

	local previous = runningConnections[player]
	if previous then previous:Disconnect() end
	runningConnections[player] = humanoid.Running:Connect(function(speed)
		setTrailEnabled(character, player:GetAttribute("WindrunnerBootsEquipped") == true and speed > 0.5)
	end)
end

local function setEquipped(player: Player, equipped: boolean)
	player:SetAttribute("WindrunnerBootsEquipped", equipped)
	if not equipped then
		-- A run that started with the baseline must never submit a PB after
		-- temporarily removing the speed modifier, even if re-equipped later.
		player:SetAttribute("WindrunnerRunBaselineValid", false)
	elseif player:GetAttribute("RunStarted") ~= true then
		player:SetAttribute("WindrunnerRunBaselineValid", true)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then applySpeed(player, humanoid) end
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		setTrailEnabled(character, equipped and humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.1)
	end
end

local function attachTool(player: Player, tool: Tool)
	if tool.Name ~= TOOL_NAME or tool:GetAttribute("MythicWindrunnerConnected") == true then return end
	tool:SetAttribute("MythicWindrunnerConnected", true)
	tool.Activated:Connect(function()
		if player.Parent ~= Players or tool.Parent ~= player.Character then return end
		setEquipped(player, player:GetAttribute("WindrunnerBootsEquipped") ~= true)
	end)
end

local function ensureTool(player: Player)
	player:SetAttribute("WindrunnerBootsOwned", true)
	if player:GetAttribute("WindrunnerBootsEquipped") == nil then
		player:SetAttribute("WindrunnerBootsEquipped", false)
	end
	local starterGear = player:FindFirstChildOfClass("StarterGear")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not starterGear or not backpack then return end

	local starterTool = starterGear:FindFirstChild(TOOL_NAME)
	if not starterTool then
		local tool = Instance.new("Tool")
		tool.Name = TOOL_NAME
		tool.ToolTip = "Tap while holding to toggle the permanent +10% movement boost."
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool.ManualActivationOnly = false
		tool:SetAttribute("MythicWindrunnerTool", true)
		tool.Parent = starterGear
	end

	local backpackTool = backpack:FindFirstChild(TOOL_NAME)
	local characterTool = player.Character and player.Character:FindFirstChild(TOOL_NAME)
	if not backpackTool and not characterTool then
		local template = starterGear:FindFirstChild(TOOL_NAME)
		if template and template:IsA("Tool") then
			backpackTool = template:Clone()
			backpackTool:SetAttribute("MythicWindrunnerConnected", nil)
			backpackTool.Parent = backpack
		end
	end
	local activeTool = backpackTool or characterTool
	if activeTool and activeTool:IsA("Tool") then attachTool(player, activeTool) end
end

local function setupPlayer(player: Player)
	player:SetAttribute("WindrunnerBootsOwned", true)
	if player:GetAttribute("WindrunnerBootsEquipped") == nil then
		player:SetAttribute("WindrunnerBootsEquipped", false)
	end
	local backpack = player:WaitForChild("Backpack", 10)
	local starterGear = player:WaitForChild("StarterGear", 10)
	if backpack and starterGear then
		backpack.ChildAdded:Connect(function(child)
			if not child:IsA("Tool") or child.Name ~= TOOL_NAME then return end
			for _, existing in backpack:GetChildren() do
				if existing ~= child and existing:IsA("Tool") and existing.Name == TOOL_NAME then
					child:Destroy()
					return
				end
			end
			attachTool(player, child)
		end)
		ensureTool(player)
	end
	player.CharacterAdded:Connect(function(character)
		task.defer(ensureTool, player)
		task.spawn(applyCharacter, player, character)
	end)
	if player.Character then task.spawn(applyCharacter, player, player.Character) end
end

function Service.Init()
	Players.PlayerAdded:Connect(function(player) task.spawn(setupPlayer, player) end)
	for _, player in Players:GetPlayers() do task.spawn(setupPlayer, player) end
	Players.PlayerRemoving:Connect(function(player)
		local connection = runningConnections[player]
		if connection then connection:Disconnect() end
		runningConnections[player] = nil
	end)
end

return Service
