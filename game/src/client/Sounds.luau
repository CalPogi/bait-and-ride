--!strict
-- Every sound in the game, by the name the code plays it under. The ids are real recordings from Roblox's
-- own audio library, nothing generated and nothing uploaded (see Brain/Design/Sound.md). A sound with no
-- ids is silent. More than one id: one of them is picked each time, so repeats do not sound copied.
--
-- volume: before the group's own volume. The recordings differ a lot in loudness, so these were set from
-- measured PlaybackLoudness: a quiet recording has a volume over 1 (Roblox allows up to 10).
-- vary: how far the pitch may wander each time (0.06 = 6%). gap: seconds before it may play again.
-- takes: for one recording, by id: play only from..to, in seconds, and level, times the volume.

export type Group = "Music" | "Ambience" | "Effects"
export type Take = { from: number?, to: number?, level: number? }
export type Sound = {
	ids: { number },
	volume: number,
	group: Group,
	vary: number?,
	gap: number?,
	takes: { [number]: Take }?,
}

local function effect(ids: { number }, volume: number, vary: number?, gap: number?): Sound
	return { ids = ids, volume = volume, group = "Effects", vary = vary, gap = gap }
end
local function loop(ids: { number }, group: Group, volume: number): Sound
	return { ids = ids, volume = volume, group = group }
end
local function cut(sound: Sound, takes: { [number]: Take }): Sound
	sound.takes = takes
	return sound
end

local Sounds: { [string]: Sound } = {
	-- music: played one after the other
	["music-calm"] = cut(
		loop({ 1837464887, 1838922396, 1837464924, 9038622067 }, "Music", 0.4),
		{ [1838922396] = { level = 0.53 }, [9038622067] = { level = 0.7 } }
	), -- islands, hub, menus
	["music-ride"] = cut(
		loop({ 1837299865, 1847233991, 1837399915 }, "Music", 0.28),
		{ [1837399915] = { level = 0.85 } }
	), -- hooked, until the fish gives up

	-- always there
	sea = loop({ 9112865277 }, "Ambience", 0.4),
	gulls = {
		ids = { 9118858259, 9118858279, 9118858265 },
		volume = 1.2,
		group = "Ambience",
		vary = 0.08,
	},
	waterfall = loop({ 9116496581 }, "Ambience", 0.35),
	campfire = loop({ 9112780193 }, "Ambience", 2.5),

	-- casting
	cast = cut(
		effect({ 9120972321, 9120972444 }, 0.7, 0.05),
		{ [9120972321] = { from = 0.05 }, [9120972444] = { level = 2.4 } }
	),
	plop = cut(
		effect({ 9119481268, 9117947034 }, 1.05, 0.06),
		{ [9119481268] = { level = 2 }, [9117947034] = { from = 0.12 } }
	),
	bite = cut(effect({ 9125485591 }, 0.6), { [9125485591] = { from = 0.19 } }),
	hook = cut(
		effect({ 9114452858, 9114451733 }, 0.45, 0.04),
		{ [9114452858] = { from = 0.26, level = 2.1 } }
	),
	["reel-loop"] = cut(
		loop({ 9114453037 }, "Effects", 0.35),
		{ [9114453037] = { from = 0.7, to = 5.9 } }
	),
	["tight-loop"] = cut(
		loop({ 9118714001 }, "Effects", 2.5),
		{ [9118714001] = { from = 0.6, to = 8 } }
	), -- the line is close to breaking

	["line-out"] = loop({ 9114454019 }, "Effects", 0.4), -- line runs off the reel: in the throw, and when the fish takes it
	perfect = cut(effect({ 9119447936 }, 2), { [9119447936] = { from = 0.32, to = 2.2 } }), -- a perfect cast, a new record
	strain = effect({ 9125407239, 9125407481 }, 0.5, 0.05, 0.7), -- the rod, when the player pulls the wrong way
	thrash = effect({ 9113374527, 9113370153 }, 0.8, 0.06),
	dash = cut(effect({ 9120606857 }, 0.3, 0.06, 0.25), { [9120606857] = { from = 0.14 } }), -- the fish runs

	-- off the dock (Ride/Pulls says when)
	creak = effect({ 9114493393, 9114493410 }, 0.6, 0.06),
	taut = effect({ 9113612888, 9126212438 }, 0.7, 0.05),
	tug = effect({ 9113370153, 9113374527 }, 0.7, 0.08),
	["scrape-loop"] = cut(loop({ 9120842179 }, "Effects", 0.6), { [9120842179] = { to = 9 } }),
	["body-wood"] = effect({ 9113481039, 9113473249 }, 0.8, 0.05),
	["step-wood"] = effect({ 9120880314, 9119912427 }, 0.7, 0.1),
	grab = effect({ 9119907907 }, 0.8, 0.06),
	["water-hit"] = effect({ 9119482201, 9119481909 }, 0.9, 0.05),
	skip = effect({ 9119188722, 9117940486 }, 0.8, 0.1),
	slam = cut(
		effect({ 9120585530, 9117940443 }, 1.45, 0.05),
		{ [9120585530] = { from = 1.1 }, [9117940443] = { from = 0.25, level = 1.5 } }
	), -- onto the board

	-- the big wave
	["water-loop"] = cut(loop({ 9126173812 }, "Effects", 0.6), { [9126173812] = { to = 23.5 } }), -- the board on the water, faster with speed
	["wave-loop"] = loop({ 9120610374 }, "Effects", 0.5), -- it breaks right beside the player
	["tube-loop"] = loop({ 9114492707 }, "Effects", 0.6),
	["hollow-loop"] = loop({ 9112795571 }, "Effects", 0.5), -- under the tube's water
	["wind-loop"] = loop({ 9120610020 }, "Effects", 0.5),
	["foam-loop"] = loop({ 9120505771 }, "Effects", 0.6), -- white water close by
	["heart-loop"] = loop({ 9043365727 }, "Effects", 0.6), -- a heartbeat: one heart left
	carve = effect({ 9119678270, 9119678968 }, 0.6, 0.08, 0.6),
	["lip-crash"] = effect({ 9120618797, 9120611825 }, 0.8, 0.04),
	spit = cut(
		effect({ 9120502958, 9120503110 }, 0.7, 0.04),
		{ [9120502958] = { to = 3 }, [9120503110] = { to = 3 } }
	), -- out of the tube
	jump = cut(effect({ 9120718279 }, 0.45, 0.05), { [9120718279] = { from = 0.3 } }),
	launch = cut(effect({ 9119677653 }, 0.6, 0.05), { [9119677653] = { to = 2 } }), -- the water of a jump
	land = effect({ 9116325857, 9116326724 }, 0.8, 0.05),
	tumble = effect({ 9119481909, 9119679789 }, 0.9, 0.05), -- knocked over by white water
	heart = cut(effect({ 9114132512 }, 0.5), { [9114132512] = { to = 1.4 } }), -- one comes back
	coin = effect({ 9119937678 }, 1.1, nil, 0.03),
	snap = effect({ 9113615855 }, 1.5),
	away = effect({ 9117941991 }, 2.8),
	lost = cut(effect({ 9038118415 }, 0.35), { [9038118415] = { to = 3.5 } }),

	-- the catch
	pull = effect({ 9119481690, 9119481681 }, 6, 0.05),
	leapout = cut(effect({ 9120585252 }, 1), { [9120585252] = { from = 0.14 } }), -- the fish breaks the surface
	burst = cut(effect({ 9114586717 }, 0.4), { [9114586717] = { from = 0.22 } }), -- the ball of water bursts
	["boil-loop"] = loop({ 9125890244 }, "Effects", 0.8), -- the "?"
	["boil-kick"] = effect({ 9125558584, 9125558082 }, 0.9, 0.05), -- the fish fights in there
	["suck-in"] = cut(effect({ 9120768151 }, 0.7), { [9120768151] = { from = 2.3 } }), -- right before it bursts
	flap = effect({ 9117283124, 9119188779 }, 0.7, 0.08), -- wet fish in the arms
	splashdown = effect({ 9119476512, 9119477073 }, 0.9, 0.04),
	tick = effect({ 9113885642 }, 0.4, 0.03), -- the kilos count up
	["win-small"] = cut(effect({ 1842217435 }, 0.65), { [1842217435] = { from = 0.22 } }), -- Common, Uncommon
	["win-medium"] = effect({ 1841324020 }, 0.4), -- Rare, Epic
	["win-big"] = effect({ 1836860398 }, 0.36), -- Legendary and up

	-- menus
	click = effect({ 9120917813 }, 0.35, 0.04, 0.04),
	open = cut(effect({ 9118835414 }, 0.7), { [9118835414] = { from = 0.68 } }),
	close = effect({ 9118833449 }, 0.1),
	coins = cut(
		effect({ 9113849162, 9113849100 }, 2.8, 0.04, 0.2),
		{ [9113849162] = { from = 1.05 }, [9113849100] = { from = 0.3, level = 1.7 } }
	),
	buy = effect({ 9113728625 }, 0.35, nil, 0.2),
	notice = effect({ 9113649171 }, 0.16, nil, 0.5),
	tank = cut(effect({ 9118710042 }, 0.3, 0.06, 0.2), { [9118710042] = { from = 0.25 } }), -- a fish goes into the tank
	rebirth = cut(effect({ 9119447936 }, 3.5), { [9119447936] = { from = 0.32 } }),

	-- draws
	["draw-fall"] = cut(effect({ 9119448154 }, 1.4), { [9119448154] = { from = 1.8 } }),
	["draw-land"] = cut(effect({ 9114586667 }, 0.3), { [9114586667] = { from = 0.21 } }),
	["draw-climb"] = effect({ 9125557416 }, 1),
	["draw-open"] = cut(effect({ 9120749869 }, 3), { [9120749869] = { from = 4.6 } }),
	["draw-card"] = cut(
		effect({ 9126283592 }, 1.3, 0.05, 0.03),
		{ [9126283592] = { from = 0.16 } }
	),
}

return Sounds
