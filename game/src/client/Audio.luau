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

type Loop = { sound: Sound, level: number, want: number, pitch: number, swell: number }

local Audio = {}

local groups: { [string]: SoundGroup } = {}
local voices: { [string]: { Sound } } = {}
local turn: { [string]: number } = {}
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

local function pick(name: string, ids: { number }): string
	local i = math.random(#ids)
	if #ids > 1 and i == lastPick[name] then -- never the same one twice in a row
		i = i % #ids + 1
	end
	lastPick[name] = i
	return `rbxassetid://{ids[i]}`
end

local function make(name: string, looped: boolean, parent: Instance): Sound
	local def = Sounds[name]
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundGroup = group(def.group)
	s.Looped = looped
	s.Volume = if looped then 0 else def.volume
	s.SoundId = pick(name, def.ids)
	if def.from or def.to then
		s.PlaybackRegionsEnabled = true
		local part = NumberRange.new(def.from or 0, def.to or 60000)
		s.PlaybackRegion, s.LoopRegion = part, part
	end
	s.Parent = parent
	return s
end

local function known(name: string): boolean
	local def = Sounds[name]
	if not def then
		warn(`[Audio] no sound named {name}`)
		return false
	end
	return #def.ids > 0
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
	local set = voices[name] or {}
	voices[name] = set
	local i = (turn[name] or 0) % VOICES + 1
	turn[name] = i
	local s = set[i]
	if not s then
		s = make(name, false, SoundService)
		set[i] = s
	elseif #def.ids > 1 then
		s.SoundId = pick(name, def.ids)
	end
	local vary = def.vary or 0
	s.PlaybackSpeed = (pitch or 1) * (1 + (math.random() * 2 - 1) * vary)
	s.Volume = def.volume * (volume or 1)
	s:Play()
end

-- Keeps a loop at a level from 0 to 1. Call it as often as you like; it moves there smoothly.
function Audio.loop(name: string, level: number, pitch: number?)
	local l = loops[name]
	if not l then
		if level <= 0 or not known(name) then
			return
		end
		l = {
			sound = make(name, true, SoundService),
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
	local s = make(name, true, at)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance, s.RollOffMaxDistance = near, far
	s.Volume = Sounds[name].volume
	s:Play()
end

-- Which music is on; nil for none. Each kind goes on where it stopped.
function Audio.music(name: string?)
	if playing == name then
		return
	end
	playing = name
	if name and not tracks[name] and known(name) then
		local s = make(name, false, SoundService)
		local l = { sound = s, level = 0, want = 1, pitch = 1, swell = FADE }
		tracks[name] = l
		s.Ended:Connect(function()
			s.SoundId = pick(name, Sounds[name].ids)
			s:Play()
		end)
	end
	for key, l in tracks do
		l.want = if key == name then 1 else 0
	end
end

local function move(l: Loop, name: string, dt: number)
	local s = l.sound
	local by = dt / l.swell
	l.level += math.clamp(l.want - l.level, -by, by)
	s.Volume = Sounds[name].volume * l.level
	s.PlaybackSpeed = l.pitch
	if l.level > 0 and not s.Playing then
		s:Resume()
	elseif l.level <= 0 and s.Playing then
		s:Pause()
	end
end

-- Once a frame.
function Audio.step(dt: number)
	for name, l in loops do
		move(l, name, dt)
	end
	for name, l in tracks do
		move(l, name, dt)
	end
end

-- Downloads the effects, so the first splash is not late. Yields.
function Audio.fetch()
	local list = {}
	for _, def in Sounds do
		if def.group == "Effects" then
			for _, id in def.ids do
				local s = Instance.new("Sound")
				s.SoundId = `rbxassetid://{id}`
				table.insert(list, s)
			end
		end
	end
	if #list > 0 then
		ContentProvider:PreloadAsync(list)
	end
end

return Audio
