--!strict
-- A made-up player that rides the fight: for tools/studio-tests/fight_test.luau, and for playtests in Studio
-- (player attribute "TestPilot", read by Controllers/Ride only there).

local Pilot = {}

local function lim(x: number, a: number, b: number): number
	return math.max(a, math.min(b, x))
end
-- late: seconds behind; slips: how often it picks the wrong side while reeling; dodge: how many blocks it goes round
function Pilot.new(Fight: any, o: any): (any) -> (number, boolean)
	local late, slips, dodge = o.late or 0.12, o.slips or 0, o.dodge or 1
	local ramps, answer = o.ramps ~= false, o.answer ~= false
	local was, back, any = 0, late, Fight.luck(o.seed)
	local mood, hand, slip = "", 0, false
	local seen: { [any]: number } = {}
	return function(s: any): (number, boolean)
		local e = s.log[#s.log]
		if s.part == "reel" then
			-- a thrash is harder to see coming than a run
			local p =
				s.log[#s.log - math.round(late * (if s.mood == "thrash" then 1.35 else 1) * 120)]
			if p and p.mood .. p.side ~= mood then
				mood, slip = p.mood .. p.side, any() < slips
				if p.mood == "run" then
					hand = if slip then p.side else -p.side
				elseif p.mood == "thrash" then
					hand = if slip then hand else 0
				end
			end
			if slip and p and p.moodAge > 0.7 then -- it notices and changes sides
				slip, hand = false, if p.mood == "run" then -p.side else 0
			end
			return hand, false
		end
		local dir = if e then e.dashDir else 0
		if dir ~= was then
			was = dir
			back = late * (0.7 + 0.9 * any())
		end
		local p = s.log[math.max(1, #s.log - math.round(back * 120))]
			or { dashDir = 0, dashRun = false, fx = 0 }
		local q = nil
		if ramps then
			for _, k in s.ramps do
				if k.base > s.r and k.base - s.r < 105 then
					q = k
					break
				end
			end
		end
		local aim = if q
			then q.x
			elseif answer and p.dashDir ~= 0 then p.fx + p.dashDir * 9
			else p.fx * 0.6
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
		return if math.abs(d) < 0.9 then 0 else lim(d / 3, -1, 1), false
	end
end

return Pilot
