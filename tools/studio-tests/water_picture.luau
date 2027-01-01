-- Runs Sea/Pictures.water outside Studio, to check it against what water/draw.py draws for the previews:
--   lune run tools/studio-tests/water_picture.luau RAW LEVELS   RAW holds look0 and lookR unpacked; writes RAW/outX
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local dir = process.args[1]

local src = fs.readFile("game/src/client/Sea/Pictures.luau")
local start = assert(src:find("local since = 0", 1, true))
src = src:sub(start)
local from = assert(src:find("local function raw(", 1, true))
local to = assert(src:find("Pictures.raw = raw", 1, true))
src = "local Pictures = { GLOW = 0.47, BUSY = 1e9 }\n" .. src:sub(1, from - 1) .. "local raw = RAW\n" .. src:sub(to)

local AssetService = {
	CreateEditableImage = function(_, o)
		return {
			WritePixelsBuffer = function(self, _, _, b)
				self.pixels = b
			end,
			size = o.Size.X,
		}
	end,
	CreateSurfaceAppearanceAsync = function(_, look)
		look.Clone = function(self)
			return self
		end
		return look
	end,
}
local Pictures = luau.load(src, {
	environment = setmetatable({
		AssetService = AssetService,
		RAW = function(name)
			return buffer.fromstring(fs.readFile(dir .. "/" .. name))
		end,
		Content = {
			fromObject = function(x)
				return x
			end,
		},
		Enum = { AlphaMode = { Overlay = 1 } },
		Vector2 = {
			zero = 0,
			new = function(x, y)
				return { X = x, Y = y }
			end,
		},
	}, { __index = getfenv() }),
})()
for level in process.args[2]:gmatch(".") do
	local t = os.clock()
	local look = Pictures.water(level)
	fs.writeFile(dir .. "/out" .. level, buffer.tostring(look.ColorMap.pixels))
	print(level, `{math.round((os.clock() - t) * 1000)} ms`)
end
