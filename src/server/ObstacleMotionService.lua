--!strict
-- Server-authoritative motion and timing for tagged obby obstacles.
-- Supported tags: MovingObstacle, RotatingObstacle, CollapsingObstacle.
-- The generator supplies safe defaults through attributes; no client controls motion.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Service = {}
local connections: {[Instance]: {RBXScriptConnection}} = {}
local tweens: {[Instance]: Tween} = {}
local collapseBusy: {[Instance]: boolean} = {}

local function boundedNumber(value: any, fallback: number, minimum: number, maximum: number): number
	if typeof(value) ~= "number" or value ~= value then return fallback end
	return math.clamp(value, minimum, maximum)
end

local function attachMoving(instance: Instance)
	if not instance:IsA("BasePart") then return end
	local offset = instance:GetAttribute("TravelOffset")
	if typeof(offset) ~= "Vector3" or offset.Magnitude < 0.1 then
		warn("MYTHIC SUMMIT: MovingObstacle needs a non-zero Vector3 TravelOffset:", instance:GetFullName())
		return
	end
	instance.Anchored = true
	local duration = boundedNumber(instance:GetAttribute("TravelTime"), 4.5, 2, 20)
	local tween = TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		CFrame = instance.CFrame + offset,
	})
	tweens[instance] = tween
	tween:Play()
end

local function attachRotating(instance: Instance)
	if not instance:IsA("BasePart") then return end
	local axis = instance:GetAttribute("RotationAxis")
	if axis ~= "X" and axis ~= "Y" and axis ~= "Z" then axis = "Y" end
	local angle = math.rad(boundedNumber(instance:GetAttribute("RotationDegrees"), 180, 30, 180))
	local duration = boundedNumber(instance:GetAttribute("RotationTime"), 4, 2, 15)
	local rotation = if axis == "X" then CFrame.Angles(angle, 0, 0)
		elseif axis == "Z" then CFrame.Angles(0, 0, angle)
		else CFrame.Angles(0, angle, 0)
	instance.Anchored = true
	local tween = TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		CFrame = instance.CFrame * rotation,
	})
	tweens[instance] = tween
	tween:Play()
end

local function attachCollapsing(instance: Instance)
	if not instance:IsA("BasePart") then return end
	local originalColor = instance.Color
	local originalMaterial = instance.Material
	local originalTransparency = instance.Transparency
	local originalCanCollide = instance.CanCollide
	instance.Anchored = true
	local connection = instance.Touched:Connect(function(hit)
		if collapseBusy[instance] then return end
		local character = hit:FindFirstAncestorOfClass("Model")
		if not character or not Players:GetPlayerFromCharacter(character) then return end
		collapseBusy[instance] = true
		local warningColor = instance:GetAttribute("WarningColor")
		instance.Color = if typeof(warningColor) == "Color3" then warningColor else Color3.fromRGB(255, 174, 92)
		instance.Material = Enum.Material.Neon
		local warningTime = boundedNumber(instance:GetAttribute("CollapseDelay"), 1.25, 0.5, 4)
		local resetTime = boundedNumber(instance:GetAttribute("ResetDelay"), 4, 2, 12)
		task.delay(warningTime, function()
			if not instance.Parent then collapseBusy[instance] = nil; return end
			instance.CanCollide = false
			instance.Transparency = math.max(originalTransparency, 0.65)
			task.delay(resetTime, function()
				if instance.Parent then
					instance.CanCollide = originalCanCollide
					instance.Transparency = originalTransparency
					instance.Color = originalColor
					instance.Material = originalMaterial
				end
				collapseBusy[instance] = nil
			end)
		end)
	end)
	connections[instance] = {connection}
end

local function register(tag: string, instance: Instance)
	if tweens[instance] or connections[instance] then return end
	if tag == "MovingObstacle" then
		attachMoving(instance)
	elseif tag == "RotatingObstacle" then
		attachRotating(instance)
	else
		attachCollapsing(instance)
	end
end

local function unregister(instance: Instance)
	local tween = tweens[instance]
	if tween then tween:Cancel(); tweens[instance] = nil end
	local list = connections[instance]
	if list then
		for _, connection in list do connection:Disconnect() end
		connections[instance] = nil
	end
	collapseBusy[instance] = nil
end

function Service.Init()
	for _, tag in {"MovingObstacle", "RotatingObstacle", "CollapsingObstacle"} do
		for _, instance in CollectionService:GetTagged(tag) do register(tag, instance) end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance) register(tag, instance) end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(unregister)
	end
end

return Service
