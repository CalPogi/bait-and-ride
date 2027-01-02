--!strict
-- Where players stop playing, worked out on the server and handed to a sink (AnalyticsService in the live
-- game, the Output in Studio, a list in tests). No Roblox services in here, so it runs in Lune.
--
-- Three things are logged:
-- * Onboarding funnel (once per player, new players only): the steps in Analytics/Steps.
-- * "Catch" funnel (every cast, up to CATCH_CAP a session): Cast, Landed, Bite, Ride, Caught; and a
--   "CatchLost" event with why a catch ended without a fish.
-- * "SessionEnd" event when a player leaves: minutes played, what they were doing, how far they are.
-- Nothing personal is sent: only step names, buckets and counts, next to the player Roblox already knows.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Steps = require(script.Parent.Steps)

type Profile = Types.PlayerProfile
type Phase = Types.FishingPhase

export type Sink = {
	onboarding: (player: Player, step: number, name: string) -> (),
	funnel: (player: Player, funnel: string, sessionId: string, step: number, name: string) -> (),
	-- fields are the three custom fields, in order
	custom: (player: Player, name: string, value: number, fields: { string }) -> (),
}

export type Deps = {
	sink: Sink,
	clock: () -> number, -- seconds, any start
	guid: () -> string,
}

-- profile.onboarding: nil = not looked at yet, NOT_TRACKED = started before tracking, otherwise the last
-- onboarding step logged.
local NOT_TRACKED = -1
-- Casts per session that go into the Catch funnel. Keeps a long session well inside Roblox's limit of
-- 120 + 20 x players events a minute, and 15 casts say enough about where catches fail.
local CATCH_CAP = 15
-- How long after a catch, a sale or a lost fish leaving still counts as "just after" it.
local JUST = 30

local CATCH_STEPS = { "Cast", "Landed", "Bite", "Ride", "Caught" }
local STEP_OF: { [Phase]: number } = { Charging = 1, Waiting = 2, Bite = 3, Towing = 4 }
local REASONS = { escaped = true, snap = true, away = true, hearts = true, reeled = true }

local MINUTES =
	{ { 1, "0-1" }, { 3, "1-3" }, { 5, "3-5" }, { 10, "5-10" }, { 20, "10-20" }, { 40, "20-40" } }

type Session = {
	joinedAt: number,
	seen: Steps.Seen,
	phase: Phase,
	last: string?, -- "catch", "lost", "cancel", "sale", "rebirth"
	lastAt: number,
	casts: number,
	catchId: string?,
	catchStep: number,
	rebirths: number,
	profile: Profile?,
}

local Tracker = {}
Tracker.NOT_TRACKED = NOT_TRACKED
Tracker.CATCH_CAP = CATCH_CAP
Tracker.CATCH_STEPS = CATCH_STEPS

function Tracker.minutesBucket(minutes: number): string
	for _, b in MINUTES do
		if minutes < b[1] then
			return b[2]
		end
	end
	return "40+"
end

local function rebirthBucket(n: number): string
	if n <= 2 then
		return `Rebirth {n}`
	end
	return if n <= 5 then "Rebirth 3-5" else "Rebirth 6+"
end

-- How far a player is, for breaking down where they quit: a new player's last onboarding step, or a
-- returning player's rebirths.
function Tracker.progress(profile: Profile?): string
	if not profile then
		return "Unknown"
	end
	local step = profile.onboarding
	if step and step >= 1 and step < #Steps then
		return `New: {Steps[step].name}`
	elseif step and step >= #Steps then
		return "New: done"
	end
	return `Returning: {rebirthBucket(profile.rebirths)}`
end

function Tracker.new(deps: Deps)
	local sink = deps.sink
	local sessions: { [Player]: Session } = {}

	local self = {}

	local function sessionOf(player: Player): Session
		local s = sessions[player]
		if not s then
			s = {
				joinedAt = deps.clock(),
				seen = {},
				phase = "Idle",
				last = nil,
				lastAt = 0,
				casts = 0,
				catchId = nil,
				catchStep = 0,
				rebirths = 0,
				profile = nil,
			}
			sessions[player] = s
		end
		return s :: Session
	end

	local function mark(s: Session, what: string)
		s.last, s.lastAt = what, deps.clock()
	end

	-- Logs every onboarding step that is now done, in order. Returns the new value for
	-- profile.onboarding when it changed (the caller saves it), else nil.
	local function advance(player: Player, s: Session, profile: Profile, from: number?): number?
		local at = if from ~= nil then from else profile.onboarding
		if at == nil or at < 0 then
			return nil
		end
		local start = at
		while at < #Steps and Steps[at + 1].done(profile, s.seen) do
			at += 1
			sink.onboarding(player, at, Steps[at].name)
		end
		return if at ~= start or from ~= nil then at else nil
	end

	-- First look at a profile this session. A save with no cast and no catch belongs to a new player, who
	-- is tracked from "Joined"; any other save started before tracking and never enters the funnel.
	-- Returns the value to save in profile.onboarding, if it changed.
	function self.joined(player: Player, profile: Profile): number?
		local s = sessionOf(player)
		s.profile = profile
		s.rebirths = profile.rebirths
		if profile.onboarding == nil then
			local fresh = next(profile.index) == nil
				and profile.rebirths == 0
				and profile.bestCastM == 0
			return if fresh then advance(player, s, profile, 0) else NOT_TRACKED
		end
		return advance(player, s, profile)
	end

	-- The profile changed (a sale, a tank fish, a rebirth...).
	function self.changed(player: Player, profile: Profile): number?
		local s = sessionOf(player)
		if not s.profile then
			s.rebirths = profile.rebirths -- the first look; nothing has happened yet
		end
		s.profile = profile
		if profile.rebirths > s.rebirths then
			s.rebirths = profile.rebirths
			mark(s, "rebirth")
		end
		return advance(player, s, profile)
	end

	local function endCatch(player: Player, s: Session, reason: string?)
		if s.catchId and reason then
			sink.custom(player, "CatchLost", 1, {
				if REASONS[reason] then reason else "other",
				CATCH_STEPS[s.catchStep] or "None",
				Tracker.progress(s.profile),
			})
		end
		s.catchId, s.catchStep = nil, 0
	end

	local function catchStep(player: Player, s: Session, step: number)
		local id = s.catchId
		if id and step > s.catchStep then
			s.catchStep = step
			sink.funnel(player, "Catch", id, step, CATCH_STEPS[step])
		end
	end

	-- Fishing told the player's client about a new phase; data is what it sent with it.
	function self.phase(player: Player, phase: Phase, data: { [string]: any }): number?
		local s = sessionOf(player)
		local before = s.phase
		s.phase = phase
		if phase == "Charging" then
			endCatch(player, s, nil)
			s.casts += 1
			if s.casts <= CATCH_CAP then
				s.catchId = deps.guid()
				catchStep(player, s, 1)
			end
		elseif phase == "Idle" then
			if data.escaped then
				mark(s, "lost")
				endCatch(player, s, "escaped")
			elseif data.lost then
				mark(s, "lost")
				endCatch(player, s, tostring(data.lost))
			elseif before == "Towing" then
				-- The only way out of a ride without a reason is a fish in the Bag.
				mark(s, "catch")
				catchStep(player, s, 5)
				endCatch(player, s, nil)
			elseif before ~= "Idle" then
				mark(s, "cancel")
				endCatch(player, s, "reeled")
			end
		else
			local step = STEP_OF[phase]
			if step then
				catchStep(player, s, step)
			end
			if phase == "Waiting" then
				s.seen.cast = true
			elseif phase == "Bite" then
				s.seen.bite = true
			elseif phase == "Towing" then
				s.seen.ride = true
			end
		end
		local profile = s.profile
		return if profile then advance(player, s, profile) else nil
	end

	function self.sold(player: Player): number?
		local s = sessionOf(player)
		s.seen.sold = true
		mark(s, "sale")
		local profile = s.profile
		return if profile then advance(player, s, profile) else nil
	end

	-- What the player was doing when they left.
	function self.doing(player: Player): string
		local s = sessionOf(player)
		if s.phase == "Charging" or s.phase == "Waiting" then
			return "Casting"
		elseif s.phase == "Bite" then
			return "Bite"
		elseif s.phase == "Towing" then
			return "Riding"
		end
		if s.last and deps.clock() - s.lastAt <= JUST then
			local after = {
				catch = "Just caught",
				lost = "Just lost a fish",
				cancel = "Just reeled in",
				sale = "Just sold",
				rebirth = "Just rebirthed",
			}
			return after[s.last] or "Idle"
		end
		return if s.casts == 0 then "Never cast" else "Idle"
	end

	function self.left(player: Player)
		local s = sessions[player]
		if not s then
			return
		end
		local minutes = (deps.clock() - s.joinedAt) / 60
		sink.custom(player, "SessionEnd", math.round(minutes * 10) / 10, {
			self.doing(player),
			Tracker.minutesBucket(minutes),
			Tracker.progress(s.profile),
		})
		sessions[player] = nil
	end

	return self
end

return Tracker
