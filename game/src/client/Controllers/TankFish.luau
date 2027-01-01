--!strict
--!native
-- The fish everyone has placed swim in their own island's tank, for everybody to see. The server tells
-- what is in each tank (attribute "TankFish", Shared/TankCode), the map where it is: the part "Water" in
-- workspace.Map.Plot<n>, whose size is the room inside the glass, so a bigger tank needs no change here.
-- Every fish has the size its weight gives it. When they don't all fit, they take turns (TURN).
-- Fish/TankLanes says where each fish swims, Fish/FishModel moves it. All on the client, by the server's
-- clock, so every player sees a fish in the same place and nothing is sent while they swim.
--
-- What it may cost. Moving a fish is cheap; moving its bones (about 37 each, 87 at most) is not. So only
-- the nearest tanks have fish at all, and all of them together move at most BONES bones a frame, taking
-- turns: a tank of 24 has about 900, so each of its fish is posed on every second frame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local FishSize = require(ReplicatedStorage.Shared.FishSize)
local TankCode = require(ReplicatedStorage.Shared.TankCode)
local Smooth = require(script.Parent.Smooth)
local FishModel = require(script.Parent.Parent.Fish.FishModel)
local TankLanes = require(script.Parent.Parent.Fish.TankLanes)

-- by Smooth.level, for devices that cannot keep up
local BONES = { 480, 320, 200 } -- posed a frame, over all tanks
local NEAR, NEAR_TANKS = 90, { 2, 2, 1 } -- studs from the camera: every frame, and with their glow
local FAR, FAR_TANKS = 170, { 4, 3, 2 } -- slower, without glow. Past this a tank is empty
local TINY = 2 -- pixels from the middle to the end of the smallest fish drawn in a tank that is not near
local KEEP = 15 -- studs further before a tank drops a level, so it doesn't flicker at the edge
local SLOW = 1 / 8 -- seconds between two poses of a far fish
local CENSUS = 0.4 -- seconds between two looks at who is near
local GLIDE = 3 -- seconds a fish takes to its new lane when the tank changes
local TURN = 45 -- seconds before the next ones swim, in a tank that can't hold all of its fish at once
local FADE = 0.8 -- seconds in which they come and go

type Swimmer = {
	shown: TankCode.Shown,
	lane: TankLanes.Lane,
	seed: number,
	model: FishModel.FishModel?,
	tiny: boolean, -- too small on the screen to be drawn
	retry: number, -- when to look for its model (again): on joining, models can still be on their way
	due: number,
	frame: number, -- the last frame it was posed in
	at: CFrame?,
	from: CFrame?, -- where it was when its lane changed
	since: number,
	born: number?, -- when it began to appear
}
type Tank = {
	water: BasePart,
	size: Vector3,
	code: string,
	kinds: { TankCode.Shown },
	turns: { { TankLanes.Lane } }, -- who swims together
	turn: number, -- which of them swim now
	fish: { Swimmer },
	leaving: { Swimmer }, -- fading out; `since` is when that began
	near: boolean,
	seen: boolean, -- in front of the camera
	away: number,
}

local tanks: { [Player]: Tank } = {}
local shown: { Tank } = {} -- nearest first
local turn = 0
local frame = 0
local holder: Folder

local TankFish = {}

local function empty(tank: Tank)
	for _, s in tank.leaving do
		if s.model then
			s.model:destroy()
		end
	end
	table.clear(tank.leaving)
	for _, s in tank.fish do
		if s.model then
			s.model:destroy()
			s.model = nil
			s.tiny = false
		end
		s.retry = 0
	end
end

local function waterOf(plot: unknown): BasePart?
	local map = workspace:FindFirstChild("Map")
	local group = map and typeof(plot) == "number" and map:FindFirstChild(`Plot{plot}`)
	local water = group and group:FindFirstChild("Water")
	return if water and water:IsA("BasePart") then water else nil
end

-- The map build hangs three flat fish pictures in every tank. A tank with an owner shows its real ones.
local function hidePictures(water: BasePart)
	local group = water.Parent
	for _, inst in if group then group:GetChildren() else {} do
		if inst.Name == "Icon" and inst:IsA("BasePart") then
			local p = water.CFrame:PointToObjectSpace(inst.Position)
			local picture = inst:FindFirstChildOfClass("BillboardGui")
			if
				picture
				and math.abs(p.X) < water.Size.X / 2
				and math.abs(p.Y) < water.Size.Y / 2
				and math.abs(p.Z) < water.Size.Z / 2
			then
				picture.Enabled = false
			end
		end
	end
end

-- Plans the lanes of every fish, for each turn.
local function settle(tank: Tank)
	local kinds: { TankCode.Shown } = {}
	local guests: { TankLanes.Guest } = {}
	for _, item in TankCode.read(tank.code) do
		local rig = FishModel.rig(item.speciesId)
		if rig then
			local a, b = rig.box[1], rig.box[2]
			local species = Fish.byId[item.speciesId]
			local k = FishSize.scale(species, rig.box, item.weightKg)
			table.insert(kinds, item)
			table.insert(guests, {
				ahead = (a[1] + b[1]) / 2 * k,
				long = (b[1] - a[1]) * k,
				wide = (b[2] - a[2]) * k,
				high = (b[3] - a[3]) * k,
				middle = (a[3] + b[3]) / 2 * k,
				scale = k,
				cruise = rig.move.cruise * k,
			})
		end
	end
	tank.kinds, tank.turns = kinds, TankLanes.shifts(tank.size, guests)
end

-- Whose turn is it? By the server's clock, so it is the same for everybody.
local function turnOf(tank: Tank): number
	return math.floor(workspace:GetServerTimeNow() / TURN) % math.max(#tank.turns, 1) + 1
end

-- Lets the fish of this turn in. Those that were there before keep their model and glide over.
local function change(tank: Tank, now: number)
	tank.turn = turnOf(tank)
	local old = tank.fish
	local fish: { Swimmer } = {}
	for _, lane in tank.turns[tank.turn] or {} do
		local i = lane.guest
		local item = tank.kinds[i]
		local s: Swimmer = {
			shown = item,
			lane = lane,
			seed = i * 7.3 + 1,
			model = nil,
			tiny = false,
			retry = 0,
			due = 0,
			frame = 0,
			at = nil,
			from = nil,
			since = now,
		}
		for j, before in old do
			local same = before.shown
			if
				before.model
				and same.speciesId == item.speciesId
				and same.weightKg == item.weightKg
				and math.abs(before.lane.scale / lane.scale - 1) < 0.001
			then
				s.model, s.from, s.at, s.seed = before.model, before.at, before.at, before.seed
				s.tiny = before.tiny
				table.remove(old, j)
				break
			end
		end
		table.insert(fish, s)
	end
	for _, s in old do -- the ones nobody took over
		if s.model then
			s.model:glow(false)
			s.since = now
			table.insert(tank.leaving, s)
		end
	end
	tank.fish = fish
end

-- Who has a tank, which ones are near, and what is in them.
-- `pixels`: how many a stud takes up on the screen at a distance of one stud.
local function census(eye: Vector3, pixels: number, now: number)
	table.clear(shown)
	local there: { [Player]: boolean } = {}
	for _, player in
		if ReplicatedStorage:FindFirstChild("FishModels") then Players:GetPlayers() else {}
	do
		local water = waterOf(player:GetAttribute("Plot"))
		local code = player:GetAttribute(TankCode.ATTRIBUTE)
		if not water or typeof(code) ~= "string" then
			continue
		end
		local tank = tanks[player]
		local away = (water.Position - eye).Magnitude
		if away > FAR + (if tank then KEEP else 0) then
			continue
		end
		there[player] = true
		if not tank or tank.water ~= water or tank.size ~= water.Size then
			if tank then
				empty(tank)
			end
			tank = {
				water = water,
				size = water.Size,
				code = "",
				kinds = {},
				turns = {},
				turn = 0,
				fish = {},
				leaving = {},
				near = false,
				seen = true,
				away = away,
			}
			tanks[player] = tank
		end
		tank.away = away
		if tank.code ~= code then
			tank.code = code
			settle(tank)
			change(tank, now)
		elseif tank.turn ~= turnOf(tank) then
			change(tank, now)
		end
		hidePictures(water)
		table.insert(shown, tank)
	end
	for player, tank in tanks do
		if not there[player] then
			empty(tank)
			tanks[player] = nil
		end
	end
	table.sort(shown, function(a, b)
		return a.away < b.away
	end)
	for i = #shown, 1, -1 do
		local tank = shown[i]
		if i > FAR_TANKS[Smooth.level + 1] then
			empty(tank)
			table.remove(shown, i)
			continue
		end
		tank.near = i <= NEAR_TANKS[Smooth.level + 1]
			and tank.away < NEAR + (if tank.near then KEEP else 0)
		for _, s in tank.fish do
			if s.model then
				s.model:glow(tank.near)
				local part = s.model.part
				local reach = math.max(part.Size.X, part.Size.Y, part.Size.Z) / 2
				local tiny = not tank.near
					and reach * pixels / math.max(tank.away, 1)
						< TINY * (if s.tiny then 1 else 0.9)
				if tiny ~= s.tiny then
					s.tiny, s.born = tiny, nil
					part.LocalTransparencyModifier = if tiny then 1 else 0
				end
			end
		end
	end
end

-- Where a fish is, how far and how fast it has swum and how sharply it turns, all from the same path.
local function swim(
	tank: Tank,
	s: Swimmer,
	t: number,
	now: number
): (CFrame, number, number, number)
	local lane = s.lane
	local loop = lane.loop
	local model = s.model :: FishModel.FishModel
	local gone, burst = TankLanes.swim(t)
	local w, way, pace = TankLanes.find(loop, lane.speed * gone + lane.from * loop.lap)
	local a, b = loop.a, loop.b
	local cw, sw = math.cos(w), math.sin(w)
	local bend = math.min(0.3, a * b / math.sqrt((a * sw) ^ 2 + (b * cw) ^ 2) ^ 3 * lane.scale)
	local sway = t * 0.7 + lane.from * 2 * math.pi
	local at = tank.water.CFrame
		* (CFrame.fromOrientation(
			-0.1 * math.min(1, 8 / lane.long) * math.sin(sway + 2),
			math.atan2(b * cw, -a * sw) - math.pi / 2,
			bend * 0.9
		) + Vector3.new(a * cw, lane.height + 0.3 * math.sin(sway), -b * sw))
		* CFrame.new(0, 0, lane.ahead)
	local from = s.from
	if from then
		local k = (now - s.since) / GLIDE
		if k >= 1 then
			s.from = nil
		else
			at = from:Lerp(at, k * k * (3 - 2 * k))
		end
	end
	s.at = at
	return at, way / model.cruise, pace * lane.speed * burst / model.cruise, bend
end

-- New ones appear and old ones vanish softly.
local function fade(tank: Tank, t: number, now: number)
	for _, s in tank.fish do
		local model, born = s.model, s.born
		if model and born then
			local k = (now - born) / FADE
			model.part.LocalTransparencyModifier = math.clamp(1 - k, 0, 1)
			if k >= 1 then
				s.born = nil
			end
		end
	end
	for i = #tank.leaving, 1, -1 do
		local s = tank.leaving[i]
		local model = s.model :: FishModel.FishModel
		local k = (now - s.since) / FADE
		if k >= 1 then
			model:destroy()
			table.remove(tank.leaving, i)
		else
			model.part.LocalTransparencyModifier = math.max(k, if s.tiny then 1 else 0)
			if not s.from then
				model:place((swim(tank, s, t, now)))
			end
		end
	end
end

-- Cloning and scaling a model takes a moment, so one fish joins a frame, once its picture is here: all of
-- them are asked for at once, and whichever arrives first swims first.
local function hatch()
	for _, tank in shown do
		for _, s in tank.fish do
			if not s.model and os.clock() >= s.retry and FishModel.fetch(s.shown.speciesId) then
				s.retry = os.clock() + 3
				local item = s.shown
				local model = FishModel.new(item.speciesId, item.weightKg, s.lane.scale, s.seed)
				if model then
					model:glow(tank.near)
					model.model.Parent = holder
					s.model, s.due = model, 0
					model.part.LocalTransparencyModifier = 1
					s.born = os.clock()
				end
				return
			end
		end
	end
end

local function step(camera: Camera, now: number)
	frame += 1
	hatch()
	local t = workspace:GetServerTimeNow() % 86400
	local view = camera.CFrame
	local total = 0
	for _, tank in shown do
		local off = tank.water.Position - view.Position
		tank.seen = off.Magnitude < tank.size.Magnitude * 0.7 or off.Unit:Dot(view.LookVector) > 0.3
		total += #tank.fish
		fade(tank, t, now)
	end

	-- bones, in turns, until this frame's share is used up
	local spent, most = 0, BONES[Smooth.level + 1]
	for _ = 1, total do
		if turn >= total then
			turn = 0
		end
		local i, tank = turn, shown[1]
		for _, each in shown do
			tank = each
			if i < #each.fish then
				break
			end
			i -= #each.fish
		end
		local s = tank.fish[i + 1]
		local model = s.model
		if model and tank.seen and not s.tiny and now >= s.due then
			if spent > 0 and spent + model.bones > most then
				break
			end
			spent += model.bones
			s.due = if tank.near then 0 else now + SLOW
			s.frame = frame
			local at, gone, pace, bend = swim(tank, s, t, now)
			model:step(at, gone, pace, bend, t)
		end
		turn += 1
	end

	-- the rest only move along, far ones on every second frame
	for _, tank in shown do
		if tank.seen and (tank.near or frame % 2 == 0) then
			for _, s in tank.fish do
				if s.model and not s.tiny and s.frame ~= frame then
					s.model:place((swim(tank, s, t, now)))
				end
			end
		end
	end
end

function TankFish.start()
	holder = Instance.new("Folder")
	holder.Name = "TankFish"
	holder.Parent = workspace
	local looked = -math.huge
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local now = os.clock()
		if now - looked > CENSUS then
			looked = now
			local pixels = camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView / 2))
			census(camera.CFrame.Position, pixels, now)
		end
		if #shown > 0 then
			step(camera, now)
		end
	end)
end

return TankFish
