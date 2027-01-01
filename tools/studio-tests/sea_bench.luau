-- How long the sea's own sums take a frame, and how much it hands to Roblox, outside Studio:
--   lune run tools/studio-tests/sea_bench.luau [GAME/SRC]     (another folder: an older version to compare with)
-- Full and light, at each level of Sea.save, with and without compiling. What Roblox does with it is not in the time.
local process = require("@lune/process")
local make = require("./sea_stub")
local root = process.args[1] or "game/src"

for _, light in { false, true } do
	for _, compiled in { false, true } do
		local stub = make(root, compiled)
		local Pictures = stub.load("client/Sea/Pictures")
		local SeaShape = stub.load("shared/SeaShape")
		if light then
			if not SeaShape.use then
				continue
			end
			SeaShape.use(true)
			Pictures.light = true
		end
		local function look()
			return { Clone = look, Destroy = function() end }
		end
		Pictures.look, Pictures.water = look, look
		local Calm, Wave = stub.load("client/Sea/Calm"), stub.load("client/Sea/Wave")
		local Sheet = stub.load("client/Sea/Sheet")
		Calm.fill(vector.create(0, 200, 0), 0, true)
		Calm.build({})
		Wave.build({})
		local name = `{if light then "light" else "full"}{if compiled then ", compiled" else ""}`
		for _, sheet in { Calm.sheet, Wave.sheet } do
			local points = 0
			for _, p in sheet.pieces do
				points += #p.index
			end
			if not compiled then
				print(name, `{sheet.rows} x {sheet.across} points, {points} with the seams, {#sheet.pieces} meshes`)
			end
		end
		local function run(what: string, step: (number) -> ())
			for i = 1, 30 do
				step(i)
			end
			stub.count.sent, stub.count.calls = 0, 0
			local times = {}
			for i = 31, 330 do
				local a = os.clock()
				step(i)
				table.insert(times, (os.clock() - a) * 1000)
			end
			local sum = 0
			for _, t in times do
				sum += t
			end
			table.sort(times)
			print(
				string.format(
					"%-16s %-16s %.2f ms a frame, slowest tenth %.2f; %d values in %d calls",
					name,
					what,
					sum / 300,
					times[270],
					stub.count.sent / 300,
					stub.count.calls / 300
				)
			)
		end
		Sheet.look(vector.create(0.1, -0.2, -0.97))
		for level = 0, if Sheet.saving then 2 else 0 do
			Sheet.saving = level
			run(`calm, level {level}`, function(i)
				Calm.step(stub.frame, vector.create(6, 11, -226), 40 + i / 30, false)
			end)
			run(`wave, level {level}`, function(i)
				local w = { z = -900 - i * 3, t = 70 + i / 30, lock = 40, size = 1, tube = 0 }
				Wave.step(stub.frame, w, vector.create(20, 20, w.z + 60), false)
			end)
		end
	end
end
