-- The waterfall behind the plaza: a curtain of scrolling water ribbons pouring over the lip of the stream,
-- foam and spray where it lands, real terrain water in the stream bed above. Self-contained: build.luau
-- pastes it in, and it can be run on its own in an open place (it replaces the old one).
-- Roblox axes; the lip runs x -19..-2 at height 45, the plunge pool is the lagoon at y 0.
local FLOW = "rbxassetid://__FLOW__"
local hub = (workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Hub")) or workspace
for _, name in { "Falls", "FallsFlow", "Splash" } do
	local old = hub:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local falls = Instance.new("Model")
falls.Name = "Falls"

local function holder(name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, cf, size
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow =
		true, false, false, false, false
	p.Transparency = 1
	p.Parent = falls
	return p
end
local base = holder("Ribbons", CFrame.new(-10.5, 22, -18), Vector3.one)
-- an attachment whose Axis (the curve direction) is `axis` and whose second axis (the ribbon's width) runs along x
local function att(pos: Vector3, axis: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = base
	a.WorldCFrame = CFrame.fromMatrix(pos, axis, Vector3.xAxis)
	return a
end
local function ribbon(a0: Attachment, a1: Attachment, props: { [string]: any })
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera, b.Texture, b.TextureMode, b.Segments = false, FLOW, Enum.TextureMode.Wrap, 16
	b.LightInfluence = 0.55
	for k, v in props do
		(b :: any)[k] = v
	end
	b.Parent = base
end

-- the curtain: a deep blue back layer and a faster white front layer, each in overlapping strips with
-- slightly different speeds so the water never scrolls as one flat sheet
for i = 0, 5 do
	local x = -17.6 + i * 3.05
	-- the two outer strips are narrower, start lower and fade at their edge, so the curtain has ragged sides, not a ruled rectangle
	local edge = i == 0 or i == 5
	local nar = if edge then 0.62 else 1
	local lipY, lipZ = 45 - (i % 2) * 0.6 - (if edge then 1.4 else 0), -20.6
	for layer = 0, 1 do
		local front = layer == 1
		local z0 = lipZ + (if front then 0.5 else 0)
		local top = att(Vector3.new(x, lipY + (if front then 0.3 else 0), z0), Vector3.zAxis)
		local low = att(
			Vector3.new(x + (i % 2 - 0.5) * 0.6, 0.4, -15.2 + (if front then 0.6 else 0)),
			-Vector3.yAxis
		)
		ribbon(top, low, {
			Width0 = (if front then 3.4 else 3.9) * nar,
			Width1 = (if front then 4.4 else 4.8) * (if edge then 0.8 else 1),
			CurveSize0 = 4.5,
			CurveSize1 = 9,
			-- the back is plain water colour (no texture): clear cyan at the lip, deeper in the middle, whiter as it lands
			Texture = if front then FLOW else "",
			TextureLength = 14 + (i % 3) * 2,
			TextureSpeed = 1.6 + i * 0.11,
			Color = if front
				then ColorSequence.new(Color3.fromRGB(255, 255, 255))
				else ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 215, 240)),
					ColorSequenceKeypoint.new(0.5, Color3.fromRGB(40, 150, 210)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 215, 235)),
				}),
			Transparency = if front
				then NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.1),
					NumberSequenceKeypoint.new(0.8, 0),
					NumberSequenceKeypoint.new(1, 0.3),
				})
				else NumberSequence.new(if edge then 0.3 else 0.08),
			LightEmission = if front then 0.25 else 0.05,
			ZOffset = if front then 1 else 0,
		})
	end
end

-- the stream on top: real water in the bed, and flat ribbons sliding toward the lip
local terrain = workspace.Terrain
terrain:FillBlock(CFrame.new(-10.5, 43.4, -38), Vector3.new(14, 3, 34), Enum.Material.Water)
for i = 0, 2 do
	local x = -15 + i * 4.5
	ribbon(
		att(Vector3.new(x, 45.2, -50), Vector3.yAxis),
		att(Vector3.new(x, 45.25, -20.8), Vector3.yAxis),
		{
			Width0 = 4.2,
			Width1 = 5,
			TextureLength = 9,
			TextureSpeed = 0.9 + i * 0.1,
			Color = ColorSequence.new(Color3.fromRGB(225, 248, 255)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, 0.55),
				NumberSequenceKeypoint.new(1, 0.35),
			}),
			LightEmission = 0.3,
		}
	)
end

-- a band of white water rolling over the lip, and a ring of foam where the curtain lands, so neither end is a hard straight edge
local function flat(a: Vector3, b: Vector3, width: number, speed: number, trans: number)
	local d = (b - a).Unit
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = base, base
	a0.WorldCFrame = CFrame.fromMatrix(a, d, d:Cross(Vector3.yAxis).Unit)
	a1.WorldCFrame = CFrame.fromMatrix(b, d, d:Cross(Vector3.yAxis).Unit)
	ribbon(a0, a1, {
		Width0 = width,
		Width1 = width,
		TextureLength = 6,
		TextureSpeed = speed,
		Color = ColorSequence.new(Color3.fromRGB(250, 255, 255)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, trans),
			NumberSequenceKeypoint.new(0.85, trans),
			NumberSequenceKeypoint.new(1, 1),
		}),
		LightEmission = 0.35,
		ZOffset = 2,
	})
end
flat(Vector3.new(-19.2, 45.35, -20.4), Vector3.new(-1.8, 45.35, -20.4), 1.6, 0.8, 0.2)
for k = 0, 2 do
	flat(Vector3.new(-21 + k * 0.6, 0.55 + k * 0.03, -15.6 + k * 1.3), Vector3.new(0 - k * 0.6, 0.55 + k * 0.03, -15.2 + k * 1.3), 2.6 - k * 0.5, -(0.5 + k * 0.25), 0.15 + k * 0.2)
end

-- white water where it pours over the lip
local lip = holder("Lip", CFrame.new(-10.5, 45.3, -20.2), Vector3.new(17, 0.5, 1.5))
local soft = "rbxasset://textures/particles/smoke_main.dds"
local function emitter(parent: Part, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightInfluence = soft, 0.5
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
end
emitter(lip, {
	Color = ColorSequence.new(Color3.fromRGB(250, 255, 255)),
	Size = NumberSequence.new(1.6, 2.6),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Lifetime = NumberRange.new(0.6, 1),
	Rate = 30,
	Speed = NumberRange.new(2, 4),
	EmissionDirection = Enum.NormalId.Back,
	Acceleration = Vector3.new(0, -12, 0),
	SpreadAngle = Vector2.new(15, 15),
})

-- the plunge: churning foam on the pool, spray thrown up, and mist drifting out over the lagoon
local pool = holder("Plunge", CFrame.new(-10.5, 0.5, -14.5), Vector3.new(18, 1, 5))
emitter(pool, {
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
	Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 2),
		NumberSequenceKeypoint.new(1, 5),
	}),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.25, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Lifetime = NumberRange.new(0.9, 1.6),
	Rate = 45,
	Speed = NumberRange.new(1, 3),
	SpreadAngle = Vector2.new(80, 80),
	Acceleration = Vector3.new(0, -1, 0),
	RotSpeed = NumberRange.new(-40, 40),
	Rotation = NumberRange.new(0, 360),
})
emitter(pool, {
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(240, 252, 255)),
	Size = NumberSequence.new(0.7, 0.2),
	Transparency = NumberSequence.new(0.1, 1),
	Lifetime = NumberRange.new(0.5, 0.9),
	Rate = 70,
	Speed = NumberRange.new(9, 15),
	SpreadAngle = Vector2.new(35, 35),
	Acceleration = Vector3.new(0, -40, 0),
})
emitter(pool, {
	Color = ColorSequence.new(Color3.fromRGB(235, 250, 255)),
	Size = NumberSequence.new(4, 10),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Lifetime = NumberRange.new(2, 3.5),
	Rate = 10,
	Speed = NumberRange.new(2, 4),
	EmissionDirection = Enum.NormalId.Back,
	SpreadAngle = Vector2.new(30, 20),
})

falls.Parent = hub
