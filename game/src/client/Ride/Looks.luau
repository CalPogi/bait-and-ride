--!strict
-- What the boards, rods and trails of the packs look like, built from plain smooth parts like the first
-- board (see Props), so nothing is uploaded. In the board's space: -Z is the nose, Y up.
-- See them without Studio: python3 tools/looks/render.py

export type Piece = { size: Vector3, color: string, at: CFrame }

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local Looks = {}

-- ---- boards ----
local function builder(): ({ Piece }, (Vector3, string, CFrame) -> ())
	local list: { Piece } = {}
	return list,
		function(size, color, at)
			table.insert(list, { size = size, color = color, at = at })
		end
end

local LONG, WIDE, TALL = 6.7, 2.25, 0.36
-- How wide the body is at z, 0 to 1 of its full width.
local function girth(z: number): number
	return math.sqrt(math.max(0, 1 - (z / (LONG / 2)) ^ 2))
end
-- A band of paint across the body: an oval a little taller than the body, so only its middle shows.
local function band(
	slab: (Vector3, string, CFrame) -> (),
	z: number,
	half: number,
	color: string,
	lift: number
)
	local w = girth(z)
	local up = 1.1 + lift
	local deep = half / math.sqrt(1 - (1 / up) ^ 2)
	slab(V(WIDE * w * (1.02 + lift * 0.3), TALL * w * up, deep * 2), color, CF(0, 0.02, z))
end

local function plain(): { Piece }
	local list, slab = builder()
	slab(V(2.25, 0.36, 6.7), "f2822a", CF(0, 0.02, 0))
	slab(V(2.12, 0.36, 6.5), "ffc42e", CF(0, 0.07, 0))
	slab(V(1.72, 0.32, 5.5), "fff6da", CF(0, 0.115, 0))
	slab(V(1.52, 0.32, 5.15), "ffc42e", CF(0, 0.13, 0))
	slab(V(1.2, 0.3, 0.5), "f2822a", CF(0, 0.155, -1.35))
	slab(V(0.75, 0.3, 1.35), "fff6da", CF(0, 0.158, 1.2)) -- a small fish
	slab(V(0.8, 0.28, 0.34), "fff6da", CF(0, 0.158, 1.95))
	for _, x in { -0.45, 0, 0.45 } do
		slab(
			V(0.12, 0.7, 0.55),
			"f2822a",
			CF(x, -0.25, if x == 0 then 2.5 else 2.1) * A(0.35, 0, 0)
		)
	end
	return list
end

local function clownfish(): { Piece }
	local ORANGE, DEEP, WHITE, BLACK = "ff7a1c", "e85a10", "fffaf2", "2a1a18"
	local list, slab = builder()
	slab(V(WIDE, TALL, LONG), ORANGE, CF(0, 0.02, 0))
	for i, z in { -1.75, 0.1, 1.95 } do
		local half = if i == 2 then 0.4 else 0.3
		band(slab, z, half + 0.08, BLACK, 0)
		band(slab, z + (i - 2) * 0.09, half + 0.02, WHITE, 0.07) -- the body narrows: keep the edge even
	end
	for _, side in { -1, 1 } do
		-- eyes
		slab(V(0.42, 0.42, 0.42), WHITE, CF(side * 0.48, 0.17, -2.55))
		slab(V(0.27, 0.3, 0.27), BLACK, CF(side * 0.52, 0.27, -2.62))
		-- side fins and the two halves of the tail, with black tips
		slab(
			V(0.95, 0.12, 0.62),
			BLACK,
			CF(side * 1.28, 0.02, -0.75) * A(0, side * -0.55, side * 0.25)
		)
		slab(
			V(0.82, 0.14, 0.5),
			ORANGE,
			CF(side * 1.2, 0.03, -0.78) * A(0, side * -0.55, side * 0.25)
		)
		slab(V(0.62, 0.14, 1.25), BLACK, CF(side * 0.42, 0.04, 3.55) * A(0.12, side * 0.55, 0))
		slab(V(0.48, 0.17, 1.05), ORANGE, CF(side * 0.38, 0.05, 3.48) * A(0.12, side * 0.55, 0))
		slab(V(0.12, 0.6, 0.55), DEEP, CF(side * 0.45, -0.25, 2.1) * A(0.35, 0, 0))
	end
	return list
end

local function kraken(): { Piece }
	local DARK, BODY, PINK, LIGHT, GOLD, INK =
		"3a1470", "6d2fc4", "b45cf0", "ff9be0", "ffe14d", "1c0a36"
	local list, slab = builder()
	slab(V(WIDE, TALL, LONG), DARK, CF(0, 0, 0))
	slab(V(2.05, TALL, 6.4), BODY, CF(0, 0.06, 0))
	for _, side in { -1, 1 } do
		-- glowing eyes near the nose
		slab(V(0.44, 0.34, 0.56), INK, CF(side * 0.42, 0.2, -2.3) * A(0, side * 0.35, 0))
		slab(V(0.32, 0.34, 0.42), GOLD, CF(side * 0.42, 0.23, -2.32) * A(0, side * 0.35, 0))
		slab(V(0.09, 0.3, 0.32), INK, CF(side * 0.42, 0.28, -2.33) * A(0, side * 0.35, 0))
		-- a flat tentacle on the deck that runs forward and curls up into a hook
		local x, z, turn = 0.6, 2.5, 0.12
		for i = 0, 9 do
			local u = i / 9
			local fat = 0.62 - 0.36 * u
			local lie = 0.2 * math.sqrt(math.max(0, girth(z) ^ 2 - (x / 1.1) ^ 2))
			slab(V(fat, 0.2, 0.74 - 0.36 * u), PINK, CF(side * x, lie, z) * A(0, side * -turn, 0))
			if i % 2 == 0 then -- suckers
				slab(V(fat, 0.2, fat) * 0.45, LIGHT, CF(side * x, lie + 0.08, z))
			end
			local step = 0.5 - 0.27 * u
			x += math.sin(turn) * step
			z -= math.cos(turn) * step
			turn += if i < 5 then -0.07 else -0.95
		end
		-- a real tentacle that rises from the tail and curls outward
		local p, way = V(side * 0.5, 0.08, 2.7), -0.35
		for i = 0, 9 do
			local u = i / 9
			local fat = 0.56 - 0.34 * u
			slab(V(fat, fat, fat), if i % 3 == 2 then LIGHT else PINK, CF(p))
			way += 0.18 + 0.5 * u
			p += V(side * 0.07, math.sin(way), math.cos(way)) * fat * 0.62
		end
	end
	slab(V(0.12, 0.7, 0.55), DARK, CF(0, -0.25, 2.3) * A(0.35, 0, 0))
	return list
end

local boards: { [string]: () -> { Piece } } = {
	["ride-clownfish-board"] = clownfish,
	["ride-kraken-board"] = kraken,
}
-- Boards without a look of their own share the first one.
function Looks.board(id: string?): { Piece }
	return (id and boards[id] or plain)()
end

-- ---- rods ----
-- The colour of piece i of n, from the grip to the tip, and of the reel.
export type Rod = { piece: (i: number, n: number) -> string, reel: string, line: string? }
local first: Rod = {
	piece = function(i)
		return if i <= 2 then "6b3a1e" elseif i % 3 == 0 then "ffd166" else "b5652b"
	end,
	reel = "5c6b78",
}
local rods: { [string]: Rod } = {
	["rodskin-clownfish"] = {
		piece = function(i)
			return if i <= 2 then "2a1a18" elseif i % 2 == 0 then "fffaf2" else "ff7a1c"
		end,
		reel = "ff7a1c",
	},
	["rodskin-kraken"] = {
		piece = function(i)
			return if i <= 2 then "1c0a36" elseif i % 3 == 0 then "ff9be0" else "7a35d6"
		end,
		reel = "ffe14d",
	},
}
function Looks.rod(id: string?): Rod
	return id and rods[id] or first
end

-- ---- trails ----
export type Trail = { from: string, to: string, drop: string }
local trails: { [string]: Trail } = {
	["trail-ink"] = { from = "2a0f52", to = "a04df0", drop = "3a1470" },
}
function Looks.trail(id: string?): Trail?
	return if id then trails[id] else nil
end

return table.freeze(Looks)
