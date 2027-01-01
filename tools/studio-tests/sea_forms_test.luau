-- The drawn wave for many forms (SeaShape.Form), outside Studio: its mesh must not fold where the wave meets the flat
-- sea, and it must be where the board stands. lune run tools/studio-tests/sea_forms_test.luau
local worst, off, tall, low = math.huge, 0, 0, math.huge
for _, light in { false, true } do
	local stub = require("./sea_stub")("game/src")
	local Pictures, SeaShape = stub.load("client/Sea/Pictures"), stub.load("shared/SeaShape")
	Pictures.light = light
	SeaShape.use(light)
	local Wave = stub.load("client/Sea/Wave")
	local sheet = Wave.sheet -- (the film's own wave folds by 3.6 studs, far behind the rider)
	local NK, FIRST, LAST = sheet.across, SeaShape.FIRST, SeaShape.LAST
	for n = 0, 40 do
		local function pick(a: number): number
			return if n < 16 then n // a % 2 else math.noise(n * 0.77, a * 1.3) + 0.5
		end
		local form = { seed = pick(1), big = pick(2), steep = pick(4), wild = pick(8) }
		if n == 40 then
			form = { seed = 0.5, big = 0.5, steep = 0.5, wild = 0.5 }
		end
		for _, z in { -900, -1400, -2100 } do
			for _, size in { 0.05, 0.4, 1 } do
				local w = { z = z, t = 100 + z * 0.01, lock = 90, size = size, form = form }
				Wave.fill(w, vector.create(80, 30, z + 30), true)
				for j = 1, sheet.rows do
					local base = (j - 1) * NK
					for _, i in { FIRST - 1, LAST } do
						local gap = sheet.at[base + i + 1].x - sheet.at[base + i].x
						worst = math.min(worst, gap)
					end
				end
				for j = 20, sheet.rows - 20, 7 do
					for i = FIRST, LAST, 5 do
						local p = sheet.at[(j - 1) * NK + i]
						local x, y = SeaShape.skin(w, SeaShape.SKIN.Q[j], SeaShape.SKIN.K[i])
						off = math.max(off, math.abs(x - p.x), math.abs(y - p.y))
					end
				end
				if size == 1 then
					local top = 0
					for _, p in sheet.at do
						top = math.max(top, p.y)
					end
					tall, low = math.max(tall, top), math.min(low, top)
				end
			end
		end
	end
end
print(string.format("nearest the wave comes to the flat sea's first column: %.1f studs", worst))
print(string.format("drawn and ridden wave differ by at most %.3f studs", off))
print(string.format("highest point of a whole wave: from %.0f to %.0f studs", low, tall))
assert(worst > -4, "the mesh folds over")
assert(off < 0.01, "the board does not stand on the drawn water")
print("ok")
