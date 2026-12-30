--!strict
-- Server-owned world clock, zone weather state, and wind intensity attributes.
-- Visual assets/emitters are authored in Studio and consumed by the client.
-- Timing values below are tuning defaults, not playtested final values.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Service = {}
local DAY_CYCLE_SECONDS = 1800
local WEATHER_HOLD_SECONDS = 720
local WEATHER_TRANSITION_SECONDS = 90
local UPDATE_INTERVAL = 5

local ZONES = {
	"Base Camp",
	"Whispering Forest",
	"Azure Falls",
	"Forgotten Ridge",
	"Frozen Reverie",
	"Heaven's Edge",
	"Celestial Summit",
}

local WEATHER_CYCLES = {
	["Base Camp"] = {"Clear", "Cloudy", "Drizzle", "Fog"},
	["Whispering Forest"] = {"Clear", "Mist", "Drizzle", "Fog"},
	["Azure Falls"] = {"Clear", "WaterMist", "Rain", "Cloudy"},
	["Forgotten Ridge"] = {"Clear", "Wind", "Cloudy", "Fog"},
	["Frozen Reverie"] = {"Clear", "Snow", "Blizzard", "Fog"},
	["Heaven's Edge"] = {"Clear", "Clouds", "Wind", "Fog"},
	["Celestial Summit"] = {"Clear", "LuminousMist", "Clouds", "Wind"},
}

local function weatherFor(zone: string, cycleIndex: number): string
	local choices = WEATHER_CYCLES[zone]
	return choices[((cycleIndex - 1) % #choices) + 1]
end

function Service.Init()
	local initialClock = Lighting.ClockTime
	local startEpoch = os.time() - math.floor((initialClock / 24) * DAY_CYCLE_SECONDS)
	local lastWeatherCycle = -1
	task.spawn(function()
		while true do
			local elapsed = os.time() - startEpoch
			local dayFraction = (elapsed % DAY_CYCLE_SECONDS) / DAY_CYCLE_SECONDS
			Lighting.ClockTime = dayFraction * 24
			Workspace:SetAttribute("MythicWorldClockTime", Lighting.ClockTime)

			local cycleIndex = math.floor(elapsed / WEATHER_HOLD_SECONDS)
			if cycleIndex ~= lastWeatherCycle then
				lastWeatherCycle = cycleIndex
				for index, zone in ZONES do
					local weather = weatherFor(zone, cycleIndex + index)
					Workspace:SetAttribute("MythicWeather_" .. string.gsub(zone, "%W", ""), weather)
					Workspace:SetAttribute("MythicWeatherTransitionSeconds", WEATHER_TRANSITION_SECONDS)
				end
			end

			local windPhase = (elapsed % 240) / 240
			local windStrength = 0.25 + 0.55 * (0.5 + 0.5 * math.sin(windPhase * math.pi * 2))
			Workspace:SetAttribute("MythicWindStrength", windStrength)
			local windAngle = windPhase * math.pi * 2
			Workspace:SetAttribute("MythicWindDirection", Vector3.new(math.cos(windAngle), 0, math.sin(windAngle)))
			Workspace:SetAttribute("MythicWindUpdatedAt", Workspace:GetServerTimeNow())
			task.wait(UPDATE_INTERVAL)
		end
	end)
end

return Service
