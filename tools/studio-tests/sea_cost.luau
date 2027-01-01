-- What does the sea cost a frame? Run on the Client in a Play with TestSave on (execute_luau), never in the game.
-- It leaves one thing out at a time, a second each in random order, and always an untouched second between.
-- 1. Run this file once: it returns at once and goes on by itself, in every ride and on the calm sea alike.
-- 2. Ride three or four times (the test pilot will do). "wave" counts the frames with the big wave, "calm" the rest.
-- 3. return _G.sea.report()
-- 4. _G.sea.stop() puts everything back. Stopping Play does too.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
if _G.sea then
	_G.sea.stop()
end

local TURN, SETTLE = 1.1, 0.3
local folder = workspace:WaitForChild("Sea")
local camera = workspace.CurrentCamera

-- keeps things out of sight until put back, also when the game shows them again meanwhile
local hidden: { [Instance]: any } = {}
local function hide(list: { Instance })
	for _, p in list do
		if p:IsA("BasePart") and hidden[p] == nil then
			hidden[p] = p.LocalTransparencyModifier
			p.LocalTransparencyModifier = 1
		elseif p:IsA("ParticleEmitter") and hidden[p] == nil then
			hidden[p] = p.TimeScale
			p.TimeScale = 0
			p:Clear()
		elseif (p:IsA("LayerCollector") or p:IsA("PostEffect")) and p.Enabled then
			hidden[p] = true
			p.Enabled = false
		end
	end
end
local function back()
	for p, was in hidden do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = was
		elseif p:IsA("ParticleEmitter") then
			p.TimeScale = was
		else
			(p :: any).Enabled = was
		end
	end
	table.clear(hidden)
end
local function map(): { Instance }
	local out = {}
	for _, top in workspace:GetChildren() do
		if
			top ~= folder
			and top ~= camera
			and top.Name ~= "RideStage"
			and not top:FindFirstChildOfClass("Humanoid")
		then
			for _, p in top:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(out, p)
				end
			end
		end
	end
	return out
end
local land = map() -- found once
local function emitters(): { Instance }
	local out = {}
	for _, e in workspace:GetDescendants() do
		if e:IsA("ParticleEmitter") and e.Enabled then
			table.insert(out, e)
		end
	end
	return out
end
local function test(what: string): () -> ()
	return function()
		workspace:SetAttribute("TestSea", what)
	end
end
local SWITCHES: { { name: string, on: () -> () } } = {
	{ name = "sea not worked out", on = test("still") },
	{ name = "sea not sent", on = test("unsent") },
	{ name = "map water not lowered", on = test("sink") },
	{
		name = "sea hidden",
		on = function()
			hide(folder:GetDescendants())
		end,
	},
	{
		name = "spray off",
		on = function()
			hide(emitters())
		end,
	},
	{
		name = "map hidden",
		on = function()
			hide(land)
		end,
	},
	{
		name = "screen effects off",
		on = function()
			hide(Lighting:GetChildren())
			hide(camera:GetChildren())
		end,
	},
	{
		name = "HUD off",
		on = function()
			hide(game:GetService("Players").LocalPlayer.PlayerGui:GetChildren())
		end,
	},
}

local FIELDS = { "RenderCPUFrameTime", "RenderGPUFrameTime", "SceneDrawcallCount", "SceneTriangleCount" }
local rows: { [string]: { [string]: any } } = { wave = {}, calm = {} }
local slow: { string } = {}
local now: { name: string, on: () -> () }? = nil
local since, turn, last = os.clock(), 0, "calm"
local bag: { any } = {}
local dice = Random.new()

local function onWave(): boolean
	local p = folder:FindFirstChild("Wave")
	return p ~= nil and p:IsA("BasePart") and (hidden[p] or p.LocalTransparencyModifier) < 0.5
end
local function restore()
	workspace:SetAttribute("TestSea", nil)
	back()
	now = nil
end
local link = RunService.PreRender:Connect(function(dt)
	local t = os.clock()
	local where = if onWave() then "wave" else "calm"
	if where ~= last then
		last = where
		restore()
		since, turn = t, 0
		return
	end
	if dt > 0.08 and t - since > SETTLE and #slow < 60 then
		table.insert(
			slow,
			`{where} {now and now.name or "untouched"} {math.round(dt * 1000)} ms at {math.round(os.clock())}`
		)
	end
	if t - since > TURN then
		since = t
		turn += 1
		if now then
			restore()
		else
			if #bag == 0 then
				bag = table.clone(SWITCHES)
				dice:Shuffle(bag)
			end
			now = table.remove(bag)
			if now then
				now.on()
			end
		end
	elseif t - since > SETTLE then
		local name = if now then now.name else "untouched"
		local r = rows[where][name] or { n = 0, sum = { 0, 0, 0, 0 }, times = {} }
		rows[where][name] = r
		r.n += 1
		table.insert(r.times, dt * 1000)
		for i, field in FIELDS do
			local ok, v = pcall(function()
				return (Stats :: any)[field]
			end)
			r.sum[i] += if ok and type(v) == "number" then v else 0
		end
	end
end)

_G.sea = {
	stop = function()
		link:Disconnect()
		restore()
	end,
	report = function(): string
		local out = {}
		for where, set in rows do
			table.insert(
				out,
				`{where}: left out / frames / median ms / slowest tenth ms / CPU draw / GPU / draw calls / triangles`
			)
			for name, r in set do
				table.sort(r.times)
				table.insert(
					out,
					string.format(
						"  %-22s %5d %6.1f %6.1f %6.2f %6.2f %6.0f %9.0f",
						name,
						r.n,
						r.times[r.n // 2 + 1],
						r.times[math.max(1, math.ceil(r.n * 0.9))],
						r.sum[1] / r.n,
						r.sum[2] / r.n,
						r.sum[3] / r.n,
						r.sum[4] / r.n
					)
				)
			end
		end
		table.insert(out, `frames over 80 ms: {table.concat(slow, "; ")}`)
		return table.concat(out, "\n")
	end,
}
return "ready"
