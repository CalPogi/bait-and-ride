--!strict
--!native
-- The sea's pictures, drawn on the player's device when they join: nothing is uploaded. They come packed in
-- Data/ (made by tools/sea/pack.py). Needs "Allow Mesh / Image APIs" in the experience's settings: without it
-- Roblox hands out pictures that show as a magenta checkerboard.

local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

local DATA = script.Parent.Data
local BUSY = 0.006 -- seconds of work in one frame

local Pictures = {}

-- The water's colours are painted for bright shade (ambient light 236). The islands need less (Sea.light: 165),
-- so the water adds the rest itself. Dimmer light there, more here: white foam should come out at about 235.
Pictures.GLOW = 0.47

local since = 0
-- Lets a frame through when this one has had its share of work.
function Pictures.breathe()
	if os.clock() - since > BUSY then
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

-- The dark ripples: their colour and how much of them is drawn. Navy, and weaker where green shines through the
-- wave: F, G and C are one picture, so that green goes over into navy in steps nobody sees.
local NAVY = { 3, 11, 40, 1 }
local TINT: { [string]: { number } } =
	{ F = { 3, 14, 43, 0.79 }, G = { 3, 28, 54, 0.64 }, C = { 4, 50, 70, 0.42 } }

-- shade 0 is a dark ripple, 1 is white foam. Where the picture is see-through the sheet's own colour comes out.
local looks: { [string]: SurfaceAppearance } = {}
function Pictures.water(level: string): SurfaceAppearance
	local known = looks[level]
	if known then
		return known:Clone()
	end
	local b = raw("look" .. (if TINT[level] then "C" else level))
	local dark = TINT[level] or NAVY
	local n = math.sqrt(buffer.len(b) / 2)
	local all = n * n
	local color: { [number]: number } = {}
	for s = 0, 255 do
		local c = s / 255
		color[s] = bit32.bor(
			math.round(dark[1] + (243 - dark[1]) * c),
			bit32.lshift(math.round(dark[2] + (242 - dark[2]) * c), 8),
			bit32.lshift(math.round(dark[3] + (238 - dark[3]) * c), 16)
		)
	end
	local image = draw(n, n, function(i)
		local shade, alpha = buffer.readu8(b, i), buffer.readu8(b, all + i)
		if shade < 60 then
			alpha = alpha * dark[4] // 1
		end
		return bit32.bor(color[shade], bit32.lshift(alpha, 24))
	end)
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
	looks[level] = look
	return look:Clone()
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

function Pictures.puff(): Content
	local b = raw("puff")
	return still(draw(128, 128, function(i)
		return bit32.bor(0xffffff, bit32.lshift(buffer.readu8(b, i), 24))
	end))
end

function Pictures.wake(): SurfaceAppearance
	local a, w = raw("wakeA"), raw("wakeW")
	local look = (AssetService :: any):CreateSurfaceAppearanceAsync({
		ColorMap = Content.fromObject(draw(256, 512, function(i)
			local v = buffer.readu8(w, i)
			return bit32.bor(
				v,
				bit32.lshift(v, 8),
				bit32.lshift(v, 16),
				bit32.lshift(buffer.readu8(a, i), 24)
			)
		end)),
		EmissiveMask = Content.fromObject(draw(4, 4, function()
			return 0xffffffff
		end)),
	})
	look.EmissiveStrength = Pictures.GLOW
	look.AlphaMode = Enum.AlphaMode.Transparency
	return look
end

return Pictures
