-- Checks the wave ride's plans, without Studio:  luau tools/studio-tests/ride_plan.luau  (from the repo)
-- Every ride must be different, have a way through, and be lost by someone who does nothing or holds one key.
local Surf = require("../../game/src/shared/Surf") :: any
local Fight = require("../../game/src/shared/Fight") :: any
local SPEED, CLIMB = Surf.RULES.speed, Surf.RULES.climb
for _, level in { "easy", "medium", "hard" } do
	local orders, different, count, tight, dry = {}, 0, {}, 9, 0
	local shortest, longest = 999, 0
	for i = 1, 400 do
		local luck = Fight.luck(i * 77 + 5)
		local hard = luck()
		local plan = Surf.plan(level, hard, luck, 315)
		local key = table.concat(plan.kinds, " ")
		dry += if #plan.foams == 0 then 1 else 0
		different += if orders[key] then 0 else 1
		orders[key] = true
		for _, k in plan.kinds do
			count[k] = (count[k] or 0) + 1
		end
		shortest, longest = math.min(shortest, plan.far / SPEED), math.max(longest, plan.far / SPEED)
		for n, f in plan.foams do
			assert(f.r + f.long < 315 + plan.far, "white water after the end")
			assert(f.low + f.turn > -0.001 and f.top + f.turn < 1.001, "the way past is off the wall")
			local b = plan.foams[n + 1]
			if b and not f.split and not b.split and b.r > f.r + f.long + 1 then
				-- spare seconds to get from one way past into the next
				local top, low = f.top + f.turn, f.low + f.turn
				local way = math.max(0, b.low - low, top - b.top)
				tight = math.min(tight, (b.r - f.r - f.long) / SPEED / (1 + Surf.LEVELS[level].rush) - math.max(0, way - (top - low)) / CLIMB)
			end
			for _, lane in plan.lanes do
				assert(f.r + f.long < lane.r or f.r > lane.to, "white water in the tube")
			end
		end
	end
	local lost = {}
	for _, key in { 0, -1, 1 } do
		local n = 0
		for i = 1, 100 do
			local luck = Fight.luck(i * 31 + 2)
			local w = Surf.new(level, luck(), luck, 315)
			while not w.over do
				w:step(key)
				assert(w.steps < 120 * 80, "never ends")
			end
			n += if w.over == "hearts" then 1 else 0
		end
		table.insert(lost, `{n}%`)
	end
	local parts = {}
	for k, n in count do
		table.insert(parts, string.format("%s %.1f", k, n / 400))
	end
	table.sort(parts)
	print(string.format("%-7s %d different orders in 400 rides; a ride has %s; %.0f to %.0f s at the first speed; least spare time %.2f s; %d without white water",
		level, different, table.concat(parts, ", "), shortest, longest, tight, dry))
	print(`        lost by doing nothing, holding left, holding right: {table.concat(lost, ", ")}`)
end
