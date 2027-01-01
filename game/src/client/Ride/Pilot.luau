--!strict
-- A made-up player of the fight: for tools/studio-tests/fight_test.luau, and for playtests in Studio
-- (player attribute "TestPilot", read by Controllers/Ride only there).

local Pilot = {}

-- late: seconds behind; slips: how often it picks the wrong side while reeling; stray: how far from where it
-- wants to be on the wave before it steers back; jumps: how often it goes over the lip, 0 to 1
function Pilot.new(Fight: any, o: any): (any) -> (number, boolean)
	local late, slips, stray = o.late or 0.12, o.slips or 0, o.stray or 0.06
	local any = Fight.luck(o.seed)
	local mood, hand, slip = "", 0, false
	local phase, jump = "", false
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
		if e.phase ~= phase then
			phase = e.phase
			jump = phase == "open" and any() < (o.jumps or 0.4)
		end
		local p = s.log[#s.log - math.round(late * 120)]
		if not p or p.part == "reel" then
			hand = 0
			return 0, false
		end
		local want = (p.low + p.top) / 2
		if p.phase == "open" and p.deep < 20 then
			want = 0.5
			for i = s.surf.first, math.min(#s.surf.coins, s.surf.first + 8) do
				local c = s.surf.coins[i]
				if c.r > p.r + 8 then
					want = c.s
					break
				end
			end
			if jump and p.deep < 2 and not p.air then
				want = 1.2
			elseif p.air then
				jump = false
			end
		end
		local d = want - p.s - p.climb * 0.12
		if math.abs(d) > stray then
			hand = -math.sign(d)
		elseif math.abs(d) < stray / 3 then
			hand = 0
		end
		return hand, false
	end
end

return Pilot
