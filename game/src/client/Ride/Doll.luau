--!strict
-- A copy of the player that the ride poses by hand. The real character stays with the physics (it is moved
-- along, unseen, so the server and other players know where it is); the copy has no joints at all, and every
-- frame each part is put where the pose wants it. That way the same poses fit every avatar, tall or short,
-- and it does not matter how Roblox joins the parts.
--
-- A pose says where the hips, hands and feet are, for a figure whose legs are 2.05 studs long; elbows and
-- knees follow. Hands: from the middle of the feet. -Z is ahead.

local Num = require(script.Parent.Num)
local Stage = require(script.Parent.Stage)
local mix = Num.mix

export type Pose = {
	hip: Vector3,
	lean: number,
	side: number,
	twist: number,
	look: number,
	nod: number,
	handR: Vector3,
	handL: Vector3,
	free: number, -- 0: the left hand holds the rod too
	footL: Vector3,
	footR: Vector3,
	rodE: number, -- how high the rod points, and how far to the right
	rodS: number,
	toes: number,
}

type Limb = {
	part: BasePart,
	top: Vector3,
	bottom: Vector3,
	long: number,
	back: CFrame, -- from the limb's own axes to the part
}

local Doll = {}
Doll.__index = Doll

type Fields = {
	model: Model,
	k: number, -- how much larger than the poses' figure
	grip: Vector3, -- the right palm, in the lane's space
	parts: { [string]: BasePart },
	limbs: { [string]: Limb },
	extras: { { part: BasePart, to: string, offset: CFrame } },
	whole: boolean, -- an R6 avatar: moved in one piece
	all: { BasePart },
	ankle: number,
}
export type Doll = typeof(setmetatable({} :: Fields, Doll))

function Doll.mix(a: Pose, b: Pose, t: number): Pose
	if t <= 0 then
		return a
	elseif t >= 1 then
		return b
	end
	return {
		hip = a.hip:Lerp(b.hip, t),
		lean = mix(a.lean, b.lean, t),
		side = mix(a.side, b.side, t),
		twist = mix(a.twist, b.twist, t),
		look = mix(a.look, b.look, t),
		nod = mix(a.nod, b.nod, t),
		handR = a.handR:Lerp(b.handR, t),
		handL = a.handL:Lerp(b.handL, t),
		free = mix(a.free, b.free, t),
		footL = a.footL:Lerp(b.footL, t),
		footR = a.footR:Lerp(b.footR, t),
		rodE = mix(a.rodE, b.rodE, t),
		rodS = mix(a.rodS, b.rodS, t),
		toes = mix(a.toes, b.toes, t),
	}
end

local function spot(part: Instance?, name: string): Vector3?
	local a = part and part:FindFirstChild(name)
	return if a and a:IsA("Attachment") then a.Position else nil
end

-- Axes along a limb: Y from its bottom to its top, -Z to the front.
local function along(top: Vector3, bottom: Vector3, front: Vector3): CFrame
	local y = top - bottom
	y = if y.Magnitude > 1e-4 then y.Unit else Vector3.yAxis
	local x = front:Cross(y)
	x = if x.Magnitude > 1e-4 then x.Unit else Vector3.xAxis
	return CFrame.fromMatrix(top, x, y, x:Cross(y))
end

local LIMBS = { -- part, its upper joint, its lower joint
	{ "UpperArm", "Shoulder", "Elbow" },
	{ "LowerArm", "Elbow", "Wrist" },
	{ "UpperLeg", "Hip", "Knee" },
	{ "LowerLeg", "Knee", "Ankle" },
}
local BODY = { "LowerTorso", "UpperTorso", "Head" }

function Doll.new(character: Model): Doll?
	local was = character.Archivable
	character.Archivable = true
	local model = character:Clone()
	character.Archivable = was
	if not model then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		model:Destroy()
		return nil
	end

	local parts: { [string]: BasePart } = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			parts[p.Name] = p
		end
	end
	-- What is worn, and how it sits on the body part it is fixed to. Read before the joints go.
	local extras: { { part: BasePart, to: string, offset: CFrame } } = {}
	local whole = parts.UpperTorso == nil
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		d.Anchored = true
		d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		d.LocalTransparencyModifier = 0
		if whole then
			table.insert(
				extras,
				{ part = d, to = "", offset = root.CFrame:ToObjectSpace(d.CFrame) }
			)
		elseif parts[d.Name] ~= d then
			local to = "Head"
			for _, j in d:GetChildren() do
				if j:IsA("Weld") or j:IsA("WeldConstraint") or j:IsA("Motor6D") then
					local other = if j.Part0 == d then j.Part1 else j.Part0
					if other and parts[other.Name] == other then
						to = other.Name
					end
				end
			end
			local holder = parts[to]
			if holder then
				table.insert(
					extras,
					{ part = d, to = to, offset = holder.CFrame:ToObjectSpace(d.CFrame) }
				)
			end
		end
	end
	for _, d in model:GetDescendants() do
		if
			d:IsA("JointInstance")
			or d:IsA("Constraint")
			or d:IsA("WeldConstraint")
			or d:IsA("BaseScript")
			or d:IsA("Sound")
			or d:IsA("BillboardGui")
			or d:IsA("Tool")
			or d:IsA("ForceField")
			or d:IsA("Animator")
		then
			d:Destroy()
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") -- shirts and skin colours need one
	if humanoid then
		humanoid.BreakJointsOnDeath = false
		humanoid.RequiresNeck = false
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		humanoid.EvaluateStateMachine = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end

	local limbs: { [string]: Limb } = {}
	if not whole then
		for _, side in { "Left", "Right" } do
			for _, q in LIMBS do
				local part = parts[side .. q[1]]
				local top = spot(part, side .. q[2] .. "RigAttachment")
				local bottom = spot(part, side .. q[3] .. "RigAttachment")
				if part and top and bottom then
					limbs[side .. q[1]] = {
						part = part,
						top = top,
						bottom = bottom,
						long = (top - bottom).Magnitude,
						back = along(top, bottom, -Vector3.zAxis):Inverse(),
					}
				end
			end
		end
		for _, name in BODY do
			if not parts[name] then
				model:Destroy()
				return nil
			end
		end
	end
	local thigh, shin = limbs.LeftUpperLeg, limbs.LeftLowerLeg
	local foot = parts.LeftFoot
	local ankleAt = spot(foot, "LeftAnkleRigAttachment")
	local all: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(all, d)
		end
	end
	model.Name = "Rider"
	model.Parent = Stage.folder()
	return setmetatable(
		{
			model = model,
			k = if thigh and shin then (thigh.long + shin.long) / 2.05 else 1,
			grip = Vector3.zero,
			parts = parts,
			limbs = limbs,
			extras = extras,
			whole = whole,
			all = all,
			ankle = if foot and ankleAt then foot.Size.Y / 2 + ankleAt.Y else 0.35,
		} :: Fields,
		Doll
	)
end

-- Where the middle joint and the end of a two-part limb go.
local function bendAt(
	a: Vector3,
	b: Vector3,
	l1: number,
	l2: number,
	way: Vector3
): (Vector3, Vector3)
	local d = b - a
	local len = math.clamp(d.Magnitude, 0.05, (l1 + l2) * 0.999)
	d = if d.Magnitude > 1e-4 then d.Unit else -Vector3.yAxis
	local x = (l1 * l1 - l2 * l2 + len * len) / (2 * len)
	local h = math.sqrt(math.max(0, l1 * l1 - x * x))
	local w = way - d * way:Dot(d)
	w = if w.Magnitude > 1e-4 then w.Unit else Vector3.xAxis
	return a + d * x + w * h, a + d * len
end

-- me: the point between the feet and the way the player faces, in the lane's space.
function Doll.put(self: Doll, me: CFrame, p: Pose)
	local k = self.k
	if self.whole then
		local at = me * CFrame.new(0, p.hip.Y + 0.7, 0) * CFrame.Angles(p.lean * 0.5, p.twist, 0)
		for _, e in self.extras do
			Stage.move(e.part, at * e.offset)
		end
		self.grip = at * Vector3.new(1.5, -0.6, -0.8)
		return
	end
	local parts, limbs = self.parts, self.limbs
	local q = CFrame.fromEulerAnglesYXZ(p.lean, p.twist, p.side)
	local placed: { [string]: CFrame } = {}
	local function set(name: string, cf: CFrame)
		placed[name] = cf
		local part = parts[name]
		if part then
			Stage.move(part, me * cf)
		end
	end
	local function joint(on: string, name: string): Vector3
		return placed[on] * (spot(parts[on], name .. "RigAttachment") or Vector3.zero)
	end
	local lower = parts.LowerTorso
	local hips = (
		(spot(lower, "LeftHipRigAttachment") or Vector3.zero)
		+ (spot(lower, "RightHipRigAttachment") or Vector3.zero)
	) / 2
	set("LowerTorso", CFrame.new(p.hip * k) * q * CFrame.new(-hips))
	set(
		"UpperTorso",
		CFrame.new(joint("LowerTorso", "Waist"))
			* q
			* CFrame.new(-(spot(parts.UpperTorso, "WaistRigAttachment") or Vector3.zero))
	)
	set(
		"Head",
		CFrame.new(joint("UpperTorso", "Neck"))
			* CFrame.fromEulerAnglesYXZ(p.nod, p.look, p.side * 0.4)
			* CFrame.new(-(spot(parts.Head, "NeckRigAttachment") or Vector3.zero))
	)
	local front = q.LookVector
	for _, side in { "Left", "Right" } do
		local s = if side == "Left" then -1 else 1
		local function lay(name: string, a: Vector3, b: Vector3)
			local limb = limbs[side .. name]
			if limb then
				set(side .. name, along(a, b, front) * limb.back)
			end
		end
		local ua, la = limbs[side .. "UpperArm"], limbs[side .. "LowerArm"]
		if ua and la then
			local shoulder = joint("UpperTorso", side .. "Shoulder")
			local hand = (if s < 0 then p.handL else p.handR) * k
			local elbow, wrist = bendAt(
				shoulder,
				hand,
				ua.long,
				la.long,
				q:VectorToWorldSpace(Vector3.new(s * 0.7, -1, 0.5))
			)
			lay("UpperArm", shoulder, elbow)
			lay("LowerArm", elbow, wrist)
			local palm = parts[side .. "Hand"]
			local at = spot(palm, side .. "WristRigAttachment")
			if at then
				set(side .. "Hand", along(wrist, wrist + (wrist - elbow), front) * CFrame.new(-at))
			end
			if s > 0 then
				self.grip = me * (wrist + (wrist - elbow).Unit * 0.12 * k)
			end
		end
		local ul, ll = limbs[side .. "UpperLeg"], limbs[side .. "LowerLeg"]
		if ul and ll then
			local hip = joint("LowerTorso", side .. "Hip")
			local foot = (if s < 0 then p.footL else p.footR) * k + Vector3.yAxis * self.ankle
			local knee, ankle = bendAt(
				hip,
				foot,
				ul.long,
				ll.long,
				q:VectorToWorldSpace(Vector3.new(s * 0.5, 0.25, -1))
			)
			lay("UpperLeg", hip, knee)
			lay("LowerLeg", knee, ankle)
			local at = spot(parts[side .. "Foot"], side .. "AnkleRigAttachment")
			if at then
				set(
					side .. "Foot",
					CFrame.new(ankle) * CFrame.Angles(0, p.toes, 0) * CFrame.new(-at)
				)
			end
		end
	end
	for _, e in self.extras do
		local on = placed[e.to]
		if on then
			Stage.move(e.part, me * on * e.offset)
		end
	end
end

function Doll.hide(self: Doll)
	for _, p in self.all do
		Stage.hide(p)
	end
end

function Doll.destroy(self: Doll)
	self.model:Destroy()
end

return Doll
