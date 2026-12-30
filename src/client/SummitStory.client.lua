--!strict
-- Place as LocalScript: StarterPlayer/StarterPlayerScripts/SummitStory.client.lua
-- Cinematic prototype. Replace placeholder scene positions after the summit map is built.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SummitStoryRemote") :: RemoteEvent
local camera = workspace.CurrentCamera
local playing = false
local skipRequested = false
local inviteFromUserId: number? = nil

local gui = Instance.new("ScreenGui")
gui.Name = "SummitStoryGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "StoryPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.82)
panel.Size = UDim2.fromScale(0.78, 0.16)
panel.BackgroundColor3 = Color3.fromRGB(17, 24, 35)
panel.BackgroundTransparency = 0.18
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local caption = Instance.new("TextLabel")
caption.BackgroundTransparency = 1
caption.Size = UDim2.fromScale(0.94, 0.72)
caption.Position = UDim2.fromScale(0.03, 0.04)
caption.Font = Enum.Font.GothamMedium
caption.TextColor3 = Color3.fromRGB(245, 241, 232)
caption.TextScaled = true
caption.TextWrapped = true
caption.Parent = panel

local skip = Instance.new("TextButton")
skip.Size = UDim2.fromScale(0.22, 0.2)
skip.Position = UDim2.fromScale(0.75, 0.77)
skip.BackgroundColor3 = Color3.fromRGB(183, 217, 208)
skip.TextColor3 = Color3.fromRGB(24, 39, 44)
skip.Font = Enum.Font.GothamBold
skip.TextScaled = true
skip.Text = "SKIP"
skip.Parent = panel
Instance.new("UICorner", skip).CornerRadius = UDim.new(0, 8)
skip.Activated:Connect(function() skipRequested = true end)

local choicePanel = Instance.new("Frame")
choicePanel.AnchorPoint = Vector2.new(0.5, 0.5)
choicePanel.Position = UDim2.fromScale(0.5, 0.5)
choicePanel.Size = UDim2.fromScale(0.82, 0.2)
choicePanel.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
choicePanel.Visible = false
choicePanel.Parent = gui
Instance.new("UICorner", choicePanel).CornerRadius = UDim.new(0, 12)

local choiceTitle = Instance.new("TextLabel")
choiceTitle.BackgroundTransparency = 1
choiceTitle.Position = UDim2.fromScale(0.04, 0.06)
choiceTitle.Size = UDim2.fromScale(0.92, 0.35)
choiceTitle.Text = "YOUR JOURNEY HAS REACHED THE SUMMIT"
choiceTitle.TextColor3 = Color3.new(1,1,1)
choiceTitle.TextScaled = true
choiceTitle.Font = Enum.Font.GothamBold
choiceTitle.Parent = choicePanel

local soloButton = Instance.new("TextButton")
soloButton.Position = UDim2.fromScale(0.05, 0.52)
soloButton.Size = UDim2.fromScale(0.42, 0.34)
soloButton.BackgroundColor3 = Color3.fromRGB(185, 217, 208)
soloButton.TextColor3 = Color3.fromRGB(20, 25, 32)
soloButton.Text = "THE LAST LIGHT"
soloButton.TextScaled = true
soloButton.Font = Enum.Font.GothamBold
soloButton.Parent = choicePanel
Instance.new("UICorner", soloButton).CornerRadius = UDim.new(0, 8)

local duoButton = Instance.new("TextButton")
duoButton.Position = UDim2.fromScale(0.53, 0.52)
duoButton.Size = UDim2.fromScale(0.42, 0.34)
duoButton.BackgroundColor3 = Color3.fromRGB(244, 195, 211)
duoButton.TextColor3 = Color3.fromRGB(35, 25, 35)
duoButton.Text = "TWO SOULS, ONE HORIZON"
duoButton.TextScaled = true
duoButton.Font = Enum.Font.GothamBold
duoButton.Parent = choicePanel
Instance.new("UICorner", duoButton).CornerRadius = UDim.new(0, 8)

soloButton.Activated:Connect(function()
	choicePanel.Visible = false
	remote:FireServer("StartSolo")
end)

local invitePanel = Instance.new("Frame")
invitePanel.AnchorPoint = Vector2.new(0.5, 0.5)
invitePanel.Position = UDim2.fromScale(0.5, 0.5)
invitePanel.Size = UDim2.fromScale(0.78, 0.2)
invitePanel.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
invitePanel.Visible = false
invitePanel.Parent = gui
Instance.new("UICorner", invitePanel).CornerRadius = UDim.new(0, 12)

local inviteText = Instance.new("TextLabel")
inviteText.BackgroundTransparency = 1
inviteText.Position = UDim2.fromScale(0.04, 0.06)
inviteText.Size = UDim2.fromScale(0.92, 0.42)
inviteText.Font = Enum.Font.GothamMedium
inviteText.TextColor3 = Color3.new(1,1,1)
inviteText.TextScaled = true
inviteText.Parent = invitePanel

local function makeButton(text: string, x: number, color: Color3): TextButton
	local button = Instance.new("TextButton")
	button.Position = UDim2.fromScale(x, 0.58)
	button.Size = UDim2.fromScale(0.42, 0.3)
	button.BackgroundColor3 = color
	button.TextColor3 = Color3.fromRGB(20, 25, 32)
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextScaled = true
	button.Parent = invitePanel
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	return button
end
local accept = makeButton("ACCEPT", 0.05, Color3.fromRGB(185, 222, 199))
local decline = makeButton("DECLINE", 0.53, Color3.fromRGB(230, 190, 190))
accept.Activated:Connect(function()
	if inviteFromUserId then remote:FireServer("Respond", true) end
	inviteFromUserId = nil
	invitePanel.Visible = false
end)
decline.Activated:Connect(function()
	remote:FireServer("Respond", false)
	inviteFromUserId = nil
	invitePanel.Visible = false
end)

local function waitOrSkip(seconds: number)
	local start = os.clock()
	while os.clock() - start < seconds and not skipRequested do task.wait(0.05) end
end

local function setCaption(text: string)
	caption.Text = text
	panel.Visible = true
	caption.TextTransparency = 1
	TweenService:Create(caption, TweenInfo.new(0.45), {TextTransparency = 0}):Play()
end

local function cameraShot(root: BasePart, offset: Vector3, lookOffset: Vector3, duration: number)
	if skipRequested or not root.Parent then return end
	local target = CFrame.lookAt(root.Position + offset, root.Position + lookOffset)
	local tween = TweenService:Create(camera, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = target})
	tween:Play()
	local start = os.clock()
	while os.clock() - start < duration and not skipRequested do task.wait(0.05) end
	tween:Cancel()
end

local function playStory(mode: string, partnerName: string?)
	if playing then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local activeCamera = workspace.CurrentCamera
	if not root or not root:IsA("BasePart") or not activeCamera then return end

	playing = true
	skipRequested = false
	camera = activeCamera
	local oldType, oldSubject, oldCFrame = activeCamera.CameraType, activeCamera.CameraSubject, activeCamera.CFrame
	local oldFov = activeCamera.FieldOfView
	local color: ColorCorrectionEffect? = nil
	local bloom: BloomEffect? = nil

	local function cleanup()
		panel.Visible = false
		choicePanel.Visible = false
		if color then color:Destroy(); color = nil end
		if bloom then bloom:Destroy(); bloom = nil end

		-- A respawn can destroy the old Humanoid while the cinematic is running.
		-- Restore the current camera to a valid subject instead of leaving it Scriptable.
		local currentCamera = workspace.CurrentCamera
		if currentCamera then
			local restoreSubject = oldSubject
			if not restoreSubject or not restoreSubject.Parent then
				local currentCharacter = player.Character
				restoreSubject = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
			end
			currentCamera.CameraType = oldType
			if restoreSubject then currentCamera.CameraSubject = restoreSubject end
			currentCamera.CFrame = oldCFrame
			currentCamera.FieldOfView = oldFov
		end
		playing = false
	end

	local ok, err = pcall(function()
		local colorEffect = Instance.new("ColorCorrectionEffect")
		color = colorEffect
		colorEffect.Name = "SummitStoryColor"
		colorEffect.Parent = Lighting
		local bloomEffect = Instance.new("BloomEffect")
		bloom = bloomEffect
		bloomEffect.Name = "SummitStoryBloom"
		bloomEffect.Intensity = 0.25
		bloomEffect.Size = 18
		bloomEffect.Threshold = 1.1
		bloomEffect.Parent = Lighting

		activeCamera.CameraType = Enum.CameraType.Scriptable
		activeCamera.FieldOfView = 55
		panel.Visible = true

		if mode == "Duo" then
			colorEffect.TintColor = Color3.fromRGB(255, 220, 226)
			colorEffect.Saturation = 0.12
			setCaption("TWO DESTINATIONS\\nTwo paths, one mountain...")
			cameraShot(root, Vector3.new(8, 4, 10), Vector3.new(0, 2, 0), 4)
			waitOrSkip(1)
			setCaption("THE FORGOTTEN PROMISE\\nSome promises are carried beyond the clouds.")
			cameraShot(root, Vector3.new(-7, 3, 8), Vector3.new(0, 2, 0), 4)
			waitOrSkip(1)
			setCaption("ONE HORIZON\\n" .. (partnerName or "Together") .. " — some journeys are better shared.")
			cameraShot(root, Vector3.new(0, 7, 15), Vector3.new(0, 1, 0), 5)
			waitOrSkip(2)
			setCaption("TWO SOULS, ONE HORIZON\\nSome memories are better shared.")
		else
			colorEffect.TintColor = Color3.fromRGB(205, 224, 255)
			colorEffect.Saturation = -0.08
			setCaption("THE FORGOTTEN PATH\\nEvery step carries an echo.")
			cameraShot(root, Vector3.new(8, 5, 12), Vector3.new(0, 1, 0), 4)
			waitOrSkip(1)
			setCaption("THE FINAL CLIMB\\nThrough the storm, keep going.")
			cameraShot(root, Vector3.new(-9, 4, 9), Vector3.new(0, 2, 0), 4)
			waitOrSkip(1)
			setCaption("THE LAST LIGHT\\nPerhaps the journey was what you were meant to find.")
			cameraShot(root, Vector3.new(0, 8, 17), Vector3.new(0, 1, 0), 5)
			waitOrSkip(2)
			setCaption("THE LAST LIGHT\\nThe summit is yours.")
		end

		if not skipRequested then task.wait(3) end
	end)

	cleanup()
	if not ok then warn("MYTHIC SUMMIT: summit cinematic stopped safely", err) end
end

player.CharacterRemoving:Connect(function()
	if playing then skipRequested = true end
end)
player.CharacterAdded:Connect(function()
	if playing then skipRequested = true end
end)

remote.OnClientEvent:Connect(function(action: string, data)
	if action == "ShowChoice" then
		choicePanel.Visible = true
	elseif action == "PlayStory" and typeof(data) == "table" then
		choicePanel.Visible = false
		task.spawn(function()
			playStory(data.mode == "Duo" and "Duo" or "Solo", data.partnerName)
			remote:FireServer("StoryComplete")
		end)
	elseif action == "InviteReceived" and typeof(data) == "table" then
		inviteFromUserId = data.fromUserId
		inviteText.Text = tostring(data.fromName or "A climber") .. " invited you to the Duo Summit Story."
		invitePanel.Visible = true
	elseif action == "Notice" then
		inviteText.Text = tostring(data)
		invitePanel.Visible = true
		task.delay(3, function() if not inviteFromUserId then invitePanel.Visible = false end end)
	end
end)

-- The local player can invite the nearest player while both are at the summit.
-- Press E on keyboard or use the on-screen prompt created below.
local inviteButton = Instance.new("TextButton")
inviteButton.AnchorPoint = Vector2.new(0.5, 1)
inviteButton.Position = UDim2.fromScale(0.5, 0.96)
inviteButton.Size = UDim2.fromScale(0.72, 0.07)
inviteButton.BackgroundColor3 = Color3.fromRGB(183, 217, 208)
inviteButton.TextColor3 = Color3.fromRGB(24, 39, 44)
inviteButton.Font = Enum.Font.GothamBold
inviteButton.TextScaled = true
inviteButton.Text = "INVITE NEARBY PLAYER TO DUO STORY"
inviteButton.Visible = false
inviteButton.Parent = gui
Instance.new("UICorner", inviteButton).CornerRadius = UDim.new(0, 8)

local function nearestPlayer(): Player?
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myRoot or not myRoot:IsA("BasePart") then return nil end
	local nearest, bestDistance = nil, 35
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot and otherRoot:IsA("BasePart") then
				local distance = (myRoot.Position - otherRoot.Position).Magnitude
				if distance < bestDistance then nearest, bestDistance = other, distance end
			end
		end
	end
	return nearest
end
inviteButton.Activated:Connect(function()
	local target = nearestPlayer()
	if target then remote:FireServer("Invite", target.UserId) end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= Enum.KeyCode.E or not inviteButton.Visible or playing then return end
	local target = nearestPlayer()
	if target then remote:FireServer("Invite", target.UserId) end
end)
duoButton.Activated:Connect(function()
	local target = nearestPlayer()
	if target then
		choicePanel.Visible = false
		remote:FireServer("Invite", target.UserId)
	else
		choiceTitle.Text = "NO NEARBY PLAYER FOUND. YOU CAN STILL CHOOSE SOLO."
	end
end)

task.spawn(function()
	while gui.Parent do
		local ok = false
		local myChar = player.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if myRoot and myRoot:IsA("BasePart") then
			for _, finish in CollectionService:GetTagged("SummitFinish") do
				if finish:IsA("BasePart") and (myRoot.Position - finish.Position).Magnitude <= 40 then
					ok = true
					break
				end
			end
		end
		inviteButton.Visible = ok and not playing and not choicePanel.Visible
		task.wait(1)
	end
end)
