-- Controllers/Smooth without Studio: lune run tools/studio-tests/smooth_test.luau
local offline = require("./offline")

local function device(cost: { number }) -- seconds a frame takes at each level
	local now, beat = 0, nil
	local lost, back
	local smooth = offline.load({
		os = { clock = function()
			return now
		end },
		workspace = {},
		game = {
			GetService = function(_, name)
				if name == "UserInputService" then
					return {
						WindowFocusReleased = { Connect = function(_, f)
							lost = f
						end },
						WindowFocused = { Connect = function(_, f)
							back = f
						end },
					}
				end
				return {
					IsStudio = function()
						return false
					end,
					Heartbeat = { Connect = function(_, f)
						beat = f
					end },
				}
			end,
		},
	})("client/Controllers/Smooth")
	smooth.start()
	local changes = 0
	local function run(seconds: number, odd: number?)
		local till, n = now + seconds, 0
		while now < till do
			n += 1
			local dt = if odd and n % 40 == 0 then odd else cost[smooth.level + 1]
			now += dt
			local before = smooth.level
			beat(dt)
			changes += if smooth.level ~= before then 1 else 0
		end
	end
	return smooth, run, function()
		return changes
	end, function()
		lost()
	end, function()
		back()
	end
end

local smooth, run = device({ 1 / 60, 1 / 60, 1 / 60 })
run(120, 0.3)
assert(smooth.level == 0, "a fast device with hitches keeps everything")

smooth, run = device({ 1 / 20, 1 / 28, 1 / 36 })
run(11)
assert(smooth.level == 0, "joining does not count")
run(12)
assert(smooth.level == 2, "a slow device goes all the way down")

local changes
smooth, run, changes = device({ 1 / 25, 1 / 60, 1 / 60 })
run(1800)
print("half an hour on the edge:", changes(), "changes")
assert(changes() <= 15, "it must not swing back and forth")

local lose, regain
smooth, run, changes, lose, regain = device({ 1 / 15, 1 / 15, 1 / 15 })
lose()
run(60)
assert(smooth.level == 0, "a window in the background does not count")
regain()
run(12)
assert(smooth.level == 2)
print("ok")
