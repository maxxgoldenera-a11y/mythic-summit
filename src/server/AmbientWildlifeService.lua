--!strict
-- Server-authoritative ambient wildlife wandering. Animals are scenery only:
-- no feeding, capture, inventory, quest, or reward interactions are exposed.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local Workspace = game:GetService("Workspace")

local Service = {}
local active: {[Instance]: boolean} = {}

local function bounded(value: any, fallback: number, minimum: number, maximum: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then return fallback end
	return math.clamp(value, minimum, maximum)
end

local function weatherAttribute(zone: string): string
	return "MythicWeather_" .. string.gsub(zone, "%W", "")
end

local function nearestPlayerDistance(position: Vector3): number
	local nearest = math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			nearest = math.min(nearest, (root.Position - position).Magnitude)
		end
	end
	return nearest
end

local function shouldBeActive(model: Model): boolean
	local clock = Lighting.ClockTime
	if model:GetAttribute("ActiveAtNight") == true and not (clock >= 18 or clock <= 6) then
		return false
	end
	if model:GetAttribute("ActiveInDay") == true and (clock < 6 or clock >= 18) then
		return false
	end
	local requiredWeather = model:GetAttribute("RequiredWeather")
	local zone = model:GetAttribute("ZoneName")
	if typeof(requiredWeather) == "string" and typeof(zone) == "string" then
		local current = Workspace:GetAttribute(weatherAttribute(zone))
		if current ~= requiredWeather then return false end
	end
	return true
end

local function runAnimal(instance: Instance)
	if not instance:IsA("Model") or active[instance] then return end
	local humanoid = instance:FindFirstChildOfClass("Humanoid")
	local root = instance:FindFirstChild("HumanoidRootPart") or instance.PrimaryPart
	if not humanoid or not root or not root:IsA("BasePart") then
		warn("MYTHIC SUMMIT: AmbientWildlife model needs a Humanoid and root part:", instance:GetFullName())
		return
	end
	active[instance] = true
	task.spawn(function()
		local origin = root.Position
		local radius = bounded(instance:GetAttribute("WanderRadius"), 24, 8, 60)
		local speed = bounded(instance:GetAttribute("WanderSpeed"), 6, 3, 12)
		humanoid.WalkSpeed = speed
		while active[instance] and instance.Parent do
			if not shouldBeActive(instance) or nearestPlayerDistance(root.Position) <= 12 then
				humanoid:MoveTo(root.Position)
				task.wait(2)
			else
				local angle = math.random() * math.pi * 2
				local distance = math.random(6, math.floor(radius))
				local destination = origin + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
				local path: Path? = nil
				local ok = pcall(function()
					local computedPath = PathfindingService:CreatePath({AgentRadius=2, AgentHeight=5, AgentCanJump=true})
					computedPath:ComputeAsync(root.Position, destination)
					path = computedPath
				end)
				if ok and path and path.Status == Enum.PathStatus.Success then
					for _, waypoint in (path :: Path):GetWaypoints() do
						if not active[instance] or not instance.Parent or nearestPlayerDistance(root.Position) <= 12 then break end
						if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
						humanoid:MoveTo(waypoint.Position)
						local reached = humanoid.MoveToFinished:Wait()
						if not reached then break end
					end
				else
					humanoid:MoveTo(destination)
					task.wait(2)
				end
				task.wait(math.random(2, 5))
			end
		end
		active[instance] = nil
	end)
end

function Service.Init()
	for _, instance in CollectionService:GetTagged("AmbientWildlife") do runAnimal(instance) end
	CollectionService:GetInstanceAddedSignal("AmbientWildlife"):Connect(runAnimal)
	CollectionService:GetInstanceRemovedSignal("AmbientWildlife"):Connect(function(instance)
		active[instance] = nil
	end)
end

return Service
