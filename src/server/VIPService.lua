--!strict
-- VIP is cosmetic/social access only. Ownership is verified by MonetizationService.
-- Tag the entrance and destination BaseParts as documented in src/server/README.md.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(script.Parent.Config)
local MonetizationService = require(script.Parent.MonetizationService)

local Service = {}
local entranceConnections: {[Instance]: RBXScriptConnection} = {}
local characterConnections: {[Player]: RBXScriptConnection} = {}
local vipAttributeConnections: {[Player]: RBXScriptConnection} = {}

local function removeNameplate(character: Model)
	local head = character:FindFirstChild("Head")
	local old = head and head:FindFirstChild("MythicVIPNameplate")
	if old then old:Destroy() end
end

local function addNameplate(character: Model)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	if head:FindFirstChild("MythicVIPNameplate") then return end
	local gui = Instance.new("BillboardGui")
	gui.Name = "MythicVIPNameplate"
	gui.Size = UDim2.fromOffset(110, 30)
	gui.StudsOffset = Vector3.new(0, 2.7, 0)
	gui.MaxDistance = 100
	gui.AlwaysOnTop = false
	gui.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = "VIP"
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(238, 210, 130)
	label.TextStrokeTransparency = 0.35
	label.Parent = gui
end

local function updatePlayer(player: Player)
	local character = player.Character
	if not character then return end
	if MonetizationService.HasPass(player, "VIP") then
		addNameplate(character)
	else
		removeNameplate(character)
	end
end

local function setupPlayer(player: Player)
	local previous = characterConnections[player]
	if previous then previous:Disconnect() end
	characterConnections[player] = player.CharacterAdded:Connect(function(character)
		task.defer(function()
			if player.Parent == Players then updatePlayer(player) end
		end)
	end)
	local oldAttributeConnection = vipAttributeConnections[player]
	if oldAttributeConnection then oldAttributeConnection:Disconnect() end
	vipAttributeConnections[player] = player:GetAttributeChangedSignal("HasVIP"):Connect(function()
		updatePlayer(player)
	end)
	if player.Character then updatePlayer(player) end
end

local function registerEntrance(instance: Instance)
	if entranceConnections[instance] then return end
	if not instance:IsA("BasePart") then
		warn("VIPLoungeEntrance tag must be applied to a BasePart:", instance:GetFullName())
		return
	end
	local prompt = instance:FindFirstChildWhichIsA("ProximityPrompt")
	if not prompt then
		warn("VIPLoungeEntrance is missing a ProximityPrompt:", instance:GetFullName())
		return
	end
	entranceConnections[instance] = prompt.Triggered:Connect(function(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart")
			or (root.Position - instance.Position).Magnitude > math.max(0, prompt.MaxActivationDistance) + 4 then
			return
		end
		local ownershipDeadline = os.clock() + 10
		while player.Parent == Players and player:GetAttribute("HasVIP") == nil and os.clock() < ownershipDeadline do
			task.wait(0.1)
		end
		if player:GetAttribute("HasVIP") == nil then
			player:SetAttribute("VIPAccessNotice", "VIP ownership check is still unavailable. Please retry shortly.")
			return
		end
		if not MonetizationService.HasPass(player, "VIP") then
			local passId = Config.GamePasses.VIP
			if passId > 0 then
				MarketplaceService:PromptGamePassPurchase(player, passId)
			else
				player:SetAttribute("VIPAccessNotice", "VIP access is not configured yet.")
			end
			return
		end
		local destination: BasePart? = nil
		for _, candidate in CollectionService:GetTagged("VIPLoungeSpawn") do
			if candidate:IsA("BasePart") then destination = candidate; break end
		end
		if not destination then
			warn("MYTHIC SUMMIT: VIP access granted but no VIPLoungeSpawn BasePart is tagged")
			player:SetAttribute("VIPAccessNotice", "VIP Lounge is not ready yet.")
			return
		end
		if character and character.Parent == workspace then
			character:PivotTo(destination.CFrame + Vector3.new(0, 3, 0))
		end
	end)
end

function Service.Init()
	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do setupPlayer(player) end
	CollectionService:GetInstanceAddedSignal("VIPLoungeEntrance"):Connect(registerEntrance)
	CollectionService:GetInstanceRemovedSignal("VIPLoungeEntrance"):Connect(function(instance)
		local connection = entranceConnections[instance]
		if connection then connection:Disconnect() end
		entranceConnections[instance] = nil
	end)
	for _, instance in CollectionService:GetTagged("VIPLoungeEntrance") do registerEntrance(instance) end
	Players.PlayerRemoving:Connect(function(player)
		local connection = characterConnections[player]
		if connection then connection:Disconnect() end
		characterConnections[player] = nil
		local attributeConnection = vipAttributeConnections[player]
		if attributeConnection then attributeConnection:Disconnect() end
		vipAttributeConnections[player] = nil
	end)
end

return Service
