-- Checks that the fight is fair, without Studio:  luau tools/studio-tests/fight_test.luau  (from the repo)
-- Each kind of made-up player rides 300 times on every level. Also checks that a packed ride replays the same.
local Fight = require("../../game/src/shared/Fight") :: any
local R, KINDS = Fight.RULES, Fight.KINDS
local function lim(x, a, b)
	return math.max(a, math.min(b, x))
end
-- late: seconds behind; sure: how high in the gold it lets the tension go; dodge: how many blocks it goes round
local function bot(o)
	local late, sure, dodge = o.late or 0.12, o.sure or 0.7, o.dodge or 1
	local ramps, answer = o.ramps ~= false, o.answer ~= false
	local on, was, back, any, seen = false, 0, late, Fight.luck(o.seed), {}
	return function(s)
		local e = s.log[#s.log]
		local dir = if e then e.dashDir else 0
		if dir ~= was then
			was = dir
			back = late * (0.7 + 0.9 * any())
		end
		local p = s.log[math.max(1, #s.log - math.round(back * 120))]
			or { T = 0.3, dashDir = 0, dashRun = false, fx = 0, low = 0.62, high = 0.86 }
		local top = p.low + (p.high - p.low) * sure
		if p.T > top or (answer and p.dashRun and not s.f and p.T > 0.5) then
			on = false
		elseif p.T < top - 0.11 then
			on = true
		end
		local q = nil
		if ramps then
			for _, k in s.ramps do
				if k.base > s.r and k.base - s.r < 105 then
					q = k
					break
				end
			end
		end
		local aim = if q then q.x elseif answer and p.dashDir ~= 0 then p.fx + p.dashDir * 9 else p.fx * 0.6
		if not s.f then
			for _, b in s.blocks do
				seen[b] = seen[b] or any()
				local dt = (b.r - s.r) / s.v
				if seen[b] > dodge or dt < 0.05 or dt > 1.25 - late then
					continue
				end
				local ox, w = Fight.blockX(b, s.t + dt), b.clear + 1.9
				if math.abs(aim - ox) < w or math.abs(s.x - ox) < w then
					local to = ox + (if s.x + aim * 0.3 > ox then w else -w)
					if math.abs(to) > 18 then
						to = 2 * ox - to
					end
					for _, b2 in s.blocks do
						if b2 ~= b and math.abs(b2.r - b.r) < 12 then
							to = (ox + Fight.blockX(b2, s.t + dt)) / 2
							break
						end
					end
					aim = to
					break
				end
			end
		end
		local d = aim - s.x - s.vx * 0.12
		return if math.abs(d) < 0.9 then 0 else lim(d / 3, -1, 1), on
	end
end
local players = {
	{ "does nothing", function() return function() return 0, false end end },
	{ "holds reel all the time", function() return function() return 0, true end end },
	{ "beginner", function(seed) return bot({ seed = seed, late = 0.36, sure = 0.45, dodge = 0.55 }) end },
	{ "average", function(seed) return bot({ seed = seed, late = 0.25, sure = 0.55, dodge = 0.8 }) end },
	{ "good", function(seed) return bot({ seed = seed, late = 0.16, sure = 0.65, dodge = 0.95 }) end },
}
local wrong, slowest = 0, 0
for _, who in players do
	for _, level in { "easy", "medium", "hard" } do
		local n, time, jumps, bumps = { tired = 0, snap = 0, away = 0 }, 0, 0, 0
		for i = 0, 299 do
			local seed = i * 77 + 5
			local f, play = Fight.new(level, seed, 1, true), who[2](i + 1)
			local presses, last = {}, -1
			while not f.over do
				local code = Fight.code(play(f))
				if code ~= last then
					last = code
					table.insert(presses, f.steps)
					table.insert(presses, code)
				end
				f:step(Fight.decode(code))
			end
			local t0 = os.clock()
			local again = Fight.replay(level, seed, 1, Fight.pack(presses))
			slowest = math.max(slowest, os.clock() - t0)
			if again.over ~= f.over or again.steps ~= f.steps or again.got ~= f.got or #again.jumps ~= #f.jumps then
				wrong += 1
			end
			n[f.over] += 1
			time += f.t
			jumps += #f.jumps
			for _, e in f.events do
				bumps += if e.name == "bump" then 1 else 0
			end
		end
		print(string.format("%-26s%-8scaught %3d%%  snapped %3d%%  got away %3d%%  %.1f s, %.1f jumps, %.1f hits", who[1], level, n.tired / 3, n.snap / 3, n.away / 3, time / 300, jumps / 300, bumps / 300))
	end
end
print(`replays that differ: {wrong}; slowest replay {math.round(slowest * 1e4) / 10} ms`)
assert(wrong == 0)
assert(#KINDS == 0 and R.start == 262)
