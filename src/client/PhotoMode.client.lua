--!strict
-- Client-only Photo Mode. Screenshots are saved through Roblox CaptureService;
-- no local filesystem access or server-side image storage is assumed.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local CaptureService = game:GetService("CaptureService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local active = false
local galleryOpen = false
local yaw = 0
local pitch = math.rad(12)
local distance = 12
local focusMode = "Character"
local freeTarget: Vector3? = nil
local savedCameraType: Enum.CameraType? = nil
local savedSubject: Instance? = nil
local savedCFrame: CFrame? = nil
local savedFov = 70
local filterIndex = 1
local busy = false

local FILTERS = {
	{Name = "Natural", Tint = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0, Brightness = 0},
	{Name = "Warm", Tint = Color3.fromRGB(255, 226, 195), Saturation = 0.08, Contrast = 0.04, Brightness = 0.01},
	{Name = "Dreamy", Tint = Color3.fromRGB(218, 230, 255), Saturation = -0.08, Contrast = -0.08, Brightness = 0.025},
	{Name = "Monochrome", Tint = Color3.fromRGB(235, 235, 235), Saturation = -1, Contrast = 0.12, Brightness = 0},
}

local gui = Instance.new("ScreenGui")
gui.Name = "MythicPhotoMode"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 90
gui.Enabled = true
gui.Parent = playerGui

local function makeButton(parent: Instance, name: string, text: string, position: UDim2, size: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name, button.Text = name, text
	button.Position, button.Size = position, size
	button.BackgroundColor3 = Color3.fromRGB(24, 31, 38)
	button.BackgroundTransparency = 0.08
	button.TextColor3 = Color3.fromRGB(245, 247, 249)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.AutoButtonColor = true
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button
	return button
end

local toggle = makeButton(gui, "OpenPhotoMode", "PHOTO", UDim2.new(1, -104, 0, 18), UDim2.fromOffset(86, 38))
toggle.AnchorPoint = Vector2.new(0, 0)

local panel = Instance.new("Frame")
panel.Name = "Controls"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -18)
panel.Size = UDim2.new(0.96, 0, 0, 164)
panel.BackgroundColor3 = Color3.fromRGB(16, 21, 27)
panel.BackgroundTransparency = 0.08
panel.Visible = false
panel.Parent = gui
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 14)
panelCorner.Parent = panel

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(12, 5)
status.Size = UDim2.new(1, -24, 0, 22)
status.Font = Enum.Font.GothamMedium
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(183, 243, 107)
status.Text = "Photo Mode"
status.Parent = panel

local controls = Instance.new("Frame")
controls.Name = "Buttons"
controls.BackgroundTransparency = 1
controls.Position = UDim2.fromOffset(8, 31)
controls.Size = UDim2.new(1, -16, 1, -38)
controls.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0, 68, 0, 32)
grid.CellPadding = UDim2.fromOffset(4, 4)
grid.FillDirectionMaxCells = 4
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = controls

local galleryPanel = Instance.new("Frame")
galleryPanel.Name = "Gallery"
galleryPanel.AnchorPoint = Vector2.new(0.5, 0.5)
galleryPanel.Position = UDim2.fromScale(0.5, 0.5)
galleryPanel.Size = UDim2.new(0.92, 0, 0.68, 0)
galleryPanel.BackgroundColor3 = Color3.fromRGB(16, 21, 27)
galleryPanel.Visible = false
galleryPanel.Parent = gui
local galleryCorner = Instance.new("UICorner")
galleryCorner.CornerRadius = UDim.new(0, 14)
galleryCorner.Parent = galleryPanel
local galleryTitle = Instance.new("TextLabel")
galleryTitle.BackgroundTransparency = 1
galleryTitle.Position = UDim2.fromOffset(14, 8)
galleryTitle.Size = UDim2.new(1, -70, 0, 30)
galleryTitle.Font = Enum.Font.GothamBold
galleryTitle.TextSize = 16
galleryTitle.TextColor3 = Color3.fromRGB(245, 247, 249)
galleryTitle.TextXAlignment = Enum.TextXAlignment.Left
galleryTitle.Text = "MYTHIC SUMMIT • PHOTO GALLERY"
galleryTitle.Parent = galleryPanel
local galleryClose = makeButton(galleryPanel, "CloseGallery", "CLOSE", UDim2.new(1, -64, 0, 7), UDim2.fromOffset(54, 30))
local galleryScroll = Instance.new("ScrollingFrame")
galleryScroll.Name = "Captures"
galleryScroll.Position = UDim2.fromOffset(10, 44)
galleryScroll.Size = UDim2.new(1, -20, 1, -92)
galleryScroll.BackgroundTransparency = 1
galleryScroll.BorderSizePixel = 0
galleryScroll.ScrollBarThickness = 6
galleryScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
galleryScroll.CanvasSize = UDim2.fromOffset(0, 0)
galleryScroll.Parent = galleryPanel
local galleryMore = makeButton(galleryPanel, "LoadMoreCaptures", "LOAD MORE", UDim2.new(0.5, -54, 1, -40), UDim2.fromOffset(108, 30))
galleryMore.Visible = false
local galleryPages: any = nil
local galleryCount = 0

local function appendGalleryPage(page: {any})
	for _, capture in page do
		galleryCount += 1
		local index = galleryCount
		local tile = Instance.new("Frame")
		tile.Name = "Capture" .. tostring(index)
		tile.BackgroundColor3 = Color3.fromRGB(38, 46, 54)
		tile.BorderSizePixel = 0
		tile.LayoutOrder = index
		tile.Parent = galleryScroll
		local preview = Instance.new("ImageLabel")
		preview.Name = "Preview"
		preview.Position = UDim2.fromOffset(5, 5)
		preview.Size = UDim2.new(1, -10, 1, -36)
		preview.BackgroundColor3 = Color3.fromRGB(12, 16, 20)
		preview.ScaleType = Enum.ScaleType.Fit
		preview.Parent = tile
		local previewOk = pcall(function()
			preview.Image = Content.fromObject(capture)
		end)
		if not previewOk then preview:Destroy() end
		local dateLabel = Instance.new("TextLabel")
		dateLabel.BackgroundTransparency = 1
		dateLabel.Position = UDim2.new(0, 6, 1, -28)
		dateLabel.Size = UDim2.new(1, -12, 0, 22)
		dateLabel.Font = Enum.Font.Gotham
		dateLabel.TextSize = 11
		dateLabel.TextColor3 = Color3.fromRGB(220, 230, 235)
		dateLabel.Text = capture.CaptureTime:FormatLocalTime("LL", "en-us")
		dateLabel.Parent = tile
	end
	galleryMore.Visible = galleryPages ~= nil and not galleryPages.IsFinished
end

local galleryGrid = Instance.new("UIGridLayout")
galleryGrid.CellSize = UDim2.new(0.5, -8, 0, 132)
galleryGrid.CellPadding = UDim2.fromOffset(8, 8)
galleryGrid.SortOrder = Enum.SortOrder.LayoutOrder
galleryGrid.Parent = galleryScroll

local function setFilter(index: number)
	filterIndex = ((index - 1) % #FILTERS) + 1
	local selected = FILTERS[filterIndex]
	local effect = Lighting:FindFirstChild("MythicPhotoFilter") :: ColorCorrectionEffect?
	if not effect then
		effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "MythicPhotoFilter"
		effect.Parent = Lighting
	end
	effect.TintColor = selected.Tint
	effect.Saturation = selected.Saturation
	effect.Contrast = selected.Contrast
	effect.Brightness = selected.Brightness
	status.Text = "Filter: " .. selected.Name
end

local function getTarget(): Vector3?
	if focusMode == "Free" then return freeTarget end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then return root.Position + Vector3.new(0, 2.5, 0) end
	return nil
end

local function updateCamera()
	if not active or not camera then return end
	local target = getTarget()
	if not target then return end
	local horizontal = math.cos(pitch) * distance
	local offset = Vector3.new(math.sin(yaw) * horizontal, math.sin(pitch) * distance, math.cos(yaw) * horizontal)
	camera.CFrame = CFrame.lookAt(target + offset, target)
end

galleryClose.Activated:Connect(function() galleryPanel.Visible = false; galleryOpen = false end)
galleryMore.Activated:Connect(function()
	if busy or not galleryPages or galleryPages.IsFinished then return end
	busy = true
	status.Text = "Loading more captures…"
	task.spawn(function()
		local ok = pcall(function() galleryPages:AdvanceToNextPageAsync() end)
		if ok then
			appendGalleryPage(galleryPages:GetCurrentPage())
			status.Text = tostring(galleryCount) .. " screenshot(s) loaded"
		else
			status.Text = "Could not load the next gallery page"
		end
		busy = false
	end)
end)

local function enterPhotoMode()
	if active then return end
	camera = workspace.CurrentCamera
	if not camera then return end
	active = true
	savedCameraType = camera.CameraType
	savedSubject = camera.CameraSubject
	savedCFrame = camera.CFrame
	savedFov = camera.FieldOfView
	local look = camera.CFrame.LookVector
	yaw = math.atan2(-look.X, -look.Z)
	pitch = math.clamp(math.asin(look.Y), math.rad(-20), math.rad(55))
	distance = 12
	focusMode = "Character"
	freeTarget = camera.CFrame.Position + camera.CFrame.LookVector * distance
	camera.CameraType = Enum.CameraType.Scriptable
	panel.Visible = true
	toggle.Visible = false
	setFilter(1)
	updateCamera()
end

local function exitPhotoMode()
	if not active then return end
	active = false
	galleryOpen = false
	panel.Visible = false
	toggle.Visible = true
	local effect = Lighting:FindFirstChild("MythicPhotoFilter")
	if effect then effect:Destroy() end
	camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = savedCameraType or Enum.CameraType.Custom
		local subject = savedSubject
		if not subject or subject.Parent == nil then
			local character = player.Character
			subject = character and character:FindFirstChildOfClass("Humanoid") or nil
		end
		if subject then camera.CameraSubject = subject end
		if savedCFrame then camera.CFrame = savedCFrame end
		camera.FieldOfView = savedFov
	end
end

local function addControl(name: string, title: string, callback: () -> ())
	local button = makeButton(controls, name, title, UDim2.new(), UDim2.fromOffset(68, 32))
	button.TextSize = 12
	button.LayoutOrder = #controls:GetChildren()
	button.Activated:Connect(callback)
	return button
end

addControl("Focus", "Focus", function()
	if not active then return end
	if focusMode == "Character" then
		focusMode = "Free"
		freeTarget = camera.CFrame.Position + camera.CFrame.LookVector * distance
		status.Text = "Free scenery camera"
	else
		focusMode = "Character"
		status.Text = "Character focus"
	end
	updateCamera()
end)
addControl("RotateLeft", "Rotate ◀", function() yaw -= math.rad(8); updateCamera() end)
addControl("RotateRight", "Rotate ▶", function() yaw += math.rad(8); updateCamera() end)
addControl("TiltUp", "Tilt +", function() pitch = math.clamp(pitch + math.rad(5), math.rad(-20), math.rad(65)); updateCamera() end)
addControl("TiltDown", "Tilt −", function() pitch = math.clamp(pitch - math.rad(5), math.rad(-20), math.rad(65)); updateCamera() end)
addControl("ZoomIn", "Zoom +", function() distance = math.max(4, distance - 1); updateCamera() end)
addControl("ZoomOut", "Zoom −", function() distance = math.min(40, distance + 1); updateCamera() end)
addControl("Filter", "Filter", function() setFilter(filterIndex + 1) end)
addControl("Capture", "Capture", function()
	if busy or not active then return end
	busy = true
	status.Text = "Capturing…"
	local ok, err = pcall(function()
		CaptureService:TakeScreenshotCaptureAsync(function(result, capture)
			if result == Enum.ScreenshotCaptureResult.Success and capture then
				local saveOk = pcall(function()
					CaptureService:PromptSaveCapturesToGallery({capture}, function(results)
						local saved = results[capture] == true
						status.Text = if saved then "Saved to Roblox Captures" else "Capture not saved"
						busy = false
					end)
				end)
				if not saveOk then status.Text = "Save prompt unavailable"; busy = false end
			else
				status.Text = "Screenshot unavailable on this device"
				busy = false
			end
		end, {UICaptureMode = Enum.UICaptureMode.None})
	end)
	if not ok then status.Text = "Capture unavailable"; busy = false; warn(err) end
end)
addControl("Gallery", "Gallery", function()
	if busy then return end
	busy = true
	status.Text = "Requesting gallery access…"
	task.spawn(function()
		local ok, result = pcall(function()
			return CaptureService:PromptCaptureGalleryPermissionAsync(Enum.CaptureGalleryPermission.ReadAndUpload)
		end)
		if not ok or result ~= true then
			status.Text = "Gallery permission not granted"
			busy = false
			return
		end
		local readOk, readResult, pages = pcall(function()
			return CaptureService:ReadCapturesFromGalleryAsync({Enum.CaptureType.Screenshot}, false)
		end)
		if not readOk or readResult ~= Enum.ReadCapturesFromGalleryResult.Success or not pages then
			status.Text = "Gallery could not be opened"
			busy = false
			return
		end
		galleryPages = pages
		galleryCount = 0
		for _, child in galleryScroll:GetChildren() do
			if child:IsA("Frame") then child:Destroy() end
		end
		appendGalleryPage(pages:GetCurrentPage())
		galleryPanel.Visible = true
		galleryOpen = true
		status.Text = tostring(galleryCount) .. " screenshot(s) loaded"
		busy = false
		-- Gallery entries are local Roblox Capture objects; no image bytes are
		-- uploaded to this experience or copied to an arbitrary filesystem.
	end)
end)
addControl("Exit", "Exit", exitPhotoMode)

toggle.Activated:Connect(enterPhotoMode)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not active then return end
	if input.KeyCode == Enum.KeyCode.Escape then exitPhotoMode() end
end)
player.CharacterAdded:Connect(function()
	if active then exitPhotoMode() end
end)
