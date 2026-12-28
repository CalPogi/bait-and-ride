-- What does each part of the picture cost a frame? Run on the Client in a playtest (execute_luau), never in
-- the game's own code. It takes one thing away at a time, about a second each, round and round, and compares
-- it with the untouched picture right before and after, so a slow moment hits all of them alike.
--
-- 1. Set the workspace attribute TestSave in Edit mode, start Play, claim a plot, skip the tutorial.
-- 2. Run this file. It returns at once: a script still running when the ride takes the camera breaks it.
-- 3. Dock:  _G.cost.run("dock", 60)   and wait 60 s.
-- 4. Ride:  _G.cost.ride()   then cast 4 or more times (TestRarity "Legendary", TestPilot true). It counts
--    only while the fish is fought, apart for reeling it in ("reel") and being dragged ("drag").
-- 5. return _G.cost.report("dock") .. "\n" .. _G.cost.report("reel") .. "\n" .. _G.cost.report("drag")
-- 6. _G.cost.stop() puts everything back. Stopping Play does too.
--
-- "spray" hides the drops, but they are still moved: see the cost of moving them in LibMP (BulkMoveTo).
-- Riders is not switched: alone in a playtest it has nobody to draw. Measure it with two test players.

local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")

if _G.cost then
	_G.cost.stop()
end

local TURN, SETTLE = 1.0, 0.35 -- seconds each picture is shown, and how many of them do not count yet
local FIELDS =
	{ "RenderCPUFrameTime", "RenderGPUFrameTime", "SceneDrawcallCount", "SceneTriangleCount" }

local function web(off: boolean)
	local map = workspace:FindFirstChild("Web", true)
	local gui = map and map:FindFirstChildOfClass("SurfaceGui")
	if gui then
		gui.Enabled = not off
	end
end
-- fetched once: searching the map every turn would be a cost of its own
local outlines: { BasePart } = {}
for _, p in workspace:GetDescendants() do
	if p:IsA("BasePart") and (p.Name == "Outline" or p.Name:match("_%ui$")) then
		table.insert(outlines, p)
	end
end
local was: { [BasePart]: number } = {} -- Controllers/Detail hides the far ones itself: put back what it chose
local function ink(off: boolean)
	for _, p in outlines do
		if off then
			was[p] = was[p] or p.LocalTransparencyModifier
			p.LocalTransparencyModifier = 1
		elseif was[p] then
			p.LocalTransparencyModifier = was[p]
		end
	end
	if not off then
		table.clear(was)
	end
end
-- Controllers/Smooth: 0 to 2 leave out more and more, -1 draws everything as before 2026-12-28
local function savings(level: number): (boolean) -> ()
	return function(off)
		workspace:SetAttribute("TestSmooth", if off then level else 0)
	end
end
local function spray(off: boolean)
	local stage = workspace:FindFirstChild("RideStage")
	if stage then
		for _, p in stage:GetChildren() do
			if p.Name == "Spray" and p:IsA("BasePart") then
				p.LocalTransparencyModifier = if off then 1 else 0
			end
		end
	end
end

local SWITCHES: { { name: string, set: (boolean) -> () } } = {
	{ name = "no savings", set = savings(-1) },
	{ name = "savings 1", set = savings(1) },
	{ name = "savings 2", set = savings(2) },
	{ name = "water web", set = web },
	{ name = "dark outlines", set = ink },
	{ name = "spray", set = spray },
	{
		name = "all three",
		set = function(off)
			web(off)
			ink(off)
			spray(off)
		end,
	},
}

type Row = { n: number, sum: { number }, times: { number } }
local rows: { [string]: { [string]: Row } } = {}
local link: RBXScriptConnection? = nil
local listen: RBXScriptConnection? = nil
local on: any = nil
local turn = 0 -- goes on from ride to ride, or the last switches would never get their turn

local cost = {}

local function put(where: string, what: string, dt: number)
	rows[where] = rows[where] or {}
	local r = rows[where][what] or { n = 0, sum = { 0, 0, 0, 0 }, times = {} }
	rows[where][what] = r
	r.n += 1
	table.insert(r.times, dt * 1000)
	for i, field in FIELDS do
		local ok, v = pcall(function()
			return (Stats :: any)[field]
		end)
		r.sum[i] += if ok and typeof(v) == "number" then v else 0
	end
end

function cost.stop()
	workspace:SetAttribute("TestSmooth", nil)
	if link then
		link:Disconnect()
		link = nil
	end
	if on then
		on.set(false)
		on = nil
	end
end

-- Which half of the catch is on the screen, read from its card: this file cannot reach the game's own modules.
local metres: TextLabel? = nil
local function half(): string?
	local gui = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("RideHud")
	if not (metres and metres.Parent) and gui then
		metres = nil
		for _, d in gui:GetDescendants() do
			if d:IsA("TextLabel") and d.Text:match("m to your island$") then
				metres = d
				break
			end
		end
	end
	local card = metres and metres.Parent
	if not (metres and gui and gui.Enabled and card and card:IsA("GuiObject") and card.Visible) then
		return nil
	end
	return if metres.Visible then "reel" else "drag"
end

-- Goes round until `long` seconds are over, or cost.stop(). where: a name, or a function that gives it, nil when
-- a frame should not count. only: the names of the switches to use, all of them when left out.
function cost.run(where: string | () -> string?, long: number, only: { string }?)
	cost.stop()
	workspace:SetAttribute("TestSmooth", 0) -- or it would change the picture by itself meanwhile
	local from, since = os.clock(), os.clock()
	local use = {}
	for _, s in SWITCHES do
		if not only or table.find(only, s.name) then
			table.insert(use, s)
		end
	end
	link = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		if now - from > long then
			cost.stop()
			return
		end
		if now - since > TURN then -- untouched, one off, untouched, the next off ...
			turn += 1
			since = now
			if on then
				on.set(false)
			end
			on = if turn % 2 == 1 then use[(turn // 2) % #use + 1] else nil
			if on then
				on.set(true)
			end
		elseif now - since > SETTLE then
			local at = if type(where) == "function" then where() else where
			if at then
				put(at, if on then on.name else "untouched", dt)
			end
		end
	end)
end

function cost.ride(only: { string }?)
	if listen then
		listen:Disconnect()
	end
	listen = Remotes.FishingState.OnClientEvent:Connect(function(phase)
		if phase == "Towing" then
			cost.run(half, 180, only)
		elseif phase == "Idle" then
			cost.stop()
		end
	end)
end

function cost.report(where: string): string
	local out = {
		`{where}: {#outlines} outline parts`,
		"off             frames  median ms  p95 ms   CPU draw   GPU   draw calls   triangles",
	}
	local names = { "untouched" }
	for _, s in SWITCHES do
		table.insert(names, s.name)
	end
	for _, name in names do
		local r = rows[where] and rows[where][name]
		if r then
			local t = table.clone(r.times)
			table.sort(t)
			table.insert(
				out,
				string.format(
					"%-15s %6d %9.1f %8.1f %9.2f %7.2f %10.0f %12.0f",
					name,
					r.n,
					t[r.n // 2 + 1],
					t[math.max(1, math.ceil(r.n * 0.95))],
					r.sum[1] / r.n,
					r.sum[2] / r.n,
					r.sum[3] / r.n,
					r.sum[4] / r.n
				)
			)
		end
	end
	return table.concat(out, "\n")
end

_G.cost = cost
return "ready"
