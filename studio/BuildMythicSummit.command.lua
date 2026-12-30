--!strict
-- MYTHIC SUMMIT: one-time Studio Command Bar world blockout generator.
-- HOW TO USE:
-- 1) Open the place in Roblox Studio.
-- 2) Open View > Command Bar.
-- 3) Paste this entire file into the Command Bar and press Enter.
-- 4) The script replaces ONLY Workspace.MYTHIC_SUMMIT_GENERATED.
-- This creates a playable greybox, not the final art pass. Review and playtest it.
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local ROOT_NAME = "MYTHIC_SUMMIT_GENERATED"
local oldRoot = Workspace:FindFirstChild(ROOT_NAME)
if oldRoot then
 oldRoot:Destroy()
end

local root = Instance.new("Folder")
root.Name = ROOT_NAME
root.Parent = Workspace

local function folder(name: string, parent: Instance): Folder
 local value = Instance.new("Folder")
 value.Name = name
 value.Parent = parent
 return value
end

local world = folder("World", root)
local routeFolder = folder("RouteAndCheckpoints", root)
local triggers = folder("StoryTriggers", root)
local signs = folder("ZoneSigns", root)
local decor = folder("Environment", root)

local palette = {
 Forest = Color3.fromRGB(65, 105, 75),
 Moss = Color3.fromRGB(104, 135, 83),
 Water = Color3.fromRGB(72, 170, 205),
 Azure = Color3.fromRGB(116, 205, 225),
 Ruin = Color3.fromRGB(130, 124, 112),
 Stone = Color3.fromRGB(93, 94, 91),
 Ice = Color3.fromRGB(160, 218, 235),
 Frost = Color3.fromRGB(205, 239, 245),
 Cloud = Color3.fromRGB(205, 218, 230),
 Sky = Color3.fromRGB(155, 190, 220),
 Celestial = Color3.fromRGB(190, 170, 235),
 Gold = Color3.fromRGB(245, 207, 125),
 Dark = Color3.fromRGB(35, 42, 48),
 White = Color3.fromRGB(242, 244, 239),
}

local function makePart(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, parent: Instance, shape: Enum.PartType?): BasePart
 local part = Instance.new("Part")
 part.Name = name
 part.Size = size
 part.CFrame = cf
 part.Color = color
 part.Material = material
 part.Anchored = true
 part.TopSurface = Enum.SurfaceType.Smooth
 part.BottomSurface = Enum.SurfaceType.Smooth
 part.CastShadow = true
 if shape then part.Shape = shape end
 part.Parent = parent
 return part
end

local function makePrompt(part: BasePart, actionText: string, objectText: string)
 local prompt = Instance.new("ProximityPrompt")
 prompt.ActionText = actionText
 prompt.ObjectText = objectText
 prompt.HoldDuration = 0.35
 prompt.MaxActivationDistance = 12
 prompt.RequiresLineOfSight = false
 prompt.Parent = part
 return prompt
end

local function makeSign(name: string, text: string, cf: CFrame, parent: Instance)
 local board = makePart(name, Vector3.new(26, 12, 1), cf, palette.Dark, Enum.Material.WoodPlanks, parent)
 local gui = Instance.new("SurfaceGui")
 gui.Name = "SignSurface"
 gui.Face = Enum.NormalId.Front
 gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
 gui.PixelsPerStud = 35
 gui.Parent = board
 local label = Instance.new("TextLabel")
 label.Name = "Title"
 label.Size = UDim2.fromScale(1, 1)
 label.BackgroundTransparency = 1
 label.Text = text
 label.TextColor3 = palette.White
 label.TextScaled = true
 label.Font = Enum.Font.GothamBold
 label.TextWrapped = true
 label.Parent = gui
 return board
end

local zoneNames = {
 "Whispering Forest",
 "Azure Falls",
 "Forgotten Ridge",
 "Frozen Reverie",
 "Heaven's Edge",
 "Celestial Summit",
}
local checkpointNames = {
 "Whispering Forest - Forest Trail",
 "Whispering Forest - Fallen Timber",
 "Whispering Forest - Forest Camp",
 "Azure Falls - River Stones",
 "Azure Falls - Hanging Bridge",
 "Azure Falls - Upper Falls",
 "Forgotten Ridge - Ruined Gate",
 "Forgotten Ridge - Pillar Run",
 "Forgotten Ridge - Broken Archive",
 "Frozen Reverie - Ice Cavern",
 "Frozen Reverie - Frozen Steps",
 "Frozen Reverie - Glacier Rest",
 "Heaven's Edge - Windward Ledge",
 "Heaven's Edge - Sky Bridges",
 "Heaven's Edge - Needle Ascent",
 "Heaven's Edge - Last Refuge",
 "Celestial Summit - Cloud Gate",
 "Celestial Summit - Eternal Echo",
}
local fragmentIds = {
 "whispering_forest",
 "azure_falls",
 "forgotten_ridge",
 "frozen_reverie",
 "heavens_edge",
 "celestial_summit",
}

-- The route has four checkpoints in Heaven's Edge and two in Celestial Summit.
-- Keep these ranges aligned with CheckpointService's 18 checkpoint definitions.
local zoneFirstCheckpoint = {1, 4, 7, 10, 13, 17}
local zoneLastCheckpoint = {3, 6, 9, 12, 16, 18}
local zoneFolders: {[number]: Folder} = {}
for zoneIndex, zoneName in zoneNames do
 zoneFolders[zoneIndex] = folder(string.format("%02d_%s", zoneIndex, zoneName), world)
end

local function getZoneIndex(checkpointId: number): number
 for zoneIndex = 1, #zoneLastCheckpoint do
  if checkpointId <= zoneLastCheckpoint[zoneIndex] then
   return zoneIndex
  end
 end
 return #zoneLastCheckpoint
end

local function routePoint(index: number): Vector3
 local step = index - 1
 return Vector3.new(step * 100, 20 + step * 17, math.sin(step * 0.62) * 95)
end

-- Mountain massing gives the route a physical context without creating one
-- enormous collision surface. These are intentionally low-poly greybox forms.
for i = 1, 8 do
 local x = 150 + (i - 1) * 215
 local y = -65 + (i - 1) * 35
 local z = math.sin(i * 0.8) * 115
 local rock = makePart("MountainMass_" .. i, Vector3.new(300, 220 + (i % 3) * 45, 330), CFrame.new(x, y, z), palette.Stone, Enum.Material.Rock, decor, Enum.PartType.Ball)
 rock.Transparency = 0.08
 rock.CanCollide = false
end

-- Base Camp.
local base = Vector3.new(-105, 20, 0)
makePart("BaseCampGround", Vector3.new(100, 5, 100), CFrame.new(base), palette.Forest, Enum.Material.Grass, world)
local spawn = Instance.new("SpawnLocation")
spawn.Name = "MythicSummitSpawn"
spawn.Size = Vector3.new(12, 1, 12)
spawn.CFrame = CFrame.new(base + Vector3.new(0, 3, 0))
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Color = palette.Gold
spawn.Material = Enum.Material.Neon
spawn.Parent = world
makeSign("BaseCampSign", "MYTHIC SUMMIT\nBEYOND THE SUMMIT", CFrame.new(base + Vector3.new(0, 12, -36)), signs)
local donorBoard = makeSign("DonorHallOfFameBoard", "DONOR HALL OF FAME\nTOP 3 SUPPORTERS", CFrame.new(base + Vector3.new(0, 12, 44)), signs)
CollectionService:AddTag(donorBoard, "DonorHallOfFame")
local summitBoard = makePart("TopSummitsBoard", Vector3.new(26, 14, 1), CFrame.new(base + Vector3.new(-35, 12, 44)), palette.Dark, Enum.Material.WoodPlanks, signs)
CollectionService:AddTag(summitBoard, "TopSummitsBoard")
makePart("CampfireStone", Vector3.new(12, 2, 12), CFrame.new(base + Vector3.new(30, 1, 12)), palette.Stone, Enum.Material.Rock, decor, Enum.PartType.Cylinder)
local fire = makePart("CampfireGlow", Vector3.new(4, 4, 4), CFrame.new(base + Vector3.new(30, 4, 12)), palette.Gold, Enum.Material.Neon, decor, Enum.PartType.Ball)
fire.CanCollide = false
local light = Instance.new("PointLight")
light.Color = palette.Gold
light.Brightness = 1.5
light.Range = 18
light.Parent = fire

-- A simple trail links Base Camp to the first checkpoint.
local previous = base
local first = routePoint(1)
for n = 1, 4 do
 local t = n / 5
 local p = previous:Lerp(first, t)
 makePart("BaseTrailStone_" .. n, Vector3.new(18, 2, 18), CFrame.new(p), palette.Moss, Enum.Material.Ground, routeFolder)
end

local checkpointParts: {[number]: BasePart} = {}
local points: {[number]: Vector3} = {}
for checkpointId = 1, 18 do
 local point = routePoint(checkpointId)
 points[checkpointId] = point
 local zoneIndex = getZoneIndex(checkpointId)
 local zoneFolder = zoneFolders[zoneIndex]
 local platformColor = if zoneIndex == 1 then palette.Moss
  elseif zoneIndex == 2 then palette.Azure
  elseif zoneIndex == 3 then palette.Ruin
  elseif zoneIndex == 4 then palette.Ice
  elseif zoneIndex == 5 then palette.Cloud
  else palette.Celestial
 local platformMaterial = if zoneIndex == 1 then Enum.Material.Grass
  elseif zoneIndex == 2 then Enum.Material.Slate
  elseif zoneIndex == 3 then Enum.Material.Rock
  elseif zoneIndex == 4 then Enum.Material.Ice
  elseif zoneIndex == 5 then Enum.Material.SmoothPlastic
  else Enum.Material.Neon

 local landing = makePart("CheckpointLanding_" .. checkpointId, Vector3.new(34, 4, 34), CFrame.new(point), platformColor, platformMaterial, zoneFolder)
 landing:SetAttribute("ZoneName", zoneNames[zoneIndex])

 local pad = makePart(string.format("Checkpoint_%02d", checkpointId), Vector3.new(12, 1, 12), CFrame.new(point + Vector3.new(0, 2.6, 0)), palette.Gold, Enum.Material.Neon, routeFolder)
 pad:SetAttribute("CheckpointId", checkpointId)
 pad:SetAttribute("CheckpointName", checkpointNames[checkpointId])
 CollectionService:AddTag(pad, "Checkpoint")
 checkpointParts[checkpointId] = pad

 if checkpointId % 3 == 1 then
  makeSign("ZoneSign_" .. zoneIndex, zoneNames[zoneIndex], CFrame.new(point + Vector3.new(0, 12, -24)), signs)
 end
end

-- Fair-but-unusual route obstacles. Every gap has broad, visible landing surfaces.
for checkpointId = 1, 18 do
 local startPoint = if checkpointId == 1 then base else points[checkpointId - 1]
 local endPoint = points[checkpointId]
 local zoneIndex = getZoneIndex(checkpointId)
 local obstacleFolder = folder(string.format("Segment_%02d", checkpointId), routeFolder)
 local direction = (endPoint - startPoint).Unit
 local side = Vector3.new(-direction.Z, 0, direction.X)
 for n = 1, 5 do
  local t = n / 6
  local lateral = if n % 2 == 0 then 13 else -13
  local height = if n == 3 then 5 else 0
  local p = startPoint:Lerp(endPoint, t) + side * lateral + Vector3.new(0, height, 0)
  local color = if zoneIndex == 1 then palette.Moss
   elseif zoneIndex == 2 then palette.Azure
   elseif zoneIndex == 3 then palette.Ruin
   elseif zoneIndex == 4 then palette.Ice
   elseif zoneIndex == 5 then palette.Cloud
   else palette.Celestial
  local material = if zoneIndex == 1 then Enum.Material.Wood
   elseif zoneIndex == 2 then Enum.Material.Slate
   elseif zoneIndex == 3 then Enum.Material.Rock
   elseif zoneIndex == 4 then Enum.Material.Ice
   elseif zoneIndex == 5 then Enum.Material.SmoothPlastic
   else Enum.Material.Neon
  local width = if zoneIndex == 5 then 13 else 17
  local stone = makePart("FairLanding_" .. n, Vector3.new(width, 2, 17), CFrame.new(p), color, material, obstacleFolder)
  stone:SetAttribute("ObstacleZone", zoneNames[zoneIndex])
  if n == 3 and zoneIndex == 2 then
   stone:SetAttribute("TravelOffset", Vector3.new(0, 0, 14))
   stone:SetAttribute("TravelTime", 5)
   CollectionService:AddTag(stone, "MovingObstacle")
  elseif n == 3 and zoneIndex == 3 then
   stone:SetAttribute("CollapseDelay", 1.35)
   stone:SetAttribute("ResetDelay", 4.5)
   CollectionService:AddTag(stone, "CollapsingObstacle")
  elseif n == 3 and zoneIndex == 5 then
   stone:SetAttribute("TravelOffset", Vector3.new(0, 0, 12))
   stone:SetAttribute("TravelTime", 5.5)
   CollectionService:AddTag(stone, "MovingObstacle")
  end
 end

 local mid = startPoint:Lerp(endPoint, 0.5)
 if zoneIndex == 1 then
  -- Fallen timber: a broad rotating balance log across the route.
  local log = makePart("WhisperingRoot", Vector3.new(28, 5, 5), CFrame.new(mid + Vector3.new(0, 4, 0)) * CFrame.Angles(0, math.rad(90), math.rad(12)), palette.Forest, Enum.Material.Wood, obstacleFolder, Enum.PartType.Cylinder)
  log.CanCollide = true
  log:SetAttribute("RotationAxis", "Z")
  log:SetAttribute("RotationDegrees", 90)
  log:SetAttribute("RotationTime", 6)
  CollectionService:AddTag(log, "RotatingObstacle")
 elseif zoneIndex == 2 then
  -- Waterfall basin is visual only; stepping stones remain the playable route.
  local water = makePart("AzurePool", Vector3.new(90, 1, 60), CFrame.new(mid - Vector3.new(0, 13, 0)), palette.Water, Enum.Material.Glass, obstacleFolder)
  water.Transparency = 0.45
  water.CanCollide = false
  for n = 1, 3 do
   makePart("FallingWaterVeil_" .. n, Vector3.new(2, 34, 34), CFrame.new(mid + side * (30 + n * 5) + Vector3.new(0, 2, 0)), palette.Azure, Enum.Material.Glass, obstacleFolder).Transparency = 0.55
  end
 elseif zoneIndex == 3 then
  -- Broken archive pillars flank the path; they do not block the route.
  for n = 1, 3 do
   local pillar = makePart("ArchivePillar_" .. n, Vector3.new(8, 22 + n * 3, 8), CFrame.new(mid + side * (25 + n * 5) + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad((n - 2) * 8)), palette.Ruin, Enum.Material.Rock, obstacleFolder)
   pillar.CanCollide = true
  end
 elseif zoneIndex == 4 then
  -- A slow pendulum crosses the visible lane; the player can time a safe passage.
  local pendulum = makePart("FrostedPendulum", Vector3.new(3, 3, 30), CFrame.new(mid + Vector3.new(0, 12, 0)), palette.Ice, Enum.Material.Ice, obstacleFolder)
  pendulum:SetAttribute("RotationAxis", "Y")
  pendulum:SetAttribute("RotationDegrees", 65)
  pendulum:SetAttribute("RotationTime", 4.5)
  CollectionService:AddTag(pendulum, "RotatingObstacle")
  -- Crystal fins are decorative lane markers, leaving the center route clear.
  for n = 1, 4 do
   local fin = makePart("FrostCrystal_" .. n, Vector3.new(4, 18 + n * 2, 4), CFrame.new(mid + side * (24 + n * 4) + Vector3.new(0, 5, 0)), palette.Frost, Enum.Material.Glass, obstacleFolder)
   fin.Transparency = 0.2
   fin.CanCollide = false
  end
 elseif zoneIndex == 5 then
  -- Suspended ribbons mark the route edges; the central platforms remain wide.
  for n = 1, 2 do
   local ribbon = makePart("CloudRibbon_" .. n, Vector3.new(3, 2, 42), CFrame.new(mid + side * (28 * n) + Vector3.new(0, 8, 0)), palette.Sky, Enum.Material.Fabric, obstacleFolder)
   ribbon.CanCollide = false
  end
 else
  -- Celestial rings frame the final approach without becoming collision traps.
  local ring = makePart("CelestialFrame", Vector3.new(3, 24, 24), CFrame.new(mid + Vector3.new(0, 11, 24)), palette.Gold, Enum.Material.Neon, obstacleFolder, Enum.PartType.Cylinder)
  ring.CanCollide = false
  local orbitBridge = makePart("OrbitingFragmentBridge", Vector3.new(4, 2, 26), CFrame.new(mid + Vector3.new(0, 8, -18)), palette.Celestial, Enum.Material.Neon, obstacleFolder)
  orbitBridge:SetAttribute("RotationAxis", "Y")
  orbitBridge:SetAttribute("RotationDegrees", 55)
  orbitBridge:SetAttribute("RotationTime", 6)
  CollectionService:AddTag(orbitBridge, "RotatingObstacle")
 end
end

-- Lightweight landmark dressing: recognizable silhouettes without dense meshes or particles.
local landmarkFolder = folder("ZoneLandmarks", world)
for zoneIndex = 1, 6 do
 local firstId = zoneFirstCheckpoint[zoneIndex]
 local lastId = zoneLastCheckpoint[zoneIndex]
 local center = (points[firstId] + points[lastId]) / 2
 local zoneDecor = folder(zoneNames[zoneIndex]:gsub("%W", "") .. "Landmarks", landmarkFolder)
 if zoneIndex == 1 then
  for n = 1, 4 do
   local offset = Vector3.new((n % 2 == 0 and 1 or -1) * (34 + n * 3), 0, (n - 2.5) * 22)
   local trunk = makePart("AncientTreeTrunk_" .. n, Vector3.new(5, 25, 5), CFrame.new(center + offset + Vector3.new(0, 12, 0)) * CFrame.Angles(0, 0, math.rad(90)), palette.Forest, Enum.Material.Wood, zoneDecor, Enum.PartType.Cylinder)
   trunk.CanCollide = false
   local crown = makePart("MossCanopy_" .. n, Vector3.new(23, 19, 23), CFrame.new(center + offset + Vector3.new(0, 28, 0)), palette.Moss, Enum.Material.Grass, zoneDecor, Enum.PartType.Ball)
   crown.CanCollide = false
  end
 elseif zoneIndex == 2 then
  for n = 1, 3 do
   local cliff = makePart("AzureCliffFace_" .. n, Vector3.new(26, 44 + n * 5, 18), CFrame.new(center + Vector3.new(-42 + n * 38, 10, 48)), palette.Water, Enum.Material.Slate, zoneDecor)
   cliff.CanCollide = false
   local mist = makePart("FallsMist_" .. n, Vector3.new(22, 10, 22), CFrame.new(center + Vector3.new(-42 + n * 38, 3, 30)), palette.Azure, Enum.Material.Glass, zoneDecor, Enum.PartType.Ball)
   mist.Transparency = 0.55
   mist.CanCollide = false
  end
 elseif zoneIndex == 3 then
  for n = 1, 3 do
   local pillar = makePart("ForgottenMonument_" .. n, Vector3.new(7, 30 + n * 4, 7), CFrame.new(center + Vector3.new(-42 + n * 42, 15, 42)), palette.Ruin, Enum.Material.Rock, zoneDecor)
   pillar.CanCollide = false
   local cap = makePart("RuinCapstone_" .. n, Vector3.new(13, 4, 13), CFrame.new(center + Vector3.new(-42 + n * 42, 33 + n * 4, 42)), palette.Stone, Enum.Material.Slate, zoneDecor)
   cap.CanCollide = false
  end
 elseif zoneIndex == 4 then
  for n = 1, 5 do
   local crystal = makePart("GlacierCrystal_" .. n, Vector3.new(6 + n, 22 + (n % 3) * 8, 6 + n), CFrame.new(center + Vector3.new((n - 3) * 18, 12, 42 + (n % 2) * 10)) * CFrame.Angles(0, 0, math.rad((n % 2 == 0 and 1 or -1) * 12)), palette.Frost, Enum.Material.Glass, zoneDecor, Enum.PartType.Wedge)
   crystal.Transparency = 0.18
   crystal.CanCollide = false
  end
 elseif zoneIndex == 5 then
  for n = 1, 4 do
   local cloud = makePart("HeavensCloudBank_" .. n, Vector3.new(30, 12, 24), CFrame.new(center + Vector3.new((n - 2.5) * 32, -5 + (n % 2) * 8, 48)), palette.Cloud, Enum.Material.SmoothPlastic, zoneDecor, Enum.PartType.Ball)
   cloud.Transparency = 0.18
   cloud.CanCollide = false
  end
 else
  for n = 1, 5 do
   local star = makePart("CelestialMemoryLight_" .. n, Vector3.new(3, 3, 3), CFrame.new(center + Vector3.new((n - 3) * 22, 18 + (n % 2) * 9, 42)), palette.Gold, Enum.Material.Neon, zoneDecor, Enum.PartType.Ball)
   star.CanCollide = false
   local glow = Instance.new("PointLight")
   glow.Color = palette.Gold
   glow.Brightness = 0.45
   glow.Range = 10
   glow.Parent = star
  end
 end
end

-- Aura-zone volumes and one optional Memory Fragment per region.
for zoneIndex = 1, 6 do
 local firstId = zoneFirstCheckpoint[zoneIndex]
 local lastId = zoneLastCheckpoint[zoneIndex]
 local center = (points[firstId] + points[lastId]) / 2
 local zoneWidth = if zoneIndex == 5 then 340 else 205 -- Heaven's Edge spans four checkpoints.
 local volume = makePart("AuraZone_" .. zoneIndex, Vector3.new(zoneWidth, 110, 260), CFrame.new(center + Vector3.new(0, 25, 0)), palette.White, Enum.Material.ForceField, triggers)
 volume.Transparency = 1
 volume.CanCollide = false
 volume.CanTouch = true
 volume.CanQuery = false
 volume:SetAttribute("ZoneName", zoneNames[zoneIndex])
 CollectionService:AddTag(volume, "AuraZone")

 local fragmentPoint = points[firstId + 1] + Vector3.new(14, 4, 13)
 local fragment = makePart("MemoryFragment_" .. fragmentIds[zoneIndex], Vector3.new(5, 5, 5), CFrame.new(fragmentPoint), palette.Azure, Enum.Material.Neon, triggers, Enum.PartType.Ball)
 fragment.CanCollide = false
 fragment:SetAttribute("FragmentId", fragmentIds[zoneIndex])
 CollectionService:AddTag(fragment, "MemoryFragment")
 makePrompt(fragment, "Remember", "Memory Fragment")
 local glow = Instance.new("PointLight")
 glow.Color = palette.Azure
 glow.Brightness = 1.1
 glow.Range = 12
 glow.Parent = fragment
end

-- Summit arrival, finish trigger, and the two-seat Waiting Place.
local summitPoint = points[18]
local summitPlatform = makePart("CelestialSummitPlatform", Vector3.new(90, 6, 90), CFrame.new(summitPoint + Vector3.new(0, 4, 0)), palette.Celestial, Enum.Material.Slate, world)
local finish = makePart("SummitFinish", Vector3.new(22, 2, 22), CFrame.new(summitPoint + Vector3.new(24, 8, 0)), palette.Gold, Enum.Material.Neon, triggers)
CollectionService:AddTag(finish, "SummitFinish")
makeSign("SummitArrivalSign", "BEYOND THE SUMMIT\nYOU MADE IT.", CFrame.new(summitPoint + Vector3.new(0, 22, -35)), signs)

local waitingPlace = folder("TheWaitingPlace", world)
local benchBase = summitPoint + Vector3.new(0, 9, 25)
makePart("BenchSeat", Vector3.new(18, 2, 4), CFrame.new(benchBase), palette.Dark, Enum.Material.WoodPlanks, waitingPlace)
makePart("BenchBack", Vector3.new(18, 7, 2), CFrame.new(benchBase + Vector3.new(0, 4, -2)), palette.Dark, Enum.Material.WoodPlanks, waitingPlace)
for _, xOffset in {-7, 7} do
 makePart("BenchLeg_" .. tostring(xOffset), Vector3.new(2, 7, 3), CFrame.new(benchBase + Vector3.new(xOffset, -3, 0)), palette.Dark, Enum.Material.Wood, waitingPlace)
end
local lantern = makePart("WaitingLantern", Vector3.new(3, 5, 3), CFrame.new(benchBase + Vector3.new(-14, 4, 0)), palette.Gold, Enum.Material.Glass, waitingPlace)
local lanternLight = Instance.new("PointLight")
lanternLight.Color = palette.Gold
lanternLight.Brightness = 1.3
lanternLight.Range = 20
lanternLight.Parent = lantern
local epilogue = makePart("LonelySoulEpiloguePrompt", Vector3.new(5, 5, 5), CFrame.new(benchBase + Vector3.new(14, 3, 0)), palette.Azure, Enum.Material.Neon, triggers, Enum.PartType.Ball)
epilogue.Transparency = 0.2
epilogue.CanCollide = false
CollectionService:AddTag(epilogue, "LonelySoulEpilogue")
makePrompt(epilogue, "Reflect", "The Waiting Place")
makeSign("WaitingPlaceInscription", "I KEPT YOUR PLACE.", CFrame.new(benchBase + Vector3.new(0, 11, -13)) * CFrame.Angles(0, math.rad(180), 0), signs)

-- Final creator echo silhouette is intentionally symbolic, not a horror NPC.
local echo = folder("CreatorsEchoSilhouette", world)
local echoPosition = summitPoint + Vector3.new(-28, 10, 18)
local torso = makePart("Cloak", Vector3.new(5, 9, 3), CFrame.new(echoPosition), palette.Dark, Enum.Material.SmoothPlastic, echo)
local head = makePart("Hood", Vector3.new(4, 4, 4), CFrame.new(echoPosition + Vector3.new(0, 6, 0)), palette.Dark, Enum.Material.SmoothPlastic, echo, Enum.PartType.Ball)
local eyes = makePart("QuietBlueEyes", Vector3.new(1.8, 0.35, 0.35), CFrame.new(echoPosition + Vector3.new(0, 6, -1.95)), palette.Azure, Enum.Material.Neon, echo)
eyes.CanCollide = false
local eyeLight = Instance.new("PointLight")
eyeLight.Color = palette.Azure
eyeLight.Brightness = 0.45
eyeLight.Range = 8
eyeLight.Parent = eyes
makePart("LanternHandle", Vector3.new(1, 7, 1), CFrame.new(echoPosition + Vector3.new(5, 0, 0)), palette.Dark, Enum.Material.Metal, echo)

-- A simple readable route marker at the first camp.
makeSign("TrailGuide", "18 CHECKPOINTS\n6 MOUNTAIN ZONES\nTAKE YOUR TIME.", CFrame.new(base + Vector3.new(0, 10, 38)) * CFrame.Angles(0, math.rad(180), 0), signs)

print("MYTHIC SUMMIT blockout generated. Check Workspace." .. ROOT_NAME .. " and run a full playtest.")
print("This is a greybox foundation: refine terrain, lighting, animation, audio, NPC avatars, and mobile collision in Studio.")
