--!strict
-- Decides what is heard: music for the moment, the sea, the ride, and the small sounds of coins, buying
-- and catching. Buttons and the Draws reveal play their own (Ui/Kit, Ui/Canvas, Ui/Router, Ui/DrawReveal).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Parent.Audio)
local Fight = require(game:GetService("ReplicatedStorage").Shared.Fight)
local Fish = require(game:GetService("ReplicatedStorage").Shared.Data.Fish)
local Rarities = require(game:GetService("ReplicatedStorage").Shared.Data.Rarities)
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
local rarity: string? = nil
local drewAt = -DREW

local function win()
	local order = if rarity then Rarities.byId[rarity :: any].order else 1
	Audio.play(if order >= 5 then "win-big" elseif order >= 3 then "win-medium" else "win-small")
end

local EVENTS: { [string]: (p: any) -> () } = {
	ramp = function()
		Audio.play("ramp")
	end,
	jump = function()
		Audio.play("jump")
	end,
	land = function()
		Audio.play("slam")
	end,
	dash = function()
		Audio.play("dash")
	end,
	smash = function()
		Audio.play("smash")
	end,
	bump = function()
		Audio.play("bump")
	end,
	snap = function()
		Audio.play("snap")
	end,
	away = function()
		Audio.play("away")
	end,
	slack = function()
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
	if State.showing then
		now, m = Show.now()
	end
	local water, reel, tight, speed = 0, 0, 0, 1
	if m and not Show.hold then
		speed = math.clamp(m.v / 60, 0.7, 1.35)
		water = if m.part == "reel" then 0 elseif m.f then 0.12 else math.clamp(m.v / 60, 0.4, 1)
		reel = if m.reel then 1 else 0
		tight = math.clamp((m.T - m.high) / math.max(0.05, 1 - m.high), 0, 1)
	end
	Audio.loop("water-loop", water, speed)
	Audio.loop("reel-loop", reel, 0.9 + 0.3 * (if m then m.T else 0))
	Audio.loop("tight-loop", tight, 0.95 + 0.25 * tight)
	-- quiet while the fish stops fighting, so the burst out of the water lands
	Audio.music(
		if now == "chase" or now == "ride"
			then "music-ride"
			elseif now == "pull" or now == "catch" then nil
			else "music-calm"
	)
	Audio.loop("sea", if now == "ride" then 0.4 else 1)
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
	Show.onCue = function(name)
		local cue = CUES[name]
		if cue then
			cue()
		else
			Audio.play(name)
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
