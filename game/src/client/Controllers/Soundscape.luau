--!strict
-- Decides what is heard: music for the moment, the sea, the ride, and the small sounds of coins, buying
-- and catching. Buttons and the Draws reveal play their own (Ui/Kit, Ui/Canvas, Ui/Router, Ui/DrawReveal).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Parent.Audio)
local Fight = require(game:GetService("ReplicatedStorage").Shared.Fight)
local Fish = require(game:GetService("ReplicatedStorage").Shared.Data.Fish)
local Rarities = require(game:GetService("ReplicatedStorage").Shared.Data.Rarities)
local Surf = require(game:GetService("ReplicatedStorage").Shared.Surf)
local Show = require(script.Parent.Parent.Ride.Show)
local State = require(script.Parent.Parent.State)

local STREAK = 1.2 -- coins closer together than this climb in pitch
local GULLS = { 14, 40 } -- seconds between two cries
local DREW = 1.5 -- seconds after a draw in which won coins stay quiet: the reveal has its own sounds
local FETCH_AFTER = 8 -- seconds after the profile: the pictures on screen go first

local Soundscape = {}

local heard = 0 -- events of this ride already played
local ride: Fight.Fight? = nil
local streak, coinAt = 0, 0
local turned = 0 -- which way the board was steered last
local beforeFoam = 30 -- studs before white water at which it is heard
local rarity: string? = nil
local drewAt = -DREW

local function win()
	local order = if rarity then Rarities.byId[rarity :: any].order else 1
	Audio.play(if order >= 5 then "win-big" elseif order >= 3 then "win-medium" else "win-small")
end

local EVENTS: { [string]: (p: any) -> () } = {
	jump = function()
		Audio.play("jump")
		Audio.play("launch")
	end,
	land = function()
		Audio.play("land")
	end,
	thrash = function()
		Audio.play("thrash")
	end,
	tube = function()
		Audio.play("lip-crash")
	end,
	heart = function()
		Audio.play("heart")
	end,
	dash = function()
		Audio.play("dash")
	end,
	out = function()
		Audio.play("spit")
		Audio.play("coins")
	end,
	bump = function()
		Audio.play("tumble")
	end,
	snap = function()
		Audio.play("snap")
	end,
	away = function()
		Audio.play("away")
	end,
	hearts = function()
		Audio.play("away")
	end,
	coin = function()
		local now = os.clock()
		streak = if now - coinAt < STREAK then math.min(streak + 1, 12) else 0
		coinAt = now
		Audio.play("coin", 2 ^ (streak / 24)) -- half a semitone up each time
	end,
}

-- How close white water is: 0 far off, 1 right beside the board.
local function foamNear(w: Surf.Surf): number
	for i = w.foam, #w.foams do
		local f = w.foams[i]
		if f.r - beforeFoam > w.r then
			return 0
		elseif w.r < f.r + f.long then
			return math.clamp(1 - (f.r - w.r) / beforeFoam, 0, 1)
		end
	end
	return 0
end

local CUES: { [string]: () -> () } = {
	burst = function()
		Audio.play("burst")
		win()
	end,
}

local function rideSounds()
	local f = if State.showing then Show.fight() else nil
	if f ~= ride then
		ride, heard = f, 0
	end
	if f then
		for i = heard + 1, #f.events do
			local e = f.events[i]
			local say = EVENTS[e.name]
			if say then
				say(e.p)
			end
		end
		heard = #f.events
	end

	local now, m = "", nil :: Fight.Moment?
	local h = if State.showing then Show.heard() else nil
	if State.showing then
		now, m = Show.now()
	end
	local reel, tight, speed, tube, foam, heart = 0, 0, 1, 0, 0, 0
	local surf = if f then f.surf else nil
	if m and f and not f.over and not Show.hold then
		if m.part == "reel" then
			reel, tight = if m.reel then 1 else 0, m.hot
			if m.wrong then
				Audio.play("strain", 0.95 + 0.25 * m.T)
			end
		elseif surf then
			speed = 1.1 * surf:pace() + 0.2 * math.clamp(m.deep / 36, 0, 1)
			tube = math.clamp((m.deep - 4) / 20, 0, 1)
			foam = if m.air then 0 else foamNear(surf)
			heart = if m.hearts == 1 then 1 else 0
			local way = if math.abs(m.steer) < 0.3 then 0 else math.sign(m.steer)
			if way ~= turned and way ~= 0 and not m.air and now == "ride" then
				Audio.play("carve", 1, 0.5 + 0.5 * math.min(1, math.abs(m.climb)))
			end
			turned = way
		end
	end
	local wave = if h then h.wave else 0
	local big = if surf then surf.form.big else 0.5
	Audio.loop("water-loop", if h then h.board else 0, speed)
	Audio.loop("reel-loop", reel, 0.9 + 0.3 * (if m then m.pull else 0))
	Audio.loop("line-out", if h then h.line else 0, if now == "wait" then 1.3 else 1)
	Audio.loop("tight-loop", tight, 0.95 + 0.25 * tight)
	Audio.loop("scrape-loop", if h then h.scrape else 0)
	-- a bigger wave is deeper and louder; inside the tube its own sound takes over
	Audio.loop("wave-loop", wave * (0.7 + 0.3 * big) * (1 - 0.5 * tube), 1.12 - 0.24 * big)
	Audio.loop("tube-loop", tube)
	Audio.loop("hollow-loop", tube)
	Audio.loop("foam-loop", foam)
	Audio.loop("heart-loop", heart)
	Audio.loop("wind-loop", if h then h.air else 0, if h and h.boil > 0 then 0.7 else 1)
	Audio.loop("boil-loop", if h then h.boil else 0)
	Audio.muffle(math.floor(math.max(tube, if h then h.under else 0) * 20 + 0.5) / 20)
	-- quiet when the line goes dead, and while the fish stops fighting, so that what follows lands
	local quiet = h ~= nil and h.quiet
	Audio.music(
		if quiet
				or now == "pull"
				or now == "catch"
				or now == "lost"
			then nil
			elseif now == "chase" or now == "ride" then "music-ride"
			else "music-calm",
		if quiet or now == "chase" then 0.35 elseif now == "catch" then 0.6 else nil
	)
	Audio.loop("sea", 1 - 0.7 * wave)
end

-- What changed in the player's things since the last time.
local function profileSounds()
	local coins, rebirths, tank = nil :: number?, 0, 0
	return function(p: any)
		local before = coins
		if before then
			if p.rebirths > rebirths then
				Audio.play("rebirth")
			elseif not State.showing then
				if #p.tank > tank then
					Audio.play("tank")
				end
				if p.coins > before and os.clock() - drewAt > DREW then
					Audio.play("coins")
				elseif p.coins < before then
					Audio.play("buy")
				end
			end
		end
		coins, rebirths, tank = p.coins, p.rebirths, #p.tank
	end
end

local function world(inst: Instance)
	if inst.Name == "Ribbons" and inst.Parent and inst.Parent.Name == "Falls" then
		Audio.place("waterfall", inst, 18, 140)
	elseif inst.Name == "Embers" then
		Audio.place("campfire", inst, 6, 45)
	end
end

function Soundscape.start()
	State.listen()
	Show.onCue = function(name, loud)
		local cue = CUES[name]
		if cue then
			cue()
		else
			Audio.play(name, 1, loud)
		end
	end
	State.Caught:Connect(function(item)
		local species = Fish.byId[item.speciesId]
		rarity = species and species.rarity
	end)
	State.DrawResult:Connect(function()
		drewAt = os.clock()
	end)
	State.Notice:Connect(function()
		Audio.play("notice")
	end)
	State.ProfileChanged:Connect(profileSounds())
	RunService.Heartbeat:Connect(function(dt)
		rideSounds()
		Audio.step(dt)
	end)

	task.spawn(function()
		while not State.profile do
			task.wait(0.5)
		end
		task.wait(FETCH_AFTER)
		Audio.fetch()
	end)
	task.spawn(function()
		while true do
			task.wait(math.random(GULLS[1], GULLS[2]))
			if not State.showing then
				Audio.play("gulls", 1, 0.6 + 0.4 * math.random())
			end
		end
	end)

	local map = workspace:WaitForChild("Map", 60)
	if map and (Players.LocalPlayer :: Player).Parent then
		map.DescendantAdded:Connect(world)
		for _, d in map:GetDescendants() do
			world(d)
		end
	end
end

return Soundscape
