--!strict
-- Watches how long frames take on this device and says how much may be drawn: level 0 is everything, 1
-- and 2 leave out more of what is hard to see (Detail, Water, TankFish and Ride/Stage read it). A slow
-- phone gets there within seconds; a device that keeps up never leaves level 0.
--
-- Studio only: the workspace attribute TestSmooth holds a level (0 to 2), and -1 switches the savings
-- off altogether, to compare with.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local WINDOW = 4 -- seconds of frames looked at together
local SLOW, FAST = 1 / 32, 1 / 50 -- a typical frame longer than this goes down a level, shorter may go up
local CRAWL = 1 / 20 -- longer than this goes straight down to the last one
local PATIENCE = 24 -- seconds of fast frames before going back up; doubles each time that was too early
local JOINING = 12 -- seconds after the loading screen that do not count: things are still coming in
local LOADING = 30 -- seconds to wait at most for that screen to say it is gone (PlayerGui.LoadingDone)
local MOST = 2

local Smooth = {
	level = 0,
	low = false, -- the player asked for low graphics (Settings): always the last level
	off = false, -- draw everything, near or far (tests)
	-- Phones and tablets begin with less: their memory is small, and too much of it closes the game before
	-- any frame is measured. They go up when they keep up. Screens that also have a keyboard are laptops.
	small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
}
if Smooth.small then
	Smooth.level = 1
end

function Smooth.start()
	local focused = true
	local times: { number } = {}
	local total, good, patience = 0, 0, PATIENCE
	local function again()
		table.clear(times)
		total = 0
	end
	-- a window in the background is slowed down by the system, which says nothing about the game
	UserInputService.WindowFocusReleased:Connect(function()
		focused = false
		again()
	end)
	UserInputService.WindowFocused:Connect(function()
		focused = true
		again()
	end)
	local gui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	local began = os.clock()
	local from: number? = nil

	RunService.Heartbeat:Connect(function(dt)
		if RunService:IsStudio() then
			local test = workspace:GetAttribute("TestSmooth")
			if typeof(test) == "number" then
				Smooth.off = test < 0
				Smooth.level = math.clamp(test, 0, MOST)
				again()
				return
			end
			Smooth.off = false
		end
		if Smooth.low then
			Smooth.level = MOST
			again()
			return
		end
		local now = os.clock()
		if not from and (gui:GetAttribute("LoadingDone") or now - began > LOADING) then
			from = now + JOINING
		end
		if not focused or not from or now < from then
			return
		end
		table.insert(times, dt)
		total += dt
		if total < WINDOW then
			return
		end
		-- the middle frame, so one long hitch does not count as a slow device
		table.sort(times)
		local typical = times[#times // 2 + 1]
		again()
		if typical > SLOW then
			if Smooth.level < MOST then
				if good < 0 then
					patience *= 2 -- it went up a moment ago, and that was too much
				end
				Smooth.level = if typical > CRAWL then MOST else Smooth.level + 1
			end
			good = 0
		elseif typical < FAST and Smooth.level > 0 then
			good = math.max(good, 0) + WINDOW
			if good >= patience then
				Smooth.level -= 1
				good = -1
			end
		else
			good = 0
		end
	end)
end

return Smooth
