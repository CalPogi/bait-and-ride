--!strict
-- What stands on the water during a ride: ramps, coins and everything in the way, from shared/Fight's
-- course. Models come from ReplicatedStorage.RideKit (tools/forge/ride-kit.luau); a place without that
-- folder gets plain shapes, so the ride can still be played. In the lane's space (see Stage).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fight = require(ReplicatedStorage.Shared.Fight)
local Num = require(script.Parent.Num)
local Props = require(script.Parent.Props)
local Stage = require(script.Parent.Stage)

local ease, mix, pop, rand = Num.ease, Num.mix, Num.pop, Num.rand
local puff, ring, splash = Stage.puff, Stage.ring, Stage.splash

local SEE = 330 -- studs ahead where things rise out of the sea
local COINS = 26

local LOOK: { [string]: { model: { string }, scale: { number }, sink: number, bob: number? } } = {
	rock = { model = { "SeaRock", "SeaRock2" }, scale = { 0.60, 0.60 }, sink = -0.4 },
	crates = { model = { "CratesStack" }, scale = { 1.0 }, sink = -0.5, bob = 0.2 },
	barrel = { model = { "BarrelSet" }, scale = { 1.45 }, sink = -0.8, bob = 0.3 },
	boat = { model = { "Rowboat" }, scale = { 0.82 }, sink = 0.1, bob = 0.22 },
	crystal = { model = { "CrystalSmall" }, scale = { 1.12 }, sink = -0.2 },
	ice = { model = { "IcePeak1" }, scale = { 0.036 }, sink = -0.3, bob = 0.25 },
	tentacle = { model = { "Tentacle1", "Tentacle2" }, scale = { 0.46, 0.62 }, sink = -0.5 },
}

type Piece = {
	block: Fight.Block,
	model: Model?,
	floats: { BasePart },
	still: boolean,
	rim: Highlight?, -- on only while the piece shows: each costs the graphics card, seen or not
}

local function rim(q: Piece, on: boolean)
	local h = q.rim
	if h and h.Enabled ~= on then
		h.Enabled = on
	end
end

local Course = {}

local fight: Fight.Fight? = nil
local pieces: { Piece } = {}
local ramps: { { model: Model, ramp: Fight.Ramp, up: number } } = {}
local coins: { { gold: BasePart, rim: BasePart } } = {}
local holes: { { pool: BasePart, eye: BasePart } } = {}

local function clone(name: string, scale: number): Model
	local kit = ReplicatedStorage:FindFirstChild("RideKit")
	local source = kit and kit:FindFirstChild(name)
	local model: Model
	if source and source:IsA("Model") then
		model = source:Clone()
		model:ScaleTo(scale)
	else
		model = Instance.new("Model")
		local wide = if name == "Ramp" then Vector3.new(12, 1, 21) else Vector3.new(5, 5, 5)
		Stage.part({
			Size = wide * (if name == "Ramp" then scale else 1),
			Color = Color3.fromHex("a9652f"),
			CFrame = if name == "Ramp"
				then CFrame.new(0, 3.3 * scale, 0) * CFrame.Angles(0.33, 0, 0)
				else CFrame.identity,
			Parent = model,
		})
		model.WorldPivot = CFrame.identity
	end
	model.Parent = Stage.folder()
	return model
end

local function outlined(color: string): Model
	local m = Instance.new("Model")
	Stage.make("Highlight", {
		Adornee = m,
		Enabled = false,
		FillTransparency = 1,
		OutlineColor = Color3.fromHex(color),
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Parent = m,
	})
	m.WorldPivot = CFrame.identity
	m.Parent = Stage.folder()
	return m
end

-- A shark's fin, leaning back.
local function fin(): Model
	local m = outlined("1b2440")
	for _, q in
		{
			{ Vector3.new(0.5, 4.6, 2.3), CFrame.new(0, 1.5, 0.35) * CFrame.Angles(0.45, 0, 0) },
			{ Vector3.new(0.62, 2.6, 3.3), CFrame.new(0, 0.3, -0.1) },
		}
	do
		local p = Stage.oval(q[1] :: Vector3, Color3.fromHex("5d7391"))
		p.CFrame = q[2] :: CFrame
		p.Parent = m
	end
	return m
end

-- A string of floats between two buoys.
local function rope(): (Model, { BasePart })
	local m = outlined("381d12")
	local floats = {}
	for i = 0, 8 do
		local p = Stage.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.56,
			Color = Color3.fromHex(if i % 2 == 0 then "f0392f" else "fffaf0"),
			Parent = m,
		})
		table.insert(floats, p)
	end
	local cord = Stage.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(16.6, 0.26, 0.26),
		Color = Color3.fromHex("e9c98a"),
		Parent = m,
	})
	cord.CFrame = CFrame.new(0, 0.15, 0)
	for _, x in { -8.6, 8.6 } do
		local b = clone("Buoy", 0.95)
		b:PivotTo(CFrame.new(x, 0, 0))
		b.Parent = m
	end
	return m, floats
end

-- Builds the models of a ride, a few each frame: call it while the fish is still racing in.
function Course.build(f: Fight.Fight)
	Course.clear()
	fight = f
	for i = 1, COINS do
		if not coins[i] or not coins[i].gold.Parent then
			coins[i] = {
				gold = Stage.part({
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.44, 1.9, 1.9),
					Color = Stage.neon(Color3.fromHex("ffcb2e")),
					Material = Enum.Material.Neon, -- its face is upright, so shade makes it dull
				}),
				rim = Stage.part({
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.34, 2.3, 2.3),
					Color = Color3.fromHex("c9760c"),
				}),
			}
		end
	end
	for i = 1, 3 do
		if not holes[i] or not holes[i].pool.Parent then
			holes[i] = {
				pool = Stage.oval(
					Vector3.new(17, 0.06, 17),
					Color3.fromRGB(4, 70, 120),
					{ Transparency = 0.3 }
				),
				eye = Stage.oval(Vector3.new(5, 0.06, 5), Color3.fromRGB(2, 26, 60)),
			}
		end
	end
	task.spawn(function()
		for i, q in f.ramps do
			if fight ~= f then
				return
			end
			if q.r < Fight.finish(f.L) + 40 then
				table.insert(ramps, { model = clone("Ramp", q.s), ramp = q, up = -1 })
			end
			if i % 2 == 0 then
				task.wait()
			end
		end
		for i, o in f.blocks do
			if fight ~= f then
				return
			end
			local model: Model?, floats: { BasePart } = nil, {}
			local look = LOOK[o.kind]
			if look then
				local n = (i % #look.model) + 1
				model = clone(look.model[n], look.scale[n])
			elseif o.kind == "shark" then
				model = fin()
			elseif o.kind == "rope" then
				model, floats = rope()
			end
			if model then
				model:PivotTo(Stage.cf(CFrame.new(0, -60, -o.r)))
			end
			table.insert(pieces, {
				block = o,
				model = model,
				floats = floats,
				still = false,
				rim = if model then model:FindFirstChildOfClass("Highlight") else nil,
			})
			if i % 3 == 0 then
				task.wait()
			end
		end
	end)
end

function Course.clear()
	fight = nil
	for _, q in pieces do
		if q.model then
			q.model:Destroy()
		end
	end
	for _, q in ramps do
		q.model:Destroy()
	end
	table.clear(pieces)
	table.clear(ramps)
	for _, c in coins do
		Stage.hide(c.gold)
		Stage.hide(c.rim)
	end
	for _, h in holes do
		Stage.hide(h.pool)
		Stage.hide(h.eye)
	end
end

-- T: seconds since the ride began (0 or less before). r, me: the rider. t: the clock, for turning coins.
-- shown: 0 to 1, how far everything has come up out of the sea.
function Course.draw(T: number, r: number, me: Vector3, shown: number, t: number)
	local f = fight
	if not f then
		return
	end
	for _, q in ramps do
		local up = shown
			* (1 - ease(SEE + 80, SEE + 150, q.ramp.r - r))
			* ease(-60, -40, q.ramp.r - r)
		if up ~= q.up then
			q.up = up
			q.model:PivotTo(Stage.cf(CFrame.new(q.ramp.x, -14 * (1 - up), -q.ramp.r)))
		end
	end

	local hole = 0
	local broken: Vector3?, brokenAt = nil, 9
	for _, q in pieces do
		local o, model = q.block, q.model
		local ahead = o.r - r
		local z = -o.r
		if ahead < -24 or ahead > SEE or shown <= 0 then
			rim(q, false)
			if model and not q.still then
				q.still = true
				model:PivotTo(Stage.cf(CFrame.new(0, -60, z)))
			end
			continue
		end
		rim(q, true)
		local up = shown * (1 - ease(SEE - 70, SEE, ahead))
		local x = Fight.blockX(o, T)
		local since = if o.hit then T - o.hit else -1
		local look = LOOK[o.kind]
		if since > 0.02 and (o.kind == "barrel" or o.kind == "crates") then
			splash(Vector3.new(o.at, 0, z), since, 1.8, 41, 60)
			if o.kind == "crates" and since < brokenAt then
				broken, brokenAt = Vector3.new(o.at, 0.8, z), since
			end
			if model and not q.still then
				q.still = true
				model:PivotTo(Stage.cf(CFrame.new(0, -60, z)))
			end
			continue
		end
		local bob = if look then look.bob else nil
		local y = (if look then look.sink else 0) - 9 * (1 - up)
		if bob then
			y += bob * math.sin(T * 3 + o.ph)
		end
		local sway = if bob then 0.10 * math.sin(T * 2.2 + o.ph) else 0
		local turn = CFrame.Angles(sway, o.r % 6.28, sway * 1.3)
		local moves = bob ~= nil or o.drift ~= 0
		if o.kind == "rope" then
			turn = CFrame.identity
		elseif o.kind == "boat" then
			turn = CFrame.Angles(0, math.pi / 2 + 0.35 * math.sin(T * 0.5 + o.ph), 0)
				* CFrame.Angles(sway, 0, 0.13 * math.sin(T * 1.9 + o.ph))
		elseif o.kind == "shark" then
			local way = if Fight.blockX(o, T + 0.05) >= x then 1 else -1
			turn = CFrame.Angles(0, if way > 0 then -math.pi / 2 else math.pi / 2, 0)
			y += 0.25 * math.sin(T * 5)
			for i = 0, 9 do
				local a = i * 0.066
				local bx = Fight.blockX(o, T - a)
				for _, k in { -1, 1 } do
					puff(bx - way * 0.8, 0.12, z + k * (0.25 + a * 5), 0.24 * (1 - a / 0.7) * up)
				end
			end
		elseif o.kind == "whirl" then
			hole += 1
			local h = holes[hole]
			if h then
				Stage.move(h.pool, CFrame.new(x, 0.10 - 2 * (1 - up), z))
				Stage.move(h.eye, CFrame.new(x, 0.13 - 2 * (1 - up), z))
			end
			for i = 0, 35 do
				local a = (T * 0.55 + rand(i + o.ph)) % 1
				local d = 9 * (1 - a) + 1.2
				local w = (i % 3) * 2.09 + 1.1 * rand(i * 3) - a * 7 - T * 1.5
				puff(
					x + math.cos(w) * d,
					0.14,
					z + math.sin(w) * d,
					0.42 * math.sin(a * math.pi) * up
				)
			end
			for i = 0, 2 do
				local a = (T * 0.5 + i / 3) % 1
				ring(Vector3.new(x, 0, z), 9 * (1 - a) + 0.6, 0.7 * math.sin(a * math.pi) * up)
			end
		elseif o.kind == "tentacle" then -- bubbles, then up it comes, and it leans over the lane
			local a = if o.woke and T >= o.woke then T - o.woke else -1
			local rise = if a < 0.8 then 0 else pop(a - 0.8, 0.4)
			moves = true
			y = mix(-13, -0.5, rise)
			turn = CFrame.Angles(0, o.ph, 0)
				* CFrame.Angles(0.16 * math.sin(T * 2.6 + o.ph), 0, 0.20 * math.sin(T * 2.1 + o.ph))
			if a > 0 then
				splash(Vector3.new(x, 0, z), a - 0.8, 2.2, 33, 70)
				for i = 0, if a < 1 then 25 else 7 do
					local k = (T * 1.6 + rand(i)) % 1
					local w = rand(i * 5) * 6.28
					puff(
						x + math.cos(w) * 2.3 * rand(i * 7),
						0.1 + 1.1 * k,
						z + math.sin(w) * 2.3 * rand(i * 3),
						0.42 * math.sin(k * math.pi)
					)
				end
				if a < 0.9 then
					for _, w in { 0, 0.5 } do
						local k = (T * 1.8 + w) % 1
						ring(Vector3.new(x, 0, z), 1 + 3.5 * k, 1 - k)
					end
				end
			end
		end
		if model and (moves or up < 1 or not q.still) then
			q.still = up >= 1 and not moves
			model:PivotTo(Stage.cf(CFrame.new(x, y, z) * turn))
			for i, p in q.floats do
				Stage.move(
					p,
					CFrame.new(
						x - 6.6 + (i - 1) * 1.65,
						y + 0.1 + 0.28 * math.sin(T * 3 + i * 0.9),
						z
					)
				)
			end
		end
		if since > 0 then
			local side = if me.X > o.at then 3 else -3
			splash(Vector3.new(o.at + side, 0, z), since, 1.3, 43, 40)
		end
		if ahead < 110 and look and o.kind ~= "tentacle" then
			local a = (T * 0.7 + o.r) % 1
			ring(Vector3.new(x, 0, z), o.half * (1 + a * 0.55), 0.45 * (1 - a) * up)
		end
	end
	for i = hole + 1, #holes do
		Stage.hide(holes[i].pool)
		Stage.hide(holes[i].eye)
	end
	Props.planks(broken, brokenAt)

	local used = 0
	for _, c in f.coins do
		local since = if c.hit then T - c.hit else -1
		local past = r - c.r
		if past > 12 or past < -230 or since > 0.22 or shown < 0.99 or used >= COINS then
			continue
		end
		if c.r > Fight.finish(f.L) then
			break
		end
		used += 1
		local p = Vector3.new(c.x, c.y + math.sin(t * 3 + c.i) * 0.18, -c.r)
		if since >= 0 then
			p = p:Lerp(me + Vector3.new(0, 3, 0), since / 0.22)
		end
		local cf = CFrame.new(p) * CFrame.Angles(0, t * 3.2 + c.i * 0.45, 0)
		Stage.move(coins[used].gold, cf)
		Stage.move(coins[used].rim, cf)
	end
	for i = used + 1, #coins do
		Stage.hide(coins[i].gold)
		Stage.hide(coins[i].rim)
	end
end

return Course
