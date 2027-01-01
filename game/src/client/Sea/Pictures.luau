--!strict
--!native
-- The sea's pictures, drawn on the player's device when they join: nothing is uploaded. They come packed in
-- Data/ (made by tools/sea/pack.py). Needs "Allow Mesh / Image APIs" in the experience's settings: without it
-- Roblox hands out pictures that show as a magenta checkerboard.

local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

local DATA = script.Parent.Data

local Pictures = {}

Pictures.light = false -- the light sea: pictures half as wide, and fewer of them

Pictures.BUSY = 0.014 -- seconds of work in one frame; less once the sea can be seen (Sea.start)

-- The water's colours are painted for bright shade (ambient light 236). The islands need less (Sea.light: 165),
-- so the water adds the rest itself. Dimmer light there, more here: white foam should come out at about 235.
Pictures.GLOW = 0.47

local since = 0
-- Lets a frame through when this one has had its share of work.
function Pictures.breathe()
	if os.clock() - since > Pictures.BUSY then
		task.wait()
		since = os.clock()
	end
end

local function raw(name: string): buffer
	local parts, i = {}, 1
	while true do
		local part = DATA:FindFirstChild(name .. "_" .. i)
		if not part then
			break
		end
		parts[i] = (require :: any)(part)
		i += 1
	end
	assert(#parts > 0, "no picture data: " .. name)
	local packed = EncodingService:Base64Decode(buffer.fromstring(table.concat(parts)))
	return EncodingService:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
end
Pictures.raw = raw

-- fill(i) gives a pixel as one number, 0xAABBGGRR.
local function draw(w: number, h: number, fill: (number) -> number): EditableImage
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
	assert(image, "no memory left for the sea's pictures")
	local out = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		for i = y * w, y * w + w - 1 do
			buffer.writeu32(out, i * 4, fill(i))
		end
		Pictures.breathe()
	end
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), out)
	return image
end

-- A sky and a ParticleEmitter only draw pictures that can no longer be changed.
local function still(image: EditableImage): Content
	local result, content = (AssetService :: any):CreateDataModelContentAsync(
		Content.fromObject(image)
	)
	image:Destroy()
	assert(typeof(content) == "Content", "no fixed picture: " .. tostring(result))
	return content
end

-- The levels of water. 0: open water with foam lace. a to n: the same at half its size, in steps nobody sees: first
-- the lace goes (a to e, CLEAN steps), then the ripples turn green and weaker where light comes through the wave.
-- E to N: the same on the big wave, where the ripples' long streaks turn to lie along the crest, with points of sun.
-- p, q, r: open water below the sun, with more and more of them: Roblox dims the points' own colours to about three
-- quarters, only the picture can shine white.
-- x, w, y, z: clean water further and further out. Roblox does not smooth these pictures with distance, so far
-- ripples would flicker as grey grain: here they are averaged, z to one even colour.
-- 1, 2, 3: more and more white water, T: the tube's wall.
Pictures.GREENS = "abcdefghijklmn"
Pictures.CLEAN = 5
Pictures.FAR = { x = 128, w = 64, y = 32, z = 4 }
-- Averaged ripples cover everything evenly and would dim the sun's path. So they are this much thinner there, and the
-- points' own colours make up for it (Pictures.level).
Pictures.THIN = { y = 0.3, z = 0.3 } :: { [string]: number }
Pictures.BLOTS = 0.55 -- how dark the patches in the green are
Pictures.SUNNY = { p = 0.05, q = 0.18, r = 0.42, v = 0.6 } :: { [string]: number } -- how much of it glitters
-- u: 0 navy to 1 green. Gives the dark ripple's colour and how strong the ripples are.
local function tint(u: number): (number, number, number, number)
	return 3 + 8 * u, 11 + 84 * u, 40 + 58 * u, 1 - 0.88 * u
end
local function ripples(level: string): (number, number, number, number, number)
	local step = if Pictures.FAR[level] or Pictures.SUNNY[level]
		then Pictures.CLEAN
		else string.find(Pictures.GREENS, string.lower(level), 1, true) or 0
	local u = math.max(0, step - Pictures.CLEAN) / (#Pictures.GREENS - Pictures.CLEAN)
	local r, g, b, much = tint(u)
	return r, g, b, much, 1 - math.min(1, step / Pictures.CLEAN)
end
-- The pictures go green in steps, and the steps showed as straight edges on the face. So each point's own colour
-- makes up for the rest: colour * the number + the vector, and the water is on average what a picture made for
-- exactly this u would give.
local COVER = 0.685 -- how much of the picture the ripples cover on average (the mean of lookR.png)
function Pictures.level(level: string, u: number): (number, any)
	local r, g, b, much = tint(u)
	local r0, g0, b0, much0 = ripples(level)
	much, much0 = much * COVER, much0 * COVER * (Pictures.THIN[level] or 1)
	local rest = 255 * (1 - much0)
	return (1 - much) / (1 - much0),
		vector.create(
			(r * much - r0 * much0) / rest,
			(g * much - g0 * much0) / rest,
			(b * much - b0 * much0) / rest
		)
end
-- Which picture lies below the sun, at a place x and z from the camera (z < 0 is ahead), or nil.
local SUNWARD = math.atan(0.62) -- Sky.SUN
function Pictures.sunny(x: number, z: number): string?
	local away = math.sqrt(x * x + z * z)
	if z >= 0 or away < 24 or away > 1500 then
		return nil
	end
	-- as wide as the sun at the horizon, wider close by
	local t = math.abs(math.atan2(x, -z) - SUNWARD) / (0.07 + 7 / (away + 14))
	t += 0.3 * math.sin(x * 12.9 + z * 78.2) -- ragged, or the steps show as straight edges
	return if t < 0.55
		then (if away > 260 then "v" else "r")
		elseif t < 1 then "q"
		elseif t < 1.7 then "p"
		else nil
end
-- How far out which of them lies. away: studs from the camera's usual place.
function Pictures.far(away: number): string?
	return if away > 900
		then "z"
		elseif away > 560 then "y"
		elseif away > 360 then "w"
		elseif away > 200 then "x"
		else nil
end
-- The light sea has one picture where the full one has two or three: of the lace, the glitter, the green and the foam.
local PICK: { [string]: string } = {}
for to, from in
	{
		["0"] = "a",
		c = "b",
		e = "dp",
		q = "rv",
		w = "x",
		z = "y",
		G = "FH",
		J = "IK",
		M = "LN",
		["1"] = "2",
	}
do
	for one in string.gmatch(from, ".") do
		PICK[one] = to
	end
end
function Pictures.pick(level: string): string
	return if Pictures.light then PICK[level] or level else level
end

-- A picture of half the width and height; planes: how many lie one after the other in it.
local function halve(b: buffer, planes: number): buffer
	local n = math.sqrt(buffer.len(b) / planes)
	local m = n / 2
	local out = buffer.create(m * m * planes)
	for plane = 0, planes - 1 do
		for y = 0, m - 1 do
			local from, to = plane * n * n + 2 * y * n, plane * m * m + y * m
			for x = 0, m - 1 do
				local i = from + 2 * x
				buffer.writeu8(
					out,
					to + x,
					(
						buffer.readu8(b, i)
						+ buffer.readu8(b, i + 1)
						+ buffer.readu8(b, i + n)
						+ buffer.readu8(b, i + n + 1)
					) // 4
				)
			end
			Pictures.breathe()
		end
	end
	return out
end
local function source(name: string, planes: number): buffer
	local b = raw(name)
	return if Pictures.light then halve(b, planes) else b
end
local small: buffer? = nil
local function halved(): buffer
	local out = small or halve(source("look0", 2), 2)
	small = out
	return out
end

local calm: buffer? = nil
local function ripple(): buffer
	local out = calm or source("lookR", 1)
	calm = out
	return out
end

-- Two soft patterns for all the pictures of ripples, a byte each: where the points of sun gather, and the dark
-- patches in the green.
local TAU = math.pi * 2
local patterns: buffer? = nil
local function patchy(n: number): buffer
	local known = patterns
	if known then
		return known
	end
	local out = buffer.create(n * n * 2)
	local sin = math.sin
	for v = 0, n - 1 do
		local y = v / n * TAU
		for h = 0, n - 1 do
			local x = h / n * TAU
			local sun = sin(x * 2 + 1.3 * sin(y * 3)) * sin(y * 2 + 1.1 * sin(x * 3 + 2))
				+ 0.5 * sin(x * 7 + 2 * sin(y * 5)) * sin(y * 6 + x)
			-- x runs up the wave and y along it, where the face is seen at a low angle: twice as short, or they
			-- turn into streaks
			local dark = sin(x + 1.5 * sin(y * 3 + 1) + 0.6 * sin(x * 2 + y * 4))
					* sin(y * 4 + 1.4 * sin(x * 2) + 0.5 * sin(x * 3 - y * 3))
				+ 0.35 * sin(x * 3 + 2 * sin(y * 5 + 1)) * sin(y * 7 + 2 * sin(x * 3))
			local i = (v * n + h) * 2
			buffer.writeu8(out, i, math.clamp((sun + 1.2) / 2.4, 0, 1) * 255 // 1)
			buffer.writeu8(out, i + 1, math.clamp((dark + 1.2) / 2.4, 0, 1) * 255 // 1)
		end
		Pictures.breathe()
	end
	patterns = out
	return out
end

-- shade 0 is a dark ripple, 1 is white foam. Where the picture is see-through the sheet's own colour comes out.
type Look = { look: SurfaceAppearance, images: { EditableImage } }
local looks: { [string]: Look } = {}
function Pictures.look(level: string): SurfaceAppearance
	local known = looks[level]
	if known then
		return known.look:Clone()
	end
	local cr, cg, cb, much, lace = ripples(level)
	local b = if lace < 1 then halved() else source("look" .. level, 2)
	local n = math.sqrt(buffer.len(b) / 2)
	local all = n * n
	local color: { [number]: number } = {}
	for s = 0, 255 do
		local c = s / 255
		color[s] = bit32.bor(
			math.round(cr + (243 - cr) * c),
			bit32.lshift(math.round(cg + (242 - cg) * c), 8),
			bit32.lshift(math.round(cb + (238 - cb) * c), 16)
		)
	end
	-- where there is less lace, the ripples under it show: laid over each other here, lace on ripples
	local under = if lace < 1 then ripple() else nil
	local turned = if level ~= string.lower(level) and level ~= "T" then 1 - lace else 0
	local image
	local size = Pictures.FAR[level]
	if size then
		local wide, thin = n // size, Pictures.THIN[level] or 1
		image = draw(size, size, function(i)
			local sum, from = 0, (i // size) * wide * n + (i % size) * wide
			for y = 0, wide - 1, math.max(1, wide // 16) do
				for x = 0, wide - 1, math.max(1, wide // 16) do
					sum += buffer.readu8(under :: buffer, from + y * n + x)
				end
			end
			return bit32.bor(color[0], bit32.lshift(sum * thin // math.min(wide, 16) ^ 2, 24))
		end)
	elseif under and lace == 0 then -- most of them: only ripples
		-- the brightest places between the ripples catch the sun, more in some patches than in others
		local u = (1 - much) / 0.88 -- how green
		local sunny = if Pictures.light and level == "q"
			then 0.24
			else Pictures.SUNNY[level] or (if turned > 0 then 0.03 + 0.06 * (1 - u) else 0)
		local SHARP = 24 -- steps of patchiness
		local low: { [number]: number } = {}
		local shine: { [number]: number } = {}
		for a = 0, 255 do
			low[a] = a * much
			for k = 0, SHARP do
				local cover = math.clamp(
					sunny * (if turned > 0 then 2.6 * (k / SHARP) ^ 2 else 0.5 + k / SHARP),
					0,
					0.9
				)
				shine[a * 32 + k] = if cover > 0.004
					then math.clamp((1 - a / 230 - (1 - cover) ^ 3.2) / 0.3, 0, 1)
					else 0
			end
		end
		local patches = patchy(n)
		-- the green has soft dark clouds, fewer where it is brightest
		local blots = if turned > 0 and u > 0
			then Pictures.BLOTS * math.min(1, u * 4) * (1 - 0.45 * u)
			else 0
		local pr, pg, pb = tint(u * 0.3)
		image = draw(n, n, function(i)
			local k = buffer.readu8(patches, i * 2) / 255 * SHARP // 1
			local at = if turned > 0 then (i % n) * n + i // n else i
			local dark = low[buffer.readu8(under, at)]
			-- the points are half as large as the ripples
			local g = shine[buffer.readu8(under, (at // n * 2 % n) * n + at * 2 % n) * 32 + k]
			if blots > 0 and g < 0.5 then
				local grain = buffer.readu8(under, at)
				local d = (buffer.readu8(patches, i * 2 + 1) / 255 - 0.45 + grain / 255 * 0.05)
					/ 0.5
				d = math.clamp(d, 0, 1)
				d = d * d * (3 - 2 * d) * blots
				if d > 0 then
					local a = dark + (math.max(dark, 150 + grain * 0.35) - dark) * d
					return bit32.bor(
						(cr + (pr - cr) * d) // 1,
						bit32.lshift((cg + (pg - cg) * d) // 1, 8),
						bit32.lshift((cb + (pb - cb) * d) // 1, 16),
						bit32.lshift(a // 1, 24)
					)
				end
			end
			if g == 0 then
				return bit32.bor(color[0], bit32.lshift(dark // 1, 24))
			end
			return bit32.bor(
				(cr + (255 - cr) * g) // 1,
				bit32.lshift((cg + (248 - cg) * g) // 1, 8),
				bit32.lshift((cb + (232 - cb) * g) // 1, 16),
				bit32.lshift(math.max(dark, 255 * g) // 1, 24)
			)
		end)
	else
		image = draw(n, n, function(i)
			local shade, alpha = buffer.readu8(b, i), buffer.readu8(b, all + i)
			if under then
				local low = buffer.readu8(under, i)
				if turned > 0 then
					low += (buffer.readu8(under, (i % n) * n + i // n) - low) * turned
				end
				low *= much
				local over = if shade < 60 then 0 else alpha * lace
				alpha = over + low * (1 - over / 255)
				shade = if alpha > 1 then (shade * over / alpha) // 1 else 0
				alpha = alpha // 1
			end
			return bit32.bor(color[shade], bit32.lshift(alpha, 24))
		end)
	end
	local matte = draw(4, 4, function()
		return 0xffffffff
	end)
	local look = (AssetService :: any):CreateSurfaceAppearanceAsync({
		ColorMap = Content.fromObject(image),
		RoughnessMap = Content.fromObject(matte), -- the glitter is painted, so it also shows at low graphics
		EmissiveMask = Content.fromObject(matte),
	})
	look.EmissiveStrength = Pictures.GLOW
	look.AlphaMode = Enum.AlphaMode.Overlay
	looks[level] = { look = look, images = { image, matte } }
	return look:Clone()
end
-- For others than the sheets, who keep it for good.
local lent: { [string]: Look } = {}
function Pictures.water(level: string): SurfaceAppearance
	local look = Pictures.look(level)
	lent[level] = looks[level]
	return look
end

-- The pictures everything is made from, unpacked: about 20 MB that nobody needs once the sea is there.
function Pictures.rest()
	small, calm, patterns = nil, nil, nil
end

-- From now on the light sea's pictures are made. Returns what gives the old ones' memory back, all but those in
-- `keep`: call it once their sheets are gone.
function Pictures.lighten(): (keep: { [string]: boolean }?) -> ()
	local old = looks
	looks = {}
	Pictures.light = true
	Pictures.rest()
	return function(keep)
		for level, l in old do
			if not (keep and keep[level]) and lent[level] ~= l then
				for _, image in l.images do
					image:Destroy()
				end
				l.look:Destroy()
				old[level] = nil
			end
		end
	end
end

-- One side of the painted sky: its pixels, and its width.
function Pictures.side(name: string): (buffer, number)
	local b = raw("sky" .. name)
	local n = math.sqrt(buffer.len(b) / 3)
	for plane = 0, 2 do
		for y = 0, n - 1 do
			local at, v = (plane * n + y) * n, 0
			for x = at, at + n - 1 do
				v = (v + buffer.readu8(b, x)) % 256
				buffer.writeu8(b, x, v)
			end
			Pictures.breathe()
		end
	end
	return b, n
end
-- turned: a quarter turn, which the top needs.
function Pictures.sky(b: buffer, n: number, turned: boolean): Content
	local all = n * n
	return still(draw(n, n, function(i)
		if turned then
			i = (i % n) * n + n - 1 - i // n
		end
		return bit32.bor(
			buffer.readu8(b, i),
			bit32.lshift(buffer.readu8(b, all + i), 8),
			bit32.lshift(buffer.readu8(b, 2 * all + i), 16),
			0xff000000
		)
	end))
end

local puff: Content? = nil
function Pictures.puff(): Content
	local known = puff
	if known then
		return known
	end
	local b = raw("puff")
	local out = still(draw(128, 128, function(i)
		return bit32.bor(0xffffff, bit32.lshift(buffer.readu8(b, i), 24))
	end))
	puff = out
	return out
end

-- The film's foam (tools/mockup/surf/ocean.js, Wake; catch/burst.js, the streams), painted from noise that
-- repeats along the trail, so that the picture has no seam. Pictures.foam
-- needs nothing of Roblox but Random: tools/studio-tests/foam_picture.luau draws it outside Studio.
local WIDE, LONG = 256, 512
local function smooth(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

type Grid = { number }
type Octave = { across: number, along: number, weight: number, grid: Grid }
local function clouds(dice: Random, across: number, along: number): { Octave }
	local list = {}
	for k, weight in { 0.48, 0.26, 0.16, 0.10 } do
		local w, l = across * 2 ^ (k - 1), along * 2 ^ (k - 1)
		local grid = table.create(w * l, 0)
		for i = 1, w * l do
			grid[i] = dice:NextNumber()
		end
		list[k] = { across = w, along = l, weight = weight, grid = grid }
	end
	return list
end
local function thickness(list: { Octave }, u: number, v: number): number
	local sum = 0
	for _, o in list do
		local w, l, grid = o.across, o.along, o.grid
		local x, y = u * w, v * l
		local i, j = x // 1, y // 1
		local a, b = x - i, y - j
		a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
		local i0, i1, j0, j1 = i % w + 1, (i + 1) % w + 1, j % l * w, (j + 1) % l * w
		local near = grid[j0 + i0] * (1 - a) + grid[j0 + i1] * a
		local far = grid[j1 + i0] * (1 - a) + grid[j1 + i1] * a
		sum += (near * (1 - b) + far * b) * o.weight
	end
	return sum
end

type Holes = { across: number, along: number, x: Grid, y: Grid, size: Grid }
local function punched(
	dice: Random,
	across: number,
	along: number,
	keep: number,
	big: number
): Holes
	local h: Holes = { across = across, along = along, x = {}, y = {}, size = {} }
	for i = 1, across * along do
		h.x[i], h.y[i] = 0.2 + 0.6 * dice:NextNumber(), 0.2 + 0.6 * dice:NextNumber()
		local size = big * (0.35 + 0.65 * dice:NextNumber())
		h.size[i] = if dice:NextNumber() < keep then size else -1
	end
	return h
end
-- Over 0 inside a hole.
local function open(h: Holes, u: number, v: number): number
	local x, y = u * h.across, v * h.along
	local i, j = x // 1, y // 1
	local best = -9
	for dj = -1, 1 do
		local row = (j + dj) % h.along * h.across
		for di = -1, 1 do
			local n = row + (i + di) % h.across + 1
			if h.size[n] > 0 then
				local dx, dy = i + di + h.x[n] - x, j + dj + h.y[n] - y
				best = math.max(best, h.size[n] - math.sqrt(dx * dx + dy * dy))
			end
		end
	end
	return best
end

-- How thick the foam lies at each dot, and how white it is, 0 to 255.
function Pictures.foam(blue: boolean?): (buffer, buffer, number, number)
	local dice = Random.new(if blue then 21 else 7)
	local large = if blue then clouds(dice, 7, 5) else clouds(dice, 4, 12)
	local fine = if blue then clouds(dice, 14, 12) else clouds(dice, 8, 24)
	local gaps, pores = punched(dice, 3, 9, 0.3, 0.42), punched(dice, 8, 22, 0.45, 0.42)
	local thick, pale = buffer.create(WIDE * LONG), buffer.create(WIDE * LONG)
	for y = 0, LONG - 1 do
		for x = 0, WIDE - 1 do
			local u, v = x / WIDE, y / LONG
			local side = math.abs(u * 2 - 1)
			local a, b = thickness(large, u, v), thickness(fine, u, v)
			local foam, tone
			if blue then
				foam = smooth(0, 0.25, (1 - side) * 1.5 - 0.9 * b + 0.15)
				tone = smooth(0.44, 0.6, 0.6 * a + 0.4 * b + 0.06 * (0.5 - side))
			else
				foam = smooth(0, 0.16, 1.12 - side - 0.75 * b)
				tone = 0
				if foam > 0 then
					local p, q = u + 0.1 * (a - 0.5), v + 0.05 * (b - 0.5)
					local hole =
						math.max(open(gaps, p, q), 0.45 * open(pores, p + 0.05 * (b - 0.5), q))
					foam *= 1 - smooth(-0.02, 0.05, hole + 0.12 * (b - 0.5))
					tone = math.clamp(
						0.35 + 1.5 * (a - 0.3) + 0.9 * (b - 0.45) - 0.5 * smooth(-0.12, 0, hole),
						0,
						1
					)
				end
			end
			buffer.writeu8(thick, y * WIDE + x, math.round(foam * 255))
			buffer.writeu8(pale, y * WIDE + x, math.round(tone * 255))
		end
		if y % 2 == 1 then
			Pictures.breathe()
		end
	end
	return thick, pale, WIDE, LONG
end

-- The torn water of the whirlpool: white blots, long in the way the water runs. It repeats
-- both ways, so it goes right round the column without a seam. How much foam, and how white it is, 0 to 255.
local SQUARE = 256
function Pictures.torrent(): (buffer, buffer, number)
	local dice = Random.new(33)
	local large, fine = clouds(dice, 20, 9), clouds(dice, 29, 13)
	local thick, pale = buffer.create(SQUARE * SQUARE), buffer.create(SQUARE * SQUARE)
	for y = 0, SQUARE - 1 do
		for x = 0, SQUARE - 1 do
			local u, v = x / SQUARE, y / SQUARE
			local a, b = thickness(large, u, v), thickness(fine, u, v)
			local sum = 0.62 * a + 0.38 * b
			buffer.writeu8(thick, y * SQUARE + x, math.round(255 * smooth(0.42, 0.48, sum)))
			buffer.writeu8(pale, y * SQUARE + x, math.round(255 * smooth(0.44, 0.54, sum)))
		end
		if y % 2 == 1 then
			Pictures.breathe()
		end
	end
	return thick, pale, SQUARE
end

-- blue: for the streams of the "?", half green blue water, half white.
function Pictures.wake(blue: boolean?): SurfaceAppearance
	local thick, pale = Pictures.foam(blue)
	local look = (AssetService :: any):CreateSurfaceAppearanceAsync({
		ColorMap = Content.fromObject(draw(WIDE, LONG, function(i)
			local v = buffer.readu8(pale, i) / 255
			-- blue grey where it is thin, warm white where it is thick
			local r, g, b = 150 + 96 * v, 166 + 75 * v, 186 + 44 * v
			if blue then
				r, g, b = 22 + 222 * v, 120 + 129 * v, 140 + 112 * v
			end
			return bit32.bor(
				math.round(r),
				bit32.lshift(math.round(g), 8),
				bit32.lshift(math.round(b), 16),
				bit32.lshift(buffer.readu8(thick, i), 24)
			)
		end)),
		EmissiveMask = Content.fromObject(draw(WIDE, LONG, function(i)
			-- thin foam glows less, or all of it turns flat white
			local m = (if blue then 12 else 18)
				+ (if blue then 80 else 52) * buffer.readu8(pale, i) // 255
			return bit32.bor(m, bit32.lshift(m, 8), bit32.lshift(m, 16), 0xff000000)
		end)),
	})
	look.EmissiveStrength = Pictures.GLOW
	look.AlphaMode = Enum.AlphaMode.Transparency
	return look
end

-- The torrent on a mesh; see-through between the blots.
function Pictures.column(): SurfaceAppearance
	local thick, pale, n = Pictures.torrent()
	local look = (AssetService :: any):CreateSurfaceAppearanceAsync({
		ColorMap = Content.fromObject(draw(n, n, function(i)
			local v = buffer.readu8(pale, i) / 255
			return bit32.bor(
				math.round(96 + 159 * v),
				bit32.lshift(math.round(176 + 79 * v), 8),
				bit32.lshift(math.round(204 + 51 * v), 16),
				bit32.lshift(buffer.readu8(thick, i), 24)
			)
		end)),
	})
	look.AlphaMode = Enum.AlphaMode.Transparency
	return look
end

return Pictures
