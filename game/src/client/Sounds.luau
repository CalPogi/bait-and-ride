--!strict
-- Every sound in the game, by the name the code plays it under. The ids are real recordings from Roblox's
-- own audio library, nothing generated and nothing uploaded (see Brain/Design/Sound.md). A sound with no
-- ids is silent. More than one id: one of them is picked each time, so repeats do not sound copied.
--
-- volume: 0 to 1, before the group's own volume. vary: how far the pitch may wander each time (0.06 = 6%).
-- from, to: play only this part of the recording, in seconds. gap: seconds before it may play again.

export type Group = "Music" | "Ambience" | "Effects"
export type Sound = {
	ids: { number },
	volume: number,
	group: Group,
	vary: number?,
	from: number?,
	to: number?,
	gap: number?,
}

local function effect(ids: { number }, volume: number, vary: number?, gap: number?): Sound
	return { ids = ids, volume = volume, group = "Effects", vary = vary, gap = gap }
end
local function loop(ids: { number }, group: Group, volume: number): Sound
	return { ids = ids, volume = volume, group = group }
end

local Sounds: { [string]: Sound } = {
	-- music: played one after the other
	["music-calm"] = loop({ 1837464887, 1838922396, 1837464924, 9038622067 }, "Music", 0.5), -- islands, hub, menus
	["music-ride"] = loop({ 1837299865, 1847233991, 1837399915 }, "Music", 0.6), -- hooked, until the fish gives up

	-- always there
	sea = loop({ 9112865277 }, "Ambience", 0.5),
	gulls = {
		ids = { 9118858259, 9118858279, 9118858265 },
		volume = 0.25,
		group = "Ambience",
		vary = 0.08,
	},
	waterfall = loop({ 9116496581 }, "Ambience", 0.8),
	campfire = loop({ 9112780193 }, "Ambience", 0.6),

	-- casting
	cast = effect({ 9120972321, 9120972444 }, 0.6, 0.05),
	plop = effect({ 9119481268, 9117947034 }, 0.6, 0.06),
	bite = effect({ 9125485591 }, 0.8),
	hook = effect({ 9114452858, 9114451733 }, 0.7, 0.04),
	["reel-loop"] = loop({ 9114453037 }, "Effects", 0.35),
	["tight-loop"] = loop({ 9118714001 }, "Effects", 0.4), -- the line is close to breaking

	-- the ride
	["water-loop"] = loop({ 9126173812 }, "Effects", 0.45), -- the board on the water, faster with speed
	leap = effect({ 9120728815 }, 0.5, 0.05), -- off the dock
	slam = effect({ 9120585530, 9117940443 }, 0.8, 0.05), -- onto the board, and back on the water after a ramp
	ramp = effect({ 9120888980, 9120888847 }, 0.5, 0.05, 0.3),
	jump = effect({ 9120718279 }, 0.6, 0.05),
	dash = effect({ 9120606857 }, 0.6, 0.06),
	coin = effect({ 9119937678 }, 0.4, nil, 0.03),
	smash = effect({ 9126242455, 9126242477, 9126242263 }, 0.8, 0.08),
	bump = effect({ 9113225734, 9113225735 }, 0.8, 0.08),
	snap = effect({ 9113615855 }, 0.8),
	away = effect({ 9117941991 }, 0.6),

	-- the catch
	pull = effect({ 9119481690, 9119481681 }, 0.8, 0.05),
	leapout = effect({ 9120585252 }, 0.9), -- the fish breaks the surface
	burst = effect({ 9114586717 }, 0.9), -- the ball of water bursts
	["win-small"] = effect({ 1842217435 }, 0.6), -- Common, Uncommon
	["win-medium"] = effect({ 1841324020 }, 0.7), -- Rare, Epic
	["win-big"] = effect({ 1836860398 }, 0.8), -- Legendary and up
	card = effect({ 9118835637 }, 0.5),

	-- menus
	click = effect({ 9120917813 }, 0.35, 0.04, 0.04),
	open = effect({ 9118835414 }, 0.35),
	close = effect({ 9118833449 }, 0.3),
	coins = effect({ 9113849162, 9113849100 }, 0.55, 0.04, 0.2),
	buy = effect({ 9113728625 }, 0.55, nil, 0.2),
	notice = effect({ 9113649171 }, 0.35, nil, 0.5),
	tank = effect({ 9118710042 }, 0.5, 0.06, 0.2), -- a fish goes into the tank
	rebirth = effect({ 9119447936 }, 0.8),

	-- draws
	["draw-fall"] = effect({ 9119448154 }, 0.6),
	["draw-land"] = effect({ 9114586667 }, 0.8),
	["draw-climb"] = effect({ 9125557416 }, 0.6),
	["draw-open"] = effect({ 9120749869 }, 0.7),
	["draw-card"] = effect({ 9126283592 }, 0.35, 0.05, 0.03),
}

return Sounds
