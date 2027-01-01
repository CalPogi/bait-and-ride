--!strict
-- Rotates server-wide weather. Current weather is published as attributes on
-- ReplicatedStorage ("Weather", "WeatherEndsAt", "WeatherFish" = the fish that are up, "kraken,sea-serpent") so every client can show it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weather = require(ReplicatedStorage.Shared.Data.Weather)

local EVENT_CHANCE = 0.1 -- chance that the next weather is a rare event

local rng = Random.new()
local currentId = "sunny"
local up: { string } = {}

local WeatherSystem = {}

function WeatherSystem.current(): string
	return currentId
end

-- The fish that bite more in this weather.
function WeatherSystem.up(): { string }
	return up
end

local function pick(): string
	local wantEvent = rng:NextNumber() < EVENT_CHANCE
	local pool = {}
	for _, w in Weather.list do
		if w.event == wantEvent and w.id ~= currentId then
			table.insert(pool, w.id)
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end

local function set(id: string)
	currentId = id
	local w = Weather.byId[id]
	up = table.clone(w.fish or {})
	while #up > Weather.PICKS do
		table.remove(up, rng:NextInteger(1, #up))
	end
	ReplicatedStorage:SetAttribute("WeatherFish", table.concat(up, ","))
	ReplicatedStorage:SetAttribute("Weather", id)
	ReplicatedStorage:SetAttribute("WeatherEndsAt", workspace:GetServerTimeNow() + w.durationSec)
end

function WeatherSystem.init()
	set("sunny")
end

function WeatherSystem.start()
	while true do
		task.wait(Weather.byId[currentId].durationSec)
		set(pick())
	end
end

return WeatherSystem
