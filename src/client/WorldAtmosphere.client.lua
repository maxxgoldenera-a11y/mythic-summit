--!strict
-- Client-only presentation for weather, foliage wind, and audio controls.
-- Studio must provide tagged non-collidable foliage parts and WeatherEmitter
-- ParticleEmitters with approved textures. This script never changes obstacle physics.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local weatherColor = Lighting:FindFirstChild("MythicWeatherColor") :: ColorCorrectionEffect?
if not weatherColor then
	weatherColor = Instance.new("ColorCorrectionEffect")
	weatherColor.Name = "MythicWeatherColor"
	weatherColor.Saturation = 0
	weatherColor.Contrast = 0
	weatherColor.Parent = Lighting
end

local soundGroups = {}
for _, name in {"BackgroundMusic", "AmbientSound", "SoundEffects", "CharacterVoice"} do
	local group = SoundService:FindFirstChild("Mythic" .. name) :: SoundGroup?
	if not group then
		group = Instance.new("SoundGroup")
		group.Name = "Mythic" .. name
		group.Volume = 1
		group.Parent = SoundService
	end
	soundGroups[name] = group
end

local audioQuality = "High"
local audioSettingsRemotes = ReplicatedStorage:WaitForChild("MythicAudioSettingsRemotes")
local getAudioSettings = audioSettingsRemotes:WaitForChild("Get") :: RemoteFunction
local saveAudioSettings = audioSettingsRemotes:WaitForChild("Save") :: RemoteFunction
local settingsOk, savedSettings = pcall(function() return getAudioSettings:InvokeServer() end)
if settingsOk and typeof(savedSettings) == "table" then
	for _, key in {"BackgroundMusic", "AmbientSound", "SoundEffects", "CharacterVoice"} do
		local value = savedSettings[key]
		if typeof(value) == "number" then soundGroups[key].Volume = math.clamp(value, 0, 1) end
	end
	if savedSettings.Quality == "Low" or savedSettings.Quality == "Medium" or savedSettings.Quality == "High" then
		audioQuality = savedSettings.Quality
	end
end
player:SetAttribute("MythicAudioQuality", audioQuality)

local function weatherAttribute(zone: string): string
	return "MythicWeather_" .. string.gsub(zone, "%W", "")
end

local weatherAtmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
if not weatherAtmosphere then
	weatherAtmosphere = Instance.new("Atmosphere")
	weatherAtmosphere.Name = "MythicWeatherAtmosphere"
	weatherAtmosphere.Parent = Lighting
end
local baseAtmosphere = {
	Density=weatherAtmosphere.Density,
	Haze=weatherAtmosphere.Haze,
	Glare=weatherAtmosphere.Glare,
	Color=weatherAtmosphere.Color,
	Decay=weatherAtmosphere.Decay,
}
local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
local baseClouds = if clouds then {Cover=clouds.Cover, Density=clouds.Density} else nil
local weatherTween: Tween? = nil
local atmosphereTween: Tween? = nil
local cloudTween: Tween? = nil
local function updateWeather()
	local zone = player:GetAttribute("CurrentMountainZone")
	if typeof(zone) ~= "string" or zone == "" then zone = "Base Camp" end
	local weather = Workspace:GetAttribute(weatherAttribute(zone))
	if typeof(weather) ~= "string" then weather = "Clear" end

	local targetSaturation = 0
	local targetContrast = 0
	local density = baseAtmosphere.Density
	local haze = baseAtmosphere.Haze
	local glare = baseAtmosphere.Glare
	local atmosphereColor = baseAtmosphere.Color
	local cloudCover = if baseClouds then baseClouds.Cover else 0
	local cloudDensity = if baseClouds then baseClouds.Density else 0
	if weather == "Fog" then
		targetSaturation = -0.12; targetContrast = -0.05
		density = math.clamp(density + 0.42, 0, 1); haze += 2
		cloudCover = math.max(cloudCover, 0.55)
	elseif weather == "Mist" or weather == "WaterMist" then
		targetSaturation = -0.12; targetContrast = -0.05
		density = math.clamp(density + 0.18, 0, 1); haze += 1.1
	elseif weather == "LuminousMist" then
		targetSaturation = 0.04; targetContrast = -0.04
		density = math.clamp(density + 0.16, 0, 1); haze += 1.4
		glare = math.max(glare, 0.12)
		atmosphereColor = Color3.fromRGB(205, 225, 255)
	elseif weather == "Rain" or weather == "Drizzle" then
		targetSaturation = -0.2; targetContrast = 0.04
		density = math.clamp(density + 0.08, 0, 1); haze += 0.6
		cloudCover = math.max(cloudCover, 0.75); cloudDensity = math.max(cloudDensity, 0.65)
	elseif weather == "Snow" or weather == "Blizzard" then
		targetSaturation = -0.08; targetContrast = 0.02
		density = math.clamp(density + 0.12, 0, 1); haze += 0.9
		cloudCover = math.max(cloudCover, 0.8); cloudDensity = math.max(cloudDensity, 0.7)
	elseif weather == "Cloudy" or weather == "Clouds" then
		cloudCover = math.max(cloudCover, 0.82); cloudDensity = math.max(cloudDensity, 0.7)
	elseif weather == "Wind" then
		cloudCover = math.max(cloudCover, 0.48)
	end
	local transitionSeconds = tonumber(Workspace:GetAttribute("MythicWeatherTransitionSeconds")) or 60
	local transition = TweenInfo.new(math.clamp(transitionSeconds, 5, 300), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	if weatherTween then weatherTween:Cancel() end
	weatherTween = TweenService:Create(weatherColor, transition, {Saturation=targetSaturation, Contrast=targetContrast})
	weatherTween:Play()
	if atmosphereTween then atmosphereTween:Cancel() end
	atmosphereTween = TweenService:Create(weatherAtmosphere, transition, {
		Density=density, Haze=haze, Glare=glare, Color=atmosphereColor,
	})
	atmosphereTween:Play()
	if clouds and baseClouds then
		if cloudTween then cloudTween:Cancel() end
		cloudTween = TweenService:Create(clouds, transition, {Cover=cloudCover, Density=cloudDensity})
		cloudTween:Play()
	end

	for _, instance in CollectionService:GetTagged("WeatherEmitter") do
		if instance:IsA("ParticleEmitter") then
			local kind = instance:GetAttribute("WeatherKind")
			local enabled = kind == weather
				or (kind == "Rain" and (weather == "Rain" or weather == "Drizzle"))
				or (kind == "Snow" and (weather == "Snow" or weather == "Blizzard"))
				or (kind == "Mist" and (weather == "Mist" or weather == "Fog" or weather == "WaterMist" or weather == "LuminousMist"))
			local baseRate = tonumber(instance:GetAttribute("MythicBaseRate"))
			if not baseRate then
				baseRate = tonumber(instance:GetAttribute("BaseRate")) or instance.Rate
				instance:SetAttribute("MythicBaseRate", baseRate)
			end
			local targetRate = if enabled then baseRate else 0
			TweenService:Create(instance, TweenInfo.new(math.clamp(transitionSeconds, 5, 300)), {Rate = targetRate}):Play()
			instance.Enabled = true
		end
	end
end



local function updateWindParticles()
	local strength = tonumber(Workspace:GetAttribute("MythicWindStrength")) or 0
	local direction = Workspace:GetAttribute("MythicWindDirection")
	local wind = if typeof(direction) == "Vector3" then direction else Vector3.new(1, 0, 0)
	for _, instance in CollectionService:GetTagged("WeatherEmitter") do
		if instance:IsA("ParticleEmitter") then
			local base = instance:GetAttribute("MythicBaseAcceleration")
			if typeof(base) ~= "Vector3" then
				base = instance.Acceleration
				instance:SetAttribute("MythicBaseAcceleration", base)
			end
			instance.Acceleration = base + wind * (strength * 10)
		end
	end
end

local function currentZone(): string
	local zone = player:GetAttribute("CurrentMountainZone")
	return if typeof(zone) == "string" and zone ~= "" then zone else "Base Camp"
end

local function currentWeather(zone: string): string
	local weather = Workspace:GetAttribute(weatherAttribute(zone))
	return if typeof(weather) == "string" then weather else "Clear"
end

local soundTweenTokens: {[Sound]: number} = {}
local audioTargets: {[Sound]: number} = {}
local function updateZoneAudio()
	local zone = currentZone()
	local weather = currentWeather(zone)
	local hour = Lighting.ClockTime
	local cue = player:GetAttribute("MythicAudioCue")
	for _, instance in CollectionService:GetTagged("MythicAudio") do
		if not instance:IsA("Sound") then continue end
		local sound = instance
		local soundZone = sound:GetAttribute("ZoneName")
		local soundWeather = sound:GetAttribute("WeatherKind")
		local timeOfDay = sound:GetAttribute("TimeOfDay")
		local cueName = sound:GetAttribute("CueName")
		local kind = sound:GetAttribute("AudioKind")
		local weatherMatches = soundWeather == nil or soundWeather == weather
			or (soundWeather == "Rain" and (weather == "Rain" or weather == "Drizzle"))
			or (soundWeather == "Snow" and (weather == "Snow" or weather == "Blizzard"))
			or (soundWeather == "Mist" and (weather == "Mist" or weather == "Fog" or weather == "WaterMist" or weather == "LuminousMist"))
		local timeMatches = timeOfDay == nil
			or (timeOfDay == "Night" and (hour >= 18 or hour <= 6))
			or (timeOfDay == "Day" and hour > 6 and hour < 18)
		local cueMatches = cueName == nil or cueName == cue
			or (cueName == "CampGuitar" and zone == "Base Camp" and (tonumber(Workspace:GetAttribute("MythicCampGuitarUntil")) or 0) > os.time())
		local matches = (soundZone == nil or soundZone == zone or soundZone == "*") and weatherMatches and timeMatches and cueMatches
		local group = soundGroups[if typeof(kind) == "string" then kind else "SoundEffects"]
		local continuous = kind == "BackgroundMusic" or kind == "AmbientSound"
		if continuous then sound.Looped = true end
		if group then sound.SoundGroup = group end
		local baseVolume = tonumber(sound:GetAttribute("MythicBaseVolume"))
		if not baseVolume then
			baseVolume = sound.Volume
			sound:SetAttribute("MythicBaseVolume", baseVolume)
		end
		local qualityMultiplier = 1
		if CollectionService:HasTag(sound, "AudioQualityHigh") and audioQuality ~= "High" then qualityMultiplier = 0 end
		if CollectionService:HasTag(sound, "AudioQualityMedium") and audioQuality == "Low" then qualityMultiplier = 0 end
		local targetVolume = if matches then baseVolume * qualityMultiplier else 0
		if audioTargets[sound] ~= targetVolume then
			local token = (soundTweenTokens[sound] or 0) + 1
			soundTweenTokens[sound] = token
			audioTargets[sound] = targetVolume
			if targetVolume > 0 then
				local shouldAutoPlay = continuous or (typeof(cueName) == "string" and cueName ~= "")
				if shouldAutoPlay and not sound.IsPlaying then sound:Play() end
				TweenService:Create(sound, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Volume=targetVolume}):Play()
			elseif sound.IsPlaying then
				local tween = TweenService:Create(sound, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Volume=0})
				tween:Play()
				task.delay(2.1, function()
					if soundTweenTokens[sound] == token and sound.Parent and sound.Volume <= 0.01 then sound:Stop() end
				end)
			end
		end
	end
end



local saveToken = 0
local function queueSettingsSave()
	saveToken += 1
	local token = saveToken
	task.delay(6, function()
		if token ~= saveToken then return end
		local payload = {
			BackgroundMusic=soundGroups.BackgroundMusic.Volume,
			AmbientSound=soundGroups.AmbientSound.Volume,
			SoundEffects=soundGroups.SoundEffects.Volume,
			CharacterVoice=soundGroups.CharacterVoice.Volume,
			Quality=audioQuality,
		}
		local ok, saved, message = pcall(function() return saveAudioSettings:InvokeServer(payload) end)
		if not ok or saved ~= true then
			warn("MYTHIC SUMMIT: audio preference save failed:", message)
		end
	end)
end

local function updateCampfire()
	local hour = Lighting.ClockTime
	local activeAtNight = hour >= 18 or hour <= 6
	for _, instance in CollectionService:GetTagged("CampfireEffect") do
		if instance:IsA("ParticleEmitter") or instance:IsA("PointLight") or instance:IsA("Fire") then
			instance.Enabled = activeAtNight
		end
	end
end

local function createAudioPanel()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MythicAudioSettings"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = Instance.new("TextButton")
	toggle.Name = "AudioSettingsButton"
	toggle.Size = UDim2.fromOffset(42, 42)
	toggle.Position = UDim2.new(1, -56, 0, 220)
	toggle.Text = "♪"
	toggle.TextScaled = true
	toggle.BackgroundColor3 = Color3.fromRGB(30, 34, 38)
	toggle.TextColor3 = Color3.fromRGB(235, 235, 225)
	toggle.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.fromOffset(250, 276)
	panel.Position = UDim2.new(1, -264, 0, 216)
	panel.BackgroundColor3 = Color3.fromRGB(24, 27, 30)
	panel.BackgroundTransparency = 0.12
	panel.Visible = false
	panel.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 30)
	title.Position = UDim2.fromOffset(8, 6)
	title.BackgroundTransparency = 1
	title.Text = "AUDIO SETTINGS"
	title.TextColor3 = Color3.fromRGB(240, 240, 230)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.Parent = panel

	local rows = {
		{Key="BackgroundMusic", Label="Background Music"},
		{Key="AmbientSound", Label="Ambient Sound"},
		{Key="SoundEffects", Label="Sound Effects"},
		{Key="CharacterVoice", Label="Character Voice"},
	}
	for index, row in rows do
		local y = 42 + (index - 1) * 43
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -16, 0, 16)
		label.Position = UDim2.fromOffset(8, y)
		label.BackgroundTransparency = 1
		label.Text = row.Label
		label.TextColor3 = Color3.fromRGB(225, 225, 220)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Font = Enum.Font.Gotham
		label.TextSize = 12
		label.Parent = panel

		local minus = Instance.new("TextButton")
		minus.Size = UDim2.fromOffset(28, 22)
		minus.Position = UDim2.fromOffset(8, y + 17)
		minus.Text = "−"
		minus.Parent = panel
		local group = soundGroups[row.Key]
		local value = Instance.new("TextLabel")
		value.Size = UDim2.fromOffset(50, 22)
		value.Position = UDim2.fromOffset(40, y + 17)
		value.BackgroundTransparency = 1
		value.Text = tostring(math.floor(group.Volume * 100 + 0.5)) .. "%"
		value.TextColor3 = Color3.fromRGB(240, 240, 230)
		value.Parent = panel
		local plus = Instance.new("TextButton")
		plus.Size = UDim2.fromOffset(28, 22)
		plus.Position = UDim2.fromOffset(92, y + 17)
		plus.Text = "+"
		plus.Parent = panel

		local function setVolume(nextValue: number)
			group.Volume = math.clamp(nextValue, 0, 1)
			value.Text = tostring(math.floor(group.Volume * 100 + 0.5)) .. "%"
			queueSettingsSave()
		end
		minus.Activated:Connect(function() setVolume(group.Volume - 0.1) end)
		plus.Activated:Connect(function() setVolume(group.Volume + 0.1) end)
	end

	local quality = Instance.new("TextLabel")
	quality.Size = UDim2.new(1, -16, 0, 18)
	quality.Position = UDim2.fromOffset(8, 218)
	quality.BackgroundTransparency = 1
	quality.Text = "Audio quality"
	quality.TextColor3 = Color3.fromRGB(180, 185, 180)
	quality.Font = Enum.Font.Gotham
	quality.TextSize = 10
	quality.Parent = panel

		local function applyQuality(value: string)
		audioQuality = value
		player:SetAttribute("MythicAudioQuality", value)
		quality.Text = "Audio quality: " .. value
		updateZoneAudio()
		queueSettingsSave()
	end
	for index, value in {"Low", "Medium", "High"} do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(70, 24)
		button.Position = UDim2.fromOffset(8 + (index - 1) * 76, 240)
		button.Text = value
		button.Parent = panel
		button.BackgroundColor3 = Color3.fromRGB(39, 44, 47)
		button.TextColor3 = Color3.fromRGB(240, 240, 230)
		button.Font = Enum.Font.GothamSemibold
		button.TextSize = 11
		button.Activated:Connect(function() applyQuality(value) end)
	end
	quality.Text = "Audio quality: " .. audioQuality

	toggle.Activated:Connect(function() panel.Visible = not panel.Visible end)
end

local windParts = {}
local function registerWind(instance: Instance)
	if not instance:IsA("BasePart") or instance.CanCollide or not instance.Anchored then return end
	windParts[instance] = {Base=instance.CFrame, Phase=math.random() * math.pi * 2}
end
for _, instance in CollectionService:GetTagged("WindAnimated") do registerWind(instance) end
CollectionService:GetInstanceAddedSignal("WindAnimated"):Connect(registerWind)
CollectionService:GetInstanceRemovedSignal("WindAnimated"):Connect(function(instance) windParts[instance] = nil end)

local weatherConnections = {}
for _, attribute in {"CurrentMountainZone"} do
	table.insert(weatherConnections, player:GetAttributeChangedSignal(attribute):Connect(function() updateWeather(); updateZoneAudio() end))
end
for _, zone in {"Base Camp", "Whispering Forest", "Azure Falls", "Forgotten Ridge", "Frozen Reverie", "Heaven's Edge", "Celestial Summit"} do
	table.insert(weatherConnections, Workspace:GetAttributeChangedSignal(weatherAttribute(zone)):Connect(function() updateWeather(); updateZoneAudio() end))
end

RunService.RenderStepped:Connect(function()
	local strength = tonumber(Workspace:GetAttribute("MythicWindStrength")) or 0
	local now = os.clock()
	for instance, info in windParts do
		if not instance.Parent then
			windParts[instance] = nil
		else
			local amplitude = tonumber(instance:GetAttribute("WindAmplitude")) or 0.025
			local frequency = tonumber(instance:GetAttribute("WindFrequency")) or 1.2
			local angle = math.sin(now * frequency + info.Phase) * amplitude * strength
			local direction = Workspace:GetAttribute("MythicWindDirection")
			local wind = if typeof(direction) == "Vector3" then direction else Vector3.new(1, 0, 0)
			instance.CFrame = info.Base * CFrame.Angles(wind.Z * angle, 0, -wind.X * angle)
		end
	end
end)

updateWeather()
updateZoneAudio()
updateCampfire()
updateWindParticles()
player:GetAttributeChangedSignal("MythicAudioCue"):Connect(updateZoneAudio)
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function() updateZoneAudio(); updateCampfire() end)
CollectionService:GetInstanceAddedSignal("MythicAudio"):Connect(updateZoneAudio)
CollectionService:GetInstanceAddedSignal("CampfireEffect"):Connect(updateCampfire)
CollectionService:GetInstanceAddedSignal("WeatherEmitter"):Connect(function() updateWeather(); updateWindParticles() end)
Workspace:GetAttributeChangedSignal("MythicWindStrength"):Connect(updateWindParticles)
Workspace:GetAttributeChangedSignal("MythicWindDirection"):Connect(updateWindParticles)
Workspace:GetAttributeChangedSignal("MythicCampGuitarUntil"):Connect(updateZoneAudio)
CollectionService:GetInstanceRemovedSignal("MythicAudio"):Connect(function(instance)
	if instance:IsA("Sound") then
		audioTargets[instance] = nil
		soundTweenTokens[instance] = nil
	end
	updateZoneAudio()
end)
createAudioPanel()
