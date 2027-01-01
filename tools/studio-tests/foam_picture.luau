-- Draws the foam of the board's trail and of the "?"'s streams outside Studio (Sea/Pictures.foam), as plain bytes:
--   lune run tools/studio-tests/foam_picture.luau OUT   then OUT-white.bin and OUT-blue.bin hold, for each dot of
--   256 x 512, how thick the foam is, and after all of those how white.
local fs = require("@lune/fs")
local process = require("@lune/process")

local code = fs.readFile("game/src/client/Sea/Pictures.luau")
local from = assert(code:find("local WIDE, LONG = 256, 512", 1, true))
local to = assert(code:find("-- blue: for the streams", 1, true))
local luau = require("@lune/luau")
local head = [[
local Pictures = { breathe = function() end }
local Random = { new = function(seed)
	local s = seed
	return { NextNumber = function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end }
end }
]]
local load = luau.load(head .. code:sub(from, to - 1) .. "\nreturn Pictures.foam, Pictures.torrent")
local make, torrent = load()
for name, blue in { white = false, blue = true } do
	local t = os.clock()
	local thick, pale = make(blue)
	print(name, `{math.round((os.clock() - t) * 1000)} ms`)
	fs.writeFile(process.args[1] .. "-" .. name .. ".bin", buffer.tostring(thick) .. buffer.tostring(pale))
end
do
	local thick, pale = torrent()
	fs.writeFile(process.args[1] .. "-column.bin", buffer.tostring(thick) .. buffer.tostring(pale)) -- 256 x 256
end
