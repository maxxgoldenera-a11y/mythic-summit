--!strict
-- Physical Aura Sanctuary entry point. Ownership/equip decisions remain in AuraService.
-- Tag a BasePart with AuraSanctuary and add a ProximityPrompt.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Session = require(script.Parent.ProfileSessionCoordinator)
local Service = {}
local connections: {[Instance]: RBXScriptConnection} = {}
local openRemote: RemoteEvent

local function register(instance: Instance)
	if connections[instance] then return end
	if not instance:IsA("BasePart") then
		warn("AuraSanctuary tag must be applied to a BasePart:", instance:GetFullName())
		return
	end
	local prompt = instance:FindFirstChildWhichIsA("ProximityPrompt")
	if not prompt then
		warn("AuraSanctuary is missing a ProximityPrompt:", instance:GetFullName())
		return
	end
	connections[instance] = prompt.Triggered:Connect(function(player)
		if not Session.IsReady(player) or player:GetAttribute("AuraDataUnavailable") ~= false then
			player:SetAttribute("AuraSanctuaryNotice", "Aura collection is still loading. Please retry.")
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart")
			or (root.Position - instance.Position).Magnitude > math.max(0, prompt.MaxActivationDistance) + 4 then
			return
		end
		openRemote:FireClient(player)
	end)
end

function Service.Init()
	local folder = ReplicatedStorage:WaitForChild("AuraRemotes")
	openRemote = folder:FindFirstChild("OpenSanctuary") or Instance.new("RemoteEvent")
	openRemote.Name = "OpenSanctuary"
	openRemote.Parent = folder
	for _, instance in CollectionService:GetTagged("AuraSanctuary") do register(instance) end
	CollectionService:GetInstanceAddedSignal("AuraSanctuary"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("AuraSanctuary"):Connect(function(instance)
		local connection = connections[instance]
		if connection then connection:Disconnect() end
		connections[instance] = nil
	end)
end

return Service
