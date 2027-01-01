--!strict
--!native
--!optimize 2
-- Moves the bones of one fish: the same motion as pose() in tools/fish/board/engine.js, where it was
-- designed and approved. Change it there first, then here.
--
-- Shared/Data/FishRigs says how each bone moves, in the fish's own axes: x forward, y left, z up, turns
-- as axis times degrees. new() turns all of that once into the bone's own space, so a frame only adds
-- up vectors. Bone.Transform sits on top of the bone's rest, and an import can leave rests turned, so
-- both the rest turns and the way the mesh sits in its part are measured from the bones themselves.

type Triple = { number }
type Wave = { any } -- axis, degrees, beats, radians a second, lag, degrees at rest

export type RigBone = {
	name: string,
	parent: string?,
	pivot: Triple,
	swing: { Wave }?,
	slide: { Wave }?,
	live: Triple?, -- degrees it is held turned while it swims
	trail: Triple?, -- degrees it folds back in a glide
	bend: number?, -- its share of a turn of the path
	fold: Triple?, -- how far an eyelid slides to shut
	shut: Triple?, -- how far a jaw slides to shut
}
export type Rig = {
	box: { Triple }, -- lowest and highest corner
	seed: number,
	move: {
		beat: number, -- tail beats a second at cruising speed
		cruise: number, -- studs a second, before scaling
		glide: number,
		mouth: Triple,
		blink: number,
		rest: number?,
		burst: Triple?,
	},
	bones: { RigBone },
	flames: { { any } }?,
}

type Joint = {
	bone: Bone,
	turn: Vector3, -- radians
	trail: Vector3,
	bend: Vector3,
	gazeX: Vector3,
	gazeY: Vector3,
	slide: Vector3, -- studs
	fold: Vector3,
	jaw: Vector3,
	first: number, -- its swings are waves first .. split - 1, its slides split .. last
	split: number,
	last: number,
}
export type Pose = {
	joints: { Joint },
	bones: { [string]: Bone },
	at: { [string]: CFrame }, -- where each bone rests inside the part
	-- the waves of all bones, one after another
	size: { Vector3 },
	beats: { number },
	rate: { number },
	lag: { number },
	rig: Rig,
	seed: number,
	scale: number, -- studs for each unit of the rig
	origin: CFrame, -- the fish's origin inside the part, facing -Z
}

local RAD = math.pi / 180
local TAU = 2 * math.pi
local ZERO = Vector3.new(0, 0, 0)

local sin, floor, clamp = math.sin, math.floor, math.clamp

local function smooth(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- A steady random number from 0 to 1.
local function dice(n: number): number
	local s = sin(n * 127.1 + 311.7) * 43758.5453
	return s - floor(s)
end

local function wink(a: number, t: number): number
	return smooth(a, a + 0.08, t) * (1 - smooth(a + 0.12, a + 0.30, t))
end

-- A blink: 0 open, 1 shut. It snaps shut and opens softer, at uneven moments, now and then twice.
local function lids(t: number, gap: number, seed: number): number
	local n = floor(t / gap)
	local at = (n + 0.15 + 0.5 * dice(n + seed)) * gap
	local again = if dice(n * 3.7 + seed) < 0.2 then wink(at + 0.36, t) else 0
	return math.max(wink(at, t), again)
end

-- Where the eyes look, in degrees: they jump to a new spot, then rest there.
local function look(i: number, seed: number): (number, number)
	if dice(i + seed) < 0.3 then
		return 0, 0
	end
	return (dice(i * 1.3 + seed) - 0.5) * 28, (dice(i * 2.1 + seed) - 0.5) * 22
end
local function gaze(t: number, seed: number): (number, number)
	local n = floor(t / 1.15)
	local k = smooth(0, 0.12, t - n * 1.15)
	local ax, ay = look(n - 1, seed)
	local bx, by = look(n, seed)
	return ax + (bx - ax) * k, ay + (by - ay) * k
end

-- How wide the mouth is. With `rest` it stays shut in a smile and opens softly about once in that many
-- seconds; without, it breathes, takes a big gulp now and then and rests shut in between.
local function gulp(t: number, mouth: Triple, seed: number, rest: number?): number
	local open, by, speed = mouth[1], mouth[2], mouth[3]
	if rest then
		local s = t + rest * dice(seed + 5)
		local n = floor(s / rest)
		local a = (n + 0.1 + 0.7 * dice(n * 1.9 + seed)) * rest
		return open * smooth(a, a + 0.45, s) * (1 - smooth(a + 0.9, a + 1.5, s))
	end
	local n = floor(t / 5)
	local a = (n + 0.2 + 0.5 * dice(n * 1.9 + seed)) * 5
	local big = smooth(a, a + 0.25, t) * (1 - smooth(a + 0.55, a + 0.9, t))
	local c = floor(t / 2.9)
	local s = (c + 0.1 + 0.35 * dice(c * 2.3 + seed + 7)) * 2.9
	local shut = smooth(s, s + 0.3, t) * (1 - smooth(s + 0.95, s + 1.35, t))
	local breath = math.max(0, open + by * sin(t * speed + seed))
	return math.min(1, breath * (1 - big) + big) * (1 - shut)
end

local FishPose = {}

-- The fish's axes in Roblox: it faces -Z.
local function toStuds(x: number, y: number, z: number): Vector3
	return Vector3.new(-y, z, -x)
end

-- Finds the bones and where each one rests inside the part.
local function rests(part: Instance): ({ [string]: Bone }, { [string]: CFrame })
	local bones: { [string]: Bone } = {}
	local at: { [string]: CFrame } = {}
	local function walk(inst: Instance, cf: CFrame)
		for _, child in inst:GetChildren() do
			if child:IsA("Bone") then
				local here = cf * child.CFrame
				bones[child.Name], at[child.Name] = child, here
				walk(child, here)
			end
		end
	end
	walk(part, CFrame.new(0, 0, 0))
	return bones, at
end

-- `part` is the skinned mesh at the size it will be shown: its bone "Root" is the fish's origin, and the
-- bones of the rig sit under it. Returns nil when the bones don't fit the rig.
function FishPose.new(part: Instance, rig: Rig, seed: number?): Pose?
	local bones, at = rests(part)
	local root = at.Root
	if not root then
		return nil
	end

	-- How the fish is turned inside the part, and its scale: the quarter turn that best lays the rig's
	-- pivots over the bones.
	local best, turned, scale = -math.huge, CFrame.new(0, 0, 0), 1
	for quarter = 0, 3 do
		local turn = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), quarter * math.pi / 2)
		local match, size = 0, 0
		for _, b in rig.bones do
			local here = at[b.name]
			if here then
				local want = toStuds(b.pivot[1], b.pivot[2], b.pivot[3])
				match += turn:VectorToWorldSpace(want):Dot(here.Position - root.Position)
				size += want:Dot(want)
			end
		end
		if size > 0 and match / size > best then
			best, turned, scale = match / size, turn, match / size
		end
	end
	if best <= 0 then
		return nil
	end

	local pose: Pose = {
		joints = {},
		bones = bones,
		at = at,
		size = {},
		beats = {},
		rate = {},
		lag = {},
		rig = rig,
		seed = seed or rig.seed,
		scale = scale,
		origin = CFrame.new(root.Position) * turned,
	}
	for _, b in rig.bones do
		local bone = bones[b.name]
		if not bone then
			continue
		end
		local rest = at[b.name]
		-- a vector in the fish's axes, seen from the resting bone
		local function own(v: Triple?, k: number): Vector3
			if not v then
				return ZERO
			end
			return rest:VectorToObjectSpace(turned:VectorToWorldSpace(toStuds(v[1], v[2], v[3])))
				* k
		end
		local function waves(list: { Wave }?, k: number): Vector3
			local still = ZERO
			for _, w in list or {} :: { Wave } do
				local axis = own(w[1], k)
				still += axis * (w[6] or 0)
				table.insert(pose.size, axis * w[2])
				table.insert(pose.beats, w[3])
				table.insert(pose.rate, w[4])
				table.insert(pose.lag, w[5])
			end
			return still
		end
		local eye = string.sub(b.name, 1, 3) == "Eye"
		local first = #pose.size + 1
		local held = waves(b.swing, RAD)
		local split = #pose.size + 1
		local moved = waves(b.slide, scale)
		local joint: Joint = {
			bone = bone,
			turn = own(b.live, RAD) + held,
			trail = own(b.trail, RAD),
			bend = own({ 0, 0, -(b.bend or 0) }, 1),
			gazeX = if eye then own({ 0, 0, 1 }, RAD) else ZERO,
			gazeY = if eye then own({ 0, 1, 0 }, RAD) else ZERO,
			slide = moved,
			fold = own(b.fold, scale),
			jaw = own(b.shut, scale),
			first = first,
			split = split,
			last = #pose.size,
		}
		-- bones that only hold others up never move
		if eye or b.live or b.trail or b.bend or b.fold or b.shut or joint.last >= first then
			table.insert(pose.joints, joint)
		end
	end
	return pose
end

-- A point of the resting fish (in the rig's axes), as the bone that carries it sees it.
function FishPose.inside(pose: Pose, name: string, point: Triple): (Bone?, Vector3)
	local bone = pose.bones[name]
	if not bone then
		return nil, ZERO
	end
	local here = pose.origin * (toStuds(point[1], point[2], point[3]) * pose.scale)
	return bone, pose.at[name]:PointToObjectSpace(here)
end

-- Poses every bone at time `t`. `gone`: how far it has swum, in seconds of cruising; `pace`: its speed,
-- 1 = cruising. Fins and tail follow these two, so they beat faster and wider when it speeds up. `bend`:
-- how sharply its path turns, in radians a rig unit.
function FishPose.step(pose: Pose, t: number, gone: number, pace: number, bend: number)
	local rig, seed = pose.rig, pose.seed
	local move = rig.move
	local burst = move.burst
	local swum = TAU * move.beat * gone
	local loose, power = 1, math.min(1.2, 0.6 + 0.4 * pace)
	if burst then -- how wide it beats when it glides and when it pushes
		local push = smooth(0.65, 1.4, pace)
		loose, power = 1 - push, burst[1] + (burst[2] - burst[1]) * push
	end
	local shut = lids(t, move.blink, seed)
	local gx, gy = gaze(t, seed)
	local closed = 1 - gulp(t, move.mouth, seed, move.rest)

	local size, beats, rate, lag = pose.size, pose.beats, pose.rate, pose.lag
	for _, j in pose.joints do
		local v = j.turn + j.trail * loose + j.bend * bend + j.gazeX * gx + j.gazeY * gy
		local p = j.slide + j.fold * shut + j.jaw * closed
		local split = j.split
		for i = j.first, j.last do
			local kb = beats[i]
			local s = sin(kb * swum + rate[i] * gone - lag[i])
			if kb ~= 0 then
				s *= power
			end
			if i < split then
				v += size[i] * s
			else
				p += size[i] * s
			end
		end
		local angle = v.Magnitude
		j.bone.Transform = if angle > 1e-6
			then CFrame.fromAxisAngle(v / angle, angle) + p
			else CFrame.new(p)
	end
end

return table.freeze(FishPose)
