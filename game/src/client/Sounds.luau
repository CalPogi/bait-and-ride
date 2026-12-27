--!strict
-- Every sound in the game, by the name the code plays it under. The ids are real recordings from Roblox's
-- own audio library, nothing generated and nothing uploaded (see Brain/Design/Sound.md). A sound with no
-- id yet is silent. More than one id: one of them is picked each time, so repeats do not sound copied.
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

local function effect(volume: number, vary: number?, gap: number?): Sound
	return { ids = {}, volume = volume, group = "Effects", vary = vary, gap = gap }
end
local function loop(group: Group, volume: number): Sound
	return { ids = {}, volume = volume, group = group }
end

local Sounds: { [string]: Sound } = {
	-- music: played one after the other
	["music-calm"] = loop("Music", 0.5), -- islands, hub, menus
	["music-ride"] = loop("Music", 0.6), -- hooked, until the fish gives up

	-- always there
	sea = loop("Ambience", 0.5),
	gulls = { ids = {}, volume = 0.25, group = "Ambience", vary = 0.08 },
	waterfall = loop("Ambience", 0.8),
	campfire = loop("Ambience", 0.6),

	-- casting
	cast = effect(0.6, 0.05),
	plop = effect(0.6, 0.06),
	bite = effect(0.8),
	hook = effect(0.7, 0.04),
	["reel-loop"] = loop("Effects", 0.35),
	["tight-loop"] = loop("Effects", 0.4), -- the line is close to breaking

	-- the ride
	["water-loop"] = loop("Effects", 0.45), -- the board on the water, faster with speed
	leap = effect(0.5, 0.05), -- off the dock
	slam = effect(0.8, 0.05), -- onto the board, and back on the water after a ramp
	ramp = effect(0.5, 0.05, 0.3),
	jump = effect(0.6, 0.05),
	dash = effect(0.6, 0.06),
	coin = effect(0.4, nil, 0.03),
	smash = effect(0.8, 0.08),
	bump = effect(0.8, 0.08),
	snap = effect(0.8),
	away = effect(0.6),

	-- the catch
	pull = effect(0.8, 0.05),
	leapout = effect(0.9), -- the fish breaks the surface
	burst = effect(0.9), -- the ball of water bursts
	["win-small"] = effect(0.6), -- Common, Uncommon
	["win-medium"] = effect(0.7), -- Rare, Epic
	["win-big"] = effect(0.8), -- Legendary and up
	card = effect(0.5),

	-- menus
	click = effect(0.35, 0.04, 0.04),
	open = effect(0.35),
	close = effect(0.3),
	coins = effect(0.55, 0.04, 0.2),
	buy = effect(0.55, nil, 0.2),
	notice = effect(0.35, nil, 0.5),
	tank = effect(0.5, 0.06, 0.2), -- a fish goes into the tank
	rebirth = effect(0.8),

	-- draws
	["draw-fall"] = effect(0.6),
	["draw-land"] = effect(0.8),
	["draw-climb"] = effect(0.6),
	["draw-open"] = effect(0.7),
	["draw-card"] = effect(0.35, 0.05, 0.03),
}

return Sounds
