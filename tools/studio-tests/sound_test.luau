-- Plays whole catches with a made-up player and writes down what is heard when, without Studio:
--   lune run tools/studio-tests/sound_test.luau [all]     (from the repo; "all" prints every catch)
-- Show, Pulls, Soundscape, Audio and the fight are the game's own; drawing is left out, Sounds are stand-ins.
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local offline = require("./offline")

local clock = 1000
local nothing = function() end
local function signal()
	local list = {}
	return {
		Connect = function(_, f)
			table.insert(list, f)
		end,
		Fire = function(_, ...)
			for _, f in list do
				f(...)
			end
		end,
	}
end
local heard: { any } = {} -- { time, name, volume }
local made: { any } = {}
local Instance = {
	new = function(class)
		local s: any = { ClassName = class, Playing = false, Ended = signal(), FindFirstChild = nothing, IsDescendantOf = function() return true end }
		function s:Play()
			s.Playing = true
			table.insert(heard, { clock, s.Name, s.Volume })
		end
		function s:Resume()
			s.Playing = true
			table.insert(heard, { clock, "(" .. s.Name, 0 })
		end
		function s:Pause()
			s.Playing = false
			table.insert(heard, { clock, s.Name .. ")", 0 })
		end
		table.insert(made, s)
		return s
	end,
}
local beat = signal()
local services = {
	RunService = { Heartbeat = beat, IsStudio = function() return true end },
	Players = { LocalPlayer = { GetAttribute = function() end } },
	SoundService = {},
	ContentProvider = { PreloadAsync = function() end },
}
local game = {
	GetService = function(_, name)
		return if name == "ReplicatedStorage" then offline.node("") else services[name]
	end,
}
local quiet = function(more: any) -- answers every call with nothing
	return setmetatable(more or {}, {
		__index = function()
			return nothing
		end,
	})
end
local State = { showing = false, listen = nothing }
for _, name in { "Caught", "DrawResult", "Notice", "ProfileChanged" } do
	State[name] = signal()
end
local V, CF = roblox.Vector3, roblox.CFrame
local Sea: any = quiet({ ready = true, lane = function() return CF.new() end })
Sea.Wake, Sea.Froth = quiet(), quiet({ BANDS = 2 })
Sea.now = function() return clock end
local Stage = quiet({ part = function() return quiet({ IsDescendantOf = function() return true end }) end, cf = function(c) return c end, neon = function(c) return c end })
local FishModel = quiet({
	rig = function() return { box = { { -2, -1, -1 }, { 2, 1, 1 } } } end,
	new = function() return quiet({ scale = 1 }) end,
})
local Doll = quiet({
	new = function() return quiet({ k = 1 }) end,
	mix = function(a) return table.clone(a) end,
})
local KICKS = { 0.17, 0.42, 0.62 }
local load = offline.load({
	game = game,
	Instance = Instance,
	Vector3 = V,
	Vector2 = roblox.Vector2,
	CFrame = CF,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence,
	workspace = { WaitForChild = nothing, CurrentCamera = nil },
	os = { clock = function() return clock end },
	task = { spawn = nothing, wait = nothing },
	Enum = setmetatable({}, {
		__index = function()
			return setmetatable({}, { __index = function() return 0 end })
		end,
	}),
}, {
	["client/Sea"] = Sea,
	["client/State"] = State,
	["client/Ride/Stage"] = Stage,
	["client/Ride/Props"] = quiet(),
	["client/Ride/RideHud"] = quiet(),
	["client/Ride/Doll"] = Doll,
	["client/Ride/Boil"] = quiet({ KICKS = KICKS, LAST = 0.78, ready = false }),
	["client/Fish/FishModel"] = FishModel,
}, {
	["client/Ride/Show"] = function(text)
		-- nothing is drawn; only the throw over the lip has to begin
		return (text:gsub("local function words%(", [[
			draw = function()
				if t >= LIP and not lipOn then
					lipOn = true
					Lip.begin(if C == TIERS.easy then "easy" elseif C == TIERS.medium then "medium" else "hard", {} :: any, glows)
					CARD = LIP + Lip.finish
				end
			end
			local function words(]]):gsub("words%(R, leapP%)\n", "\n"):gsub("local function draw%(", "local draw; function draw("))
	end,
})
local Sounds = load("client/Sounds")
local Audio = load("client/Audio")
local Fight, Pilot = load("shared/Fight"), load("client/Ride/Pilot")
local Show = load("client/Ride/Show")
load("client/Controllers/Soundscape").start()

for name, def in Sounds do
	assert(#def.ids > 0, name)
	for id in def.takes or {} do
		assert(table.find(def.ids, id), `{name}: a take for a recording it does not have`)
	end
end

local ONE: { [string]: string } = { Common = "clownfish", Rare = "angelfish", Legendary = "kraken" }
local ever: { [string]: boolean } = {}
local function frame(pilot: any)
	clock += 1 / 60
	local steer = 0
	local f = Show.fight()
	if f and not f.over and pilot then
		steer = pilot(f)
	end
	Show.step(1 / 60, steer, false, true)
	beat:Fire(1 / 60)
end
local function catch(rarity: string, level: string, n: number, ready: boolean, good: boolean, hands: string?)
	table.clear(heard)
	Sea.ready = ready
	State.showing = true
	assert(Show.begin({}, V.new(0, 0, -247)))
	local began, pilot, ended, card = clock, Pilot.new(Fight, { seed = n, late = if good then 0.1 else 0.5, stray = if good then 0.06 else 0.3, jumps = 0.6 }), false, false
	Show.onRideEnd = function() ended = true end
	Show.onCard = function() card = true end
	Show.onLost = function() card = true end
	frame()
	Show.letgo(0.8, 300, true)
	Show.landed(300, true)
	for _ = 1, 200 do frame() end
	Show.bite()
	for _ = 1, 20 do frame() end
	Show.hook()
	Show.towing(level, n * 31, 1, rarity)
	local given = false
	local most = 0
	for _ = 1, 60 * 120 do
		local f = Show.fight()
		frame(
			if hands == "off" or (hands == "falls" and f.surf) then nil
				elseif hands == "snaps" then function() return f.side end
				else pilot
		)
		local now = 0
		for _, s in made do
			now += if s.Playing and s.Volume and s.Volume > 0 and s.Looped then 1 else 0
		end
		most = math.max(most, now)
		if ended and not given and Show.fight().over == "tired" then
			given = true
			local item = { speciesId = ONE[rarity], weightKg = 12 }
			State.Caught:Fire(item)
			Show.caught(item, true)
		end
		if card then break end
	end
	assert(card, "never ended")
	Show.stop()
	State.showing = false
	for _ = 1, 150 do frame() end
	for _, s in made do
		local name = s.Name
		assert(not (s.Looped and s.Playing and name ~= "sea"), `{name} goes on after the catch`)
	end
	print(`{rarity} {n} {if ready then "sea" else "flat"}: {string.format("%.0f s, %d sounds, at most %d loops at once", clock - began, #heard, most)}`)
	for _, h in heard do
		ever[h[2]:gsub("[%(%)]", "")] = true
		if process.args[1] == "all" then
			print(string.format("  %6.2f  %-14s %.2f", h[1] - began, h[2], h[3]))
		end
	end
end
for n = 1, 6 do
	catch(if n % 2 == 1 then "Common" else "Legendary", if n % 2 == 1 then "easy" else "hard", n, true, true)
end
catch("Rare", "medium", 7, false, true)
catch("Rare", "medium", 8, true, false)
catch("Rare", "hard", 9, true, false)
for _, hands in { "off", "falls", "snaps" } do -- and three that get away
	catch("Legendary", "hard", 10, true, true, hands)
end
local MENUS = { click = 1, open = 1, close = 1, coins = 1, buy = 1, notice = 1, tank = 1, rebirth = 1, gulls = 1, waterfall = 1, campfire = 1 }
local never = {}
for name in Sounds do
	if not ever[name] and not MENUS[name] and not name:find("^draw") then
		table.insert(never, name)
	end
end
table.sort(never)
print("never heard in these catches: " .. table.concat(never, ", "))
