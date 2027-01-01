--!strict
-- Plays the game's sounds: one-shots, loops that swell and fade, and music that cross-fades. What each
-- name sounds like is in Sounds; when it is heard is up to the caller, mostly Controllers/Soundscape.
-- Everything is heard by this player only. A name without a recording does nothing.

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local Sounds = require(script.Parent.Sounds)

local VOICES = 3 -- how many copies of one effect may overlap
local FADE = 1.6 -- seconds for music to come and go
local SWELL = 0.18 -- seconds for a loop to come and go
local GROUPS = { Music = 0.45, Ambience = 0.6, Effects = 0.8 }

-- base: the volume at level 1.
type Loop = {
	sound: Sound,
	base: number,
	level: number,
	want: number,
	pitch: number,
	swell: number,
}

local Audio = {}

local groups: { [string]: SoundGroup } = {}
local voices: { [number]: { Sound } } = {} -- by recording, so a voice never has to load another one; the last one started last
local lastAt: { [string]: number } = {}
local lastPick: { [string]: number } = {}
local loops: { [string]: Loop } = {}
local tracks: { [string]: Loop } = {}
local playing: string? = nil

local function group(name: string): SoundGroup
	local g = groups[name]
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = GROUPS[name]
		g.Parent = SoundService
		groups[name] = g
	end
	return g
end

-- How loud one kind of sound is, 0 to 1 (Settings).
function Audio.setVolume(name: string, part: number)
	group(name).Volume = GROUPS[name] * part
end

local function pick(name: string, ids: { number }): number
	local i = math.random(#ids)
	if #ids > 1 and i == lastPick[name] then -- never the same one twice in a row
		i = i % #ids + 1
	end
	lastPick[name] = i
	return ids[i]
end

-- Gives a Sound its recording, cut as Sounds says. Returns the volume it should have.
local function dress(s: Sound, name: string, id: number): number
	local def = Sounds[name]
	local take = if def.takes then def.takes[id] else nil
	s.SoundId = `rbxassetid://{id}`
	local from, to = take and take.from, take and take.to
	s.PlaybackRegionsEnabled = from ~= nil or to ~= nil
	if from or to then
		local part = NumberRange.new(from or 0, to or 60000)
		s.PlaybackRegion, s.LoopRegion = part, part
	end
	return def.volume * (take and take.level or 1)
end

local function make(name: string, id: number, looped: boolean, parent: Instance): (Sound, number)
	local def = Sounds[name]
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundGroup = group(def.group)
	s.Looped = looped
	local base = dress(s, name, id)
	s.Volume = 0
	s.Parent = parent
	return s, base
end

local function known(name: string): boolean
	local def = Sounds[name]
	if not def then
		warn(`[Audio] no sound named {name}`)
		return false
	end
	return #def.ids > 0
end

local function say(s: Sound, name: string, id: number, pitch: number?, volume: number?)
	local base = dress(s, name, id)
	local vary = Sounds[name].vary or 0
	s.PlaybackSpeed = (pitch or 1) * (1 + (math.random() * 2 - 1) * vary)
	s.Volume = base * (volume or 1)
	s:Play()
end

-- pitch 1 is as recorded; volume 1 is as set in Sounds.
function Audio.play(name: string, pitch: number?, volume: number?)
	if not known(name) then
		return
	end
	local def = Sounds[name]
	local now = os.clock()
	if now - (lastAt[name] or 0) < (def.gap or 0) then
		return
	end
	lastAt[name] = now
	local id = pick(name, def.ids)
	local set = voices[id] or {}
	voices[id] = set
	-- a voice that is free, then a new one, then the one that has played longest
	local s: Sound? = nil
	for _, voice in set do
		if not voice.Playing then
			s = voice
			break
		end
	end
	if not s then
		if #set < VOICES then
			s = make(name, id, false, SoundService)
		else
			s = table.remove(set, 1)
		end
		table.insert(set, s :: Sound)
	end
	say(s :: Sound, name, id, pitch, volume)
end

-- Keeps a loop at a level from 0 to 1. Call it as often as you like; it moves there smoothly.
function Audio.loop(name: string, level: number, pitch: number?)
	local l = loops[name]
	if not l then
		if level <= 0 or not known(name) then
			return
		end
		local s, base = make(name, pick(name, Sounds[name].ids), true, SoundService)
		l = {
			sound = s,
			base = base,
			level = 0,
			want = 0,
			pitch = 1,
			swell = SWELL,
		}
		loops[name] = l
	end
	l.want, l.pitch = math.clamp(level, 0, 1), pitch or 1
end

-- A loop that comes from a thing in the world and fades with distance.
function Audio.place(name: string, at: Instance, near: number, far: number)
	if not known(name) or at:FindFirstChild(name) then
		return
	end
	local s, base = make(name, pick(name, Sounds[name].ids), true, at)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance, s.RollOffMaxDistance = near, far
	s.Volume = base
	s:Play()
end

-- In the tube everything that is not the tube sounds as if behind a wall. 0 to 1.
local dull: { EqualizerSoundEffect } = {}
local dulled = 0
function Audio.muffle(level: number)
	if level == dulled then
		return
	end
	dulled = level
	if #dull == 0 then
		for _, name in { "Music", "Ambience" } do
			local e = Instance.new("EqualizerSoundEffect")
			e.LowGain = 0
			e.Parent = group(name)
			table.insert(dull, e)
		end
	end
	for _, e in dull do
		e.Enabled = level > 0.01
		e.HighGain, e.MidGain = -26 * level, -9 * level
	end
end

-- Which music is on; nil for none. Each kind goes on where it stopped. fade: seconds to come and go.
function Audio.music(name: string?, fade: number?)
	if playing == name then
		return
	end
	playing = name
	if name and not tracks[name] and known(name) then
		local s, base = make(name, pick(name, Sounds[name].ids), false, SoundService)
		local l = { sound = s, base = base, level = 0, want = 1, pitch = 1, swell = FADE }
		tracks[name] = l
		s.Ended:Connect(function()
			l.base = dress(s, name, pick(name, Sounds[name].ids))
			s:Play()
		end)
	end
	for key, l in tracks do
		l.want = if key == name then 1 else 0
		l.swell = fade or FADE
	end
end

local function move(l: Loop, dt: number)
	local s = l.sound
	local by = dt / l.swell
	l.level += math.clamp(l.want - l.level, -by, by)
	s.Volume = l.base * l.level
	s.PlaybackSpeed = l.pitch
	if l.level > 0 and not s.Playing then
		s:Resume()
	elseif l.level <= 0 and s.Playing then
		s:Pause()
	end
end

-- Once a frame.
function Audio.step(dt: number)
	for _, l in loops do
		move(l, dt)
	end
	for _, l in tracks do
		move(l, dt)
	end
end

-- Gets the first voice of every effect ready, so the first splash is not late. The voices have to stay:
-- a recording that no Sound holds is let go, and playing it then starts half a second late. Yields.
function Audio.fetch()
	local list = {}
	for name, def in Sounds do
		if def.group == "Effects" then
			for _, id in def.ids do
				local set = voices[id] or {}
				voices[id] = set
				if not set[1] then
					set[1] = make(name, id, false, SoundService)
				end
				table.insert(list, set[1])
			end
		end
	end
	if #list > 0 then
		ContentProvider:PreloadAsync(list)
	end
end

return Audio
