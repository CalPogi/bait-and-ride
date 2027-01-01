--!strict
-- What a Legendary or a Mythic wears on top of its model: a rim of light in its own colour and a few
-- small things it leaves in the water. The phoenix's fire is a trail behind every fin tip, so it stays
-- where the fin was. A first, cheap version of the looks in tools/fish/board/engine.js, with only
-- pictures that come with Roblox. FishModel:glow() turns it on, for near fish only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local FishPose = require(script.Parent.FishPose)

local STAR = "rbxasset://textures/particles/sparkles_main.dds"
local FLAME_FROM = 0.85 -- flames start this far along a fin or further: only the tips burn

type Look = {
	rim: Color3,
	fill: Color3,
	shine: number, -- how much of the fill shows
	specks: Color3,
	rate: number, -- specks a second
	size: number, -- of a speck, as a share of the fish's length
	life: number,
	rise: number, -- studs a second, upwards
	flash: boolean?, -- its rim flickers like lightning
}

local GOLD: Look = {
	rim = Color3.fromRGB(255, 240, 179),
	fill = Color3.fromRGB(255, 227, 133),
	shine = 0.1,
	specks = Color3.fromRGB(255, 249, 214),
	rate = 3,
	size = 0.05,
	life = 1.1,
	rise = 0,
}
local MYTHIC: { [string]: Look } = {
	["phoenix-fish"] = {
		rim = Color3.fromRGB(255, 148, 41),
		fill = Color3.fromRGB(255, 61, 10),
		shine = 0.12,
		specks = Color3.fromRGB(255, 178, 56),
		rate = 7,
		size = 0.045,
		life = 1,
		rise = 0.8,
	},
	["sakura-bream"] = {
		rim = Color3.fromRGB(255, 173, 217),
		fill = Color3.fromRGB(255, 92, 168),
		shine = 0.12,
		specks = Color3.fromRGB(255, 189, 224),
		rate = 7,
		size = 0.06,
		life = 2,
		rise = -0.4,
	},
	["storm-swordfish"] = {
		rim = Color3.fromRGB(150, 130, 255),
		fill = Color3.fromRGB(92, 66, 255),
		shine = 0.14,
		specks = Color3.fromRGB(170, 235, 255),
		rate = 12,
		size = 0.06,
		life = 0.3,
		rise = 0,
		flash = true,
	},
	["sea-serpent"] = {
		rim = Color3.fromRGB(66, 242, 204),
		fill = Color3.fromRGB(10, 158, 158),
		shine = 0.12,
		specks = Color3.fromRGB(170, 255, 230),
		rate = 7,
		size = 0.04,
		life = 1.8,
		rise = 1.1,
	},
}
-- Drawn as solid colour: added light turns pale against the bright sky and water.
local FIRE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 56)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 132, 24)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(240, 62, 12)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 22, 8)),
})

type Flame = { bone: Bone, at: Vector3, top: Attachment, low: Attachment }
type Fields = {
	parts: { Instance },
	rim: Highlight,
	look: Look,
	part: MeshPart,
	flames: { Flame },
	half: Vector3, -- half the width of a flame
}

local FishGlow = {}
FishGlow.__index = FishGlow
export type Glow = typeof(setmetatable({} :: Fields, FishGlow))

local function specks(part: MeshPart, look: Look, long: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = STAR
	e.Color = ColorSequence.new(look.specks)
	e.LightEmission, e.LightInfluence = 1, 0
	e.Rate = look.rate
	e.Lifetime = NumberRange.new(look.life * 0.7, look.life * 1.3)
	-- each opens and closes again, like a glint
	local size = long * look.size
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, size, size * 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Speed = NumberRange.new(0, 0.15)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 90)
	e.Acceleration = Vector3.new(0, look.rise, 0)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.Parent = part
	return e
end

-- A trail behind each fin tip. The tips are attachments of the part that step() carries along with the
-- bones, because an attachment inside a bone stays at the bone's rest.
local function burn(part: MeshPart, pose: FishPose.Pose, into: { Instance }): { Flame }
	local list: { Flame } = {}
	local lit: { [string]: boolean } = {}
	for _, f in pose.rig.flames or {} :: { { any } } do
		local name, at, far = f[1] :: string, f[2] :: { number }, f[3] :: number
		if lit[name] or far < FLAME_FROM then
			continue
		end
		local bone, inside = FishPose.inside(pose, name, at)
		if not bone then
			continue
		end
		lit[name] = true
		local top, low = Instance.new("Attachment"), Instance.new("Attachment")
		top.Parent, low.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = top, low
		trail.FaceCamera = true
		trail.Color = FIRE
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.15, 0.12),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		-- narrow at the fin too, or each flame starts with a square end
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.2, 0.95),
			NumberSequenceKeypoint.new(0.55, 0.6),
			NumberSequenceKeypoint.new(1, 0),
		})
		trail.LightEmission, trail.LightInfluence = 0.1, 0
		trail.Lifetime = 1.3
		trail.MinLength = 0.05
		trail.Parent = part
		table.insert(into, top)
		table.insert(into, low)
		table.insert(into, trail)
		table.insert(list, { bone = bone, at = inside, top = top, low = low })
	end
	return list
end

-- nil for a fish that doesn't glow.
function FishGlow.new(part: MeshPart, speciesId: string, pose: FishPose.Pose): Glow?
	local species = Fish.byId[speciesId]
	local look = MYTHIC[speciesId]
		or (if species and species.rarity == "Legendary" then GOLD else nil)
	if not look then
		return nil
	end
	local box = pose.rig.box
	local long = (box[2][1] - box[1][1]) * pose.scale

	local rim = Instance.new("Highlight")
	rim.OutlineColor, rim.FillColor = look.rim, look.fill
	rim.OutlineTransparency, rim.FillTransparency = 0.25, 1 - look.shine
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Adornee = part
	rim.Parent = part

	local parts: { Instance } = { rim, specks(part, look, long) }
	return setmetatable(
		{
			parts = parts,
			rim = rim,
			look = look,
			part = part,
			flames = burn(part, pose, parts),
			half = Vector3.new(0, 0.025 * long, 0),
		} :: Fields,
		FishGlow
	)
end

-- After the bones have moved.
function FishGlow.step(self: Glow, t: number)
	if #self.flames > 0 then
		local home = self.part.CFrame
		for _, f in self.flames do
			local tip = home:PointToObjectSpace(f.bone.TransformedWorldCFrame * f.at)
			f.top.Position, f.low.Position = tip + self.half, tip - self.half
		end
	end
	if self.look.flash then
		-- two quick strikes every couple of seconds
		local beat = t % 2.3
		local lit = beat < 0.08 or (beat > 0.16 and beat < 0.3)
		self.rim.OutlineTransparency = if lit then 0 else 0.35
		self.rim.FillTransparency = if lit then 0.45 else 1 - self.look.shine
	end
end

function FishGlow.destroy(self: Glow)
	for _, inst in self.parts do
		inst:Destroy()
	end
	table.clear(self.flames)
end

return FishGlow
