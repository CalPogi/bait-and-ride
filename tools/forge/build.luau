-- Rebuilds workspace.Map in Studio (Edit mode) from the painted pieces. Never hand edit inside workspace.Map.
-- tools/forge/make-build.py puts map-data.json and the icon ids in place of the DATA line.
-- Needs ServerStorage.MapKit: every mesh as a MeshPart named <piece>_<W|N|S|L> (tools/forge/stock.luau).
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local DATA: any = nil --DATA--
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs) :: any
local kit = ServerStorage.MapKit
local old = workspace:FindFirstChild("Map")
if old then
	old:Destroy()
end
local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace

local function vec(t): Vector3
	return Vector3.new(t[1], t[2], t[3])
end
local groups: { [string]: Model } = {}
local function group(name: string): Model
	local m = groups[name]
	if not m then
		m = Instance.new("Model")
		m.Name = name
		groups[name] = m
	end
	return m
end
local function icon(id: string): string
	return "rbxassetid://" .. assert(DATA.icons[id], "no icon " .. id)
end
local function part(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Transparency, p.CastShadow = 1, false
	p.Parent = parent
	return p
end
local function make(class: string, props: { [string]: any }): any
	local i = Instance.new(class) :: any
	for k, v in props do
		if k ~= "Parent" then
			i[k] = v
		end
	end
	i.Parent = props.Parent
	return i
end
-- a picture that always faces the player (fish in tanks, icons over stalls)
local function floating(parent: Instance, id: string, cf: CFrame, height: number, far: number)
	local p = part(parent, "Icon", cf, Vector3.new(0.2, 0.2, 0.2))
	local g = make(
		"BillboardGui",
		{ Size = UDim2.fromScale(height, height), MaxDistance = far, LightInfluence = 0, Parent = p }
	)
	make("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Fit,
		Image = icon(id),
		Parent = g,
	})
end
local function words(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2)
	make("TextLabel", {
		Size = size,
		Position = pos,
		BackgroundTransparency = 1,
		Text = text,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = color,
		Parent = parent,
	})
end
-- a flat sign face: cf looks out of the sign with +Z
local function face(parent: Instance, cf: CFrame, w: number, h: number): SurfaceGui
	local p = part(parent, "Face", cf, Vector3.new(w, h, 0.1))
	return make("SurfaceGui", {
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40,
		LightInfluence = 0.5,
		Parent = p,
	})
end

-- ---- pieces
-- shadows nobody would miss: far scenery, things on or under the water, thin ropes and small plants
local NO_SHADOW: { [string]: boolean } = {
	Far = true,
	Lanes = true,
	Reef = true,
	Rope12 = true,
	RailPost = true,
	PierPostPlain = true,
	Flower = true,
	Boulder1 = true,
	Boulder2 = true,
	Boulder3 = true,
}
-- stalls with a keeper inside
local STALLS: { [string]: boolean } = {
	RodShop = true,
	FishMarket = true,
	SurfShack = true,
	GiftHut = true,
	KioskLight = true,
	KioskCave = true,
}
-- the painted sheets by mesh letter (assets/art/textures/fish-style)
local SHEET: { [string]: string } =
	{ W = DATA.sheets["trim-wood"], N = DATA.sheets["trim-nature"], S = DATA.sheets["trim-sea"] }
local missing, placed, half = {}, 0, CFrame.Angles(0, math.pi, 0)
for _, e in DATA.list do
	local info = DATA.pieces[e.p]
	local s = if e.s then vec(e.s) else Vector3.one
	local frame = CFrame.new(vec(e.a)) * CFrame.Angles(0, e.r, 0)
	local parent = group(e.g)
	local bob = e.p == "Ferry" or e.p == "Rowboat" or e.p == "Buoy"
	if e.g == "Far" or bob then -- landmarks load on their own; boats and buoys bob as one (Controllers/Bobbing)
		local m = Instance.new("Model")
		m.Name = e.p
		if bob then
			m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			m:AddTag("Bob")
		else
			m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end
		m.Parent = parent
		parent = m
	end
	for k, mesh in info.meshes do
		local src = kit:FindFirstChild(e.p .. "_" .. k)
		if not src then
			missing[e.p .. "_" .. k] = true
			continue
		end
		local p = src:Clone() :: MeshPart
		p.Size = vec(mesh.size) * s
		-- Roblox's importer turns every mesh half a turn inside its part
		p.CFrame = frame * CFrame.new(vec(mesh.center) * s) * half
		p.CanCollide = mesh.collide ~= "none"
		p.CanQuery = p.CanCollide
		p.CanTouch = false
		if SHEET[k] then
			p.TextureID = "rbxassetid://" .. SHEET[k]
		end
		if k == "N" then
			p.Material = Enum.Material.Fabric -- matte: SmoothPlastic gave grass and leaves a wet sheen
		end
		if k == "L" then
			p.TextureID = ""
			local c = info.L or { 1, 0.77, 0.36 }
			p.Color = if e.tint then Color3.fromHex(e.tint) else Color3.new(c[1], c[2], c[3])
			p.Material = if info.matte then Enum.Material.SmoothPlastic else Enum.Material.Neon
			p.CastShadow = false
		end
		if
			NO_SHADOW[e.g]
			or NO_SHADOW[e.p]
			or e.p == "Foam"
			or e.p == "Waterfall"
			or e.p == "Whirlpool"
			or e.p == "FishShadow"
			or string.find(e.p, "^Coral")
		then
			p.CastShadow = false
		end
		p.Parent = parent
		-- the dark outline: a slightly larger inside-out copy (tools/world/outline.py), drawn from one side only
		local ink = DATA.ink[e.p .. "_" .. k]
		if ink and e.g ~= "Lanes" then
			local shell = kit:FindFirstChild(e.p .. "_" .. k .. "i")
			if shell then
				local q = shell:Clone() :: MeshPart
				q.Name = "Outline"
				q.Size = vec(ink.size) * s
				q.CFrame = frame * CFrame.new(vec(ink.center) * s) * half
				q.Color = Color3.fromHex(ink.color)
				q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = false, false, false, false
				q.Parent = parent
			else
				missing[e.p .. "_" .. k .. "i"] = true
			end
		end
	end
	for _, b in info.solids or {} do
		local cf, size
		if b.a then
			local a, z = vec(b.a) * s, vec(b.b) * s
			local right = (z - a):Cross(Vector3.yAxis).Unit
			local up = right:Cross((z - a).Unit)
			local w = b.w * (if math.abs(right.X) > 0.7 then s.X else s.Z)
			cf = CFrame.lookAt((a + z) / 2, z, up) * CFrame.new(0, -b.th / 2, 0)
			size = Vector3.new(w, b.th, (z - a).Magnitude)
		else
			size = vec(b.size) * s
			cf = CFrame.new(vec(b.at) * s + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, b.rot, 0)
		end
		local q = part(parent, "Solid", frame * cf, size)
		q.CanCollide, q.CanQuery = true, true
	end
	for _, q in info.pics or {} do
		local f = vec(q.face)
		local p = part(parent, "Picture", frame * CFrame.lookAlong(vec(q.at) * s, f), Vector3.new(q.h, q.h, 0.05) * s.X)
		make("Decal", { Face = Enum.NormalId.Front, Texture = icon(q.icon), Parent = p })
	end
	for _, q in info.seats or {} do -- players sit down by walking into these
		local seat = Instance.new("Seat")
		seat.Name, seat.Size = "Sit", Vector3.new(1.8, 0.4, 1.6)
		-- a yaw of 0 faces +Z here; a Seat faces its own -Z
		seat.CFrame = frame * CFrame.new(vec(q.at) * s - Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, q.yaw, 0) * half
		seat.Anchored, seat.CanCollide, seat.Transparency, seat.CastShadow = true, false, 1, false
		seat.TopSurface = Enum.SurfaceType.Smooth
		seat.Parent = parent
	end
	if info.spots and info.spots.fire then
		local p = part(parent, "Embers", frame * CFrame.new(vec(info.spots.fire) * s), Vector3.new(1.6, 0.2, 1.6))
		make("ParticleEmitter", { -- small sparks rising out of the modelled flame
			Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 120, 40)),
			Size = NumberSequence.new(0.22, 0),
			Lifetime = NumberRange.new(1, 2),
			Speed = NumberRange.new(2, 4),
			SpreadAngle = Vector2.new(20, 20),
			Rate = 8,
			LightEmission = 1,
			Parent = p,
		})
	end
	for _, q in info.lights or {} do
		local c = q.color or { 1, 0.75, 0.4 }
		local p = part(parent, "Light", frame * CFrame.new(vec(q.at) * s), Vector3.new(0.2, 0.2, 0.2))
		make("PointLight", {
			Range = math.min(q.range or 14, 18),
			Brightness = 0.8,
			Color = Color3.new(c[1], c[2], c[3]),
			Shadows = false,
			Parent = p,
		})
	end
	-- invisible rails where the painted ropes hang (now that players run, they ran straight through and off
	-- the deck); a jump clears them. a and b are the rail's foot, in the piece's own studs.
	local function ropeWall(a: Vector3, b: Vector3)
		a, b = a * s, b * s
		local q = part(
			parent,
			"RopeWall",
			frame * CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, 1.7, 0),
			Vector3.new(0.4, 3.4, (b - a).Magnitude)
		)
		q.CanCollide = true
	end
	if e.p == "Rope12" then
		ropeWall(Vector3.new(-6, -3, 0), Vector3.new(6, -3, 0))
	elseif e.p == "BridgeSpan" or e.p == "BridgeRamp" then
		for _, b in info.solids do
			for _, x in { -2.95, 2.95 } do
				local side = Vector3.new(x, 0, 0)
				ropeWall(vec(b.a) + side, vec(b.b) + side)
			end
		end
	elseif string.find(e.p, "^Stairs") then
		local b = info.solids[1]
		for _, x in { -3.6, 3.6 } do
			ropeWall(vec(b.a) + Vector3.new(x, 0, 0), vec(b.b) + Vector3.new(x, 0, 0))
		end
	elseif e.p == "Dock" then
		-- both sides, stepping out to the wide end; the sea edge stays open for casting
		for _, k in { -1, 1 } do
			local rail = { { 5.3, 2.8 }, { 5.3, 28.3 }, { 8.3, 28.3 }, { 8.3, 35.5 } }
			for i = 1, #rail - 1 do
				local a, b = rail[i], rail[i + 1]
				ropeWall(Vector3.new(a[1] * k, 4, a[2]), Vector3.new(b[1] * k, 4, b[2]))
			end
		end
	end
	if STALLS[e.p] then
		-- nobody climbs the counter or stands inside with the keeper: one invisible block over the whole stall
		local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, b in info.solids do
			local at, half = vec(b.at), vec(b.size) / 2
			lo, hi = lo:Min(at - half), hi:Max(at + half)
		end
		local tall = 0
		for _, mesh in info.meshes do
			tall = math.max(tall, mesh.center[2] + mesh.size[2] / 2)
		end
		local q = part(
			parent,
			"StallBarrier",
			frame * CFrame.new(Vector3.new((lo.X + hi.X) / 2, tall / 2, (lo.Z + hi.Z) / 2) * s),
			Vector3.new(hi.X - lo.X, tall, hi.Z - lo.Z) * s
		)
		q.CanCollide = true
	end
	if e.p == "Rowboat" then
		-- a plank floor just above the water: the painted hull's own floor lies under the sea, so the boat looked empty.
		-- inside() is the hull's half width at the underside of the planks (same curve as Rowboat in lib-sea.js; t 0 bow, 1 stern)
		local function inside(t: number): number
			local b = 2.5 * (if t < 0.5 then math.sin(t * math.pi) ^ 0.7 else 1 - 0.4 * ((t - 0.5) / 0.5) ^ 2)
			local top, deep = 1.3 + 0.55 * (1 - t) ^ 2.2 + 0.1 * t, 0.95 - 0.2 * t
			local j = ((top - 0.1) / (top + deep)) ^ (1 / 0.95)
			return b * math.sqrt(1 - j ^ 2.4) - 0.3
		end
		local n, from, to = 12, 0.07, 0.97
		local step = (to - from) / n
		for i = 1, n do
			local t = from + (i - 1) * step
			local w = math.min(inside(t), inside(t + step))
			local q = part(
				parent,
				"Floor",
				frame * CFrame.new(0, 0.2, 6 - (t + step / 2) * 12),
				Vector3.new(w * 2, 0.2, step * 12 - 0.05)
			)
			q.Transparency, q.Material = 0, Enum.Material.Wood
			q.Color = if i % 2 == 0 then Color3.fromHex("#c98f5a") else Color3.fromHex("#b87d4b")
			q.CanCollide, q.CanQuery = true, true
		end
	end
	if e.p == "TankReef" then
		-- brass collars over the rope loops on the posts: the round loops stood off the square posts
		for _, x in { -14.4, 14.4 } do
			for _, z in { -8.6, 8.6 } do
				for _, y in { 2.4, 16.2 } do
					local q = part(
						parent,
						"Collar",
						frame * CFrame.new(Vector3.new(x, y, z) * s),
						Vector3.new(3.36, 0.5, 3.36) * s
					)
					q.Transparency, q.Material = 0, Enum.Material.SmoothPlastic
					q.Color = Color3.fromHex("#e0a338")
				end
			end
		end
	end
	if e.glass and info.spots.waterCorner then
		-- a glass box tank: tinted water from the centre spot out to the corner spot, a lighter surface on top
		local c, k = vec(info.spots.water) * s, vec(info.spots.waterCorner) * s
		local size = Vector3.new(math.abs(k.X - c.X), math.abs(k.Y - c.Y), math.abs(k.Z - c.Z)) * 2
		local w = part(parent, "Water", frame * CFrame.new(c), size)
		w.Material, w.Color, w.Transparency = Enum.Material.SmoothPlastic, Color3.fromRGB(110, 210, 250), 0.72 -- clear, with just enough blue to read as water
		w.CanCollide, w.CanQuery = true, true
		local top = part(
			w,
			"Surface",
			frame * CFrame.new(c + Vector3.new(0, size.Y / 2 - 0.1, 0)),
			Vector3.new(size.X - 0.05, 0.2, size.Z - 0.05)
		)
		top.Material, top.Color, top.Transparency = Enum.Material.SmoothPlastic, Color3.fromRGB(200, 243, 253), 0.6
		-- a flat pale floor over the plinth's planks
		local floor = part(w, "Floor", frame * CFrame.new(c - Vector3.new(0, size.Y / 2 - 0.2, 0)), Vector3.new(size.X - 0.1, 0.4, size.Z - 0.1))
		floor.Material, floor.Color, floor.Transparency = Enum.Material.SmoothPlastic, Color3.fromRGB(240, 222, 178), 0
	elseif e.glass then
		-- a fishbowl: the ball sits in the brass collar (top z 3.5) and its neck meets the lid (underside z 11.3)
		local p = part(parent, "Glass", frame * CFrame.new(Vector3.new(0, 7.27, 0) * s), Vector3.one * 10.13 * s.X)
		p.Shape = Enum.PartType.Ball
		p.Material, p.Color, p.Transparency, p.Reflectance =
			Enum.Material.Glass, Color3.fromRGB(165, 230, 245), 0.6, 0.12
		p.CanCollide = true
		local n = part(
			p,
			"Neck",
			frame * CFrame.new(Vector3.new(0, 10.57, 0) * s) * CFrame.Angles(0, 0, math.pi / 2),
			Vector3.new(1.47, 6.27, 6.27) * s.X
		)
		n.Shape = Enum.PartType.Cylinder
		n.Material, n.Color, n.Transparency, n.Reflectance =
			Enum.Material.Glass, Color3.fromRGB(150, 220, 240), 0.45, 0.12
	end
	if e.board then
		-- the title here; Controllers/WorldBoards writes the top names into Rows, the prompt opens the Top 100
		local side = 6.8 * s.X
		local g = face(parent, frame * CFrame.new(vec(info.spots.face) * s + Vector3.new(0, 0, 0.12)), side, side)
		g.MaxDistance = 160
		local plate = g.Parent
		plate:SetAttribute("Board", e.board.id)
		local top = make("Frame", {
			Size = UDim2.fromScale(1, 0.2),
			BackgroundColor3 = Color3.fromHex(e.board.color),
			BorderSizePixel = 0,
			Parent = g,
		})
		words(top, e.board.title, Color3.new(1, 1, 1), UDim2.fromScale(0.92, 0.7), UDim2.fromScale(0.04, 0.15))
		make("Frame", {
			Name = "Rows",
			Size = UDim2.fromScale(1, 0.8),
			Position = UDim2.fromScale(0, 0.2),
			BackgroundTransparency = 1,
			Parent = g,
		})
		CollectionService:AddTag(plate, "BoardFace")
	end
	if e.plot then
		local g = face(parent, frame * CFrame.new(vec(info.spots.face) * s + Vector3.new(0, 0, 0.12)), 3, 2)
		words(g, "Plot " .. e.plot, Color3.fromHex("#6b3f1d"), UDim2.fromScale(0.9, 0.7), UDim2.fromScale(0.05, 0.15))
	end
	placed += 1
	if placed % 150 == 0 then
		task.wait()
	end
end

-- ---- places the game looks for
local FISH = {
	{ "lionfish", "angelfish", "pufferfish" },
	{ "clownfish", "blue-tang", "moray-eel" },
	{ "butterflyfish", "angelfish", "clownfish" },
	{ "pufferfish", "blue-tang", "lionfish" },
}
for _, q in DATA.spots do
	local parent = group("Spots")
	local cf = CFrame.new(vec(q.at)) * CFrame.Angles(0, (q.yaw or 0), 0)
	if q.screen then
		local p = part(parent, q.screen, cf * CFrame.new(0, 2.5, 0), Vector3.new(2, 2, 2))
		p:SetAttribute("Screen", q.screen)
		p:SetAttribute("Label", q.label)
		if q.plot then
			p:SetAttribute("Index", q.plot)
		end
		if not q.talk then -- stalls with a keeper open through the keeper's Talk prompt instead
			CollectionService:AddTag(p, "OpensScreen")
		end
		if q.spot or q.name == "Tank" then
			CollectionService:AddTag(p, "Spot:" .. (q.spot or "Tank"))
		end
	elseif q.name == "Npc" then
		-- a stall keeper: a Roblox R15 rig dressed from shared/Data/Npcs.luau, standing on `at`, facing the stall front.
		-- Its root part carries the Talk prompt (Controllers/WorldPrompts); Controllers/Keepers plays the idle.
		local info = Npcs[q.npc]
		local l = info.look
		local d = Instance.new("HumanoidDescription")
		local skin = Color3.fromHex(l.skin)
		d.HeadColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin
		d.TorsoColor = if l.torso then Color3.fromHex(l.torso) else skin
		d.HatAccessory, d.HairAccessory = l.hat or "", l.hair or ""
		d.FaceAccessory, d.NeckAccessory = l.faceAcc or "", l.neck or ""
		d.Shirt, d.Pants = l.shirt or 0, l.pants or 0
		local m = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		m.Name = "Keeper" .. q.npc
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
		hum.DisplayName = info.name
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		local face = m.Head:FindFirstChildOfClass("FaceControls") -- the default head is a dynamic head: give it a friendly smile
		if face then
			face.LeftLipCornerPuller, face.RightLipCornerPuller = 0.9, 0.9
			face.LeftCheekRaiser, face.RightCheekRaiser = 0.5, 0.5
			face.LeftEyeClosed, face.RightEyeClosed = 0.15, 0.15
		end
		local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
		root.Anchored = true
		m:PivotTo(cf * CFrame.new(0, hum.HipHeight + root.Size.Y / 2, 0) * half) -- rigs face -Z; stall fronts face +Z here
		root:SetAttribute("Npc", q.npc)
		CollectionService:AddTag(root, "Npc")
		CollectionService:AddTag(m, "Keeper")
		m.Parent = parent
	elseif q.name == "Home" then
		local p = part(parent, "PlotSpot" .. q.plot, cf * half, Vector3.new(4, 1, 4)) -- players arrive facing the sea
		p:SetAttribute("Index", q.plot)
		CollectionService:AddTag(p, "Plot")
	elseif q.name == "Line" then
		CollectionService:AddTag(
			part(parent, "ThrowingLine", cf * CFrame.new(0, 1, 0), Vector3.new(q.size[1], 2, q.size[2])),
			"CastZone"
		)
		-- Controllers/CastTip floats the "Fishing spot" card over the water in front of the line
	elseif q.name == "Fish" and q.box then
		-- the island's glass box tank (lib-tank.js): water from 3.4 to 16 studs up, 24.8 wide
		local mid = cf * CFrame.new(0, 9.6, 0)
		local at = { Vector3.new(-7.5, 1.4, 1.5), Vector3.new(0.5, -1.6, 2.5), Vector3.new(7.5, 2.2, 1.5) }
		for i, id in FISH[(q.plot - 1) % 4 + 1] do
			floating(group("Plot" .. q.plot), id, mid * CFrame.new(at[i]), 4.2, 160)
		end
	elseif q.name == "Fish" then -- the old round bowl
		local TANK = q.scale or 1.5 -- the island tank's scale (layout.js)
		local mid = cf * CFrame.new(Vector3.new(0, 7.6, 0) * TANK)
		for i, id in FISH[(q.plot - 1) % 4 + 1] do
			floating(
				group("Plot" .. q.plot),
				id,
				mid * CFrame.new(Vector3.new(-2.6 + i * 1.35, 1.6 - i * 1.15, (i - 2) * 1.2) * TANK),
				2.6 * TANK,
				260
			)
		end
	elseif q.name == "CaveGlow" then
		local p = part(parent, "CaveGlow", cf, Vector3.new(1, 1, 1))
		make("PointLight", {
			Range = 11, -- was 34 at 2.2: it washed the cliffs, stairs and both shops lavender
			Brightness = 1.1,
			Color = Color3.fromRGB(190, 120, 255),
			Shadows = false,
			Parent = p,
		})
	elseif q.name == "Spawn" then
		local sp = Instance.new("SpawnLocation")
		sp.Name, sp.Size, sp.CFrame = "Spawn", Vector3.new(10, 1, 10), cf * CFrame.new(0, -0.45, 0)
		sp.Anchored, sp.Transparency, sp.CanCollide, sp.CastShadow, sp.Neutral, sp.Duration =
			true, 1, false, false, true, 0
		sp.Parent = parent
	end
end
-- the HUD looks these up by tag from anywhere, so they must always be loaded
group("Spots").ModelStreamingMode = Enum.ModelStreamingMode.Persistent
for _, m in groups do
	m.Parent = map
	task.wait()
end
do -- the waterfall (tools/forge/waterfall.luau, pasted in by make-build.py)
	--WATERFALL--
end

-- ---- the sea: real water over a sandy floor, shallow near the islands and deep outside
local terrain = workspace.Terrain
terrain:Clear()
terrain.WaterColor = Color3.fromHex("#17a9c9")
terrain.WaterTransparency, terrain.WaterReflectance, terrain.WaterWaveSize, terrain.WaterWaveSpeed = 0.55, 0.15, 0.3, 10
terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromHex("#ecd6a0"))
local STEP, EDGE = 256, 1536
for x = -EDGE, EDGE - STEP, STEP do
	for z = -EDGE, EDGE - STEP, STEP do
		local mid = Vector3.new(x + STEP / 2, 0, z + STEP / 2)
		-- deeper further out, so the sea darkens away from the islands instead of being one flat colour
		local r = math.max(math.abs(mid.X), math.abs(mid.Z))
		local deep = if r > 760 then 64 elseif r > 500 then 46 else 32
		terrain:FillBlock(CFrame.new(mid + Vector3.new(0, -deep / 2, 0)), Vector3.new(STEP, deep, STEP), Enum.Material.Water)
		terrain:FillBlock(CFrame.new(mid + Vector3.new(0, -deep - 2, 0)), Vector3.new(STEP, 4, STEP), Enum.Material.Sand)
	end
	task.wait()
end
-- a thinner sea out to the horizon, so the far landmarks stand in water and no edge shows
local FAR = 3584 -- the horizon ring is deep water too
for x = -FAR, FAR - STEP * 2, STEP * 2 do
	for z = -FAR, FAR - STEP * 2, STEP * 2 do
		if math.max(math.abs(x + STEP), math.abs(z + STEP)) > EDGE then
			-- a sand floor under it too: open water with nothing below reads as a dark slate band at the horizon
			terrain:FillBlock(
				CFrame.new(x + STEP, -32, z + STEP),
				Vector3.new(STEP * 2, 64, STEP * 2),
				Enum.Material.Water
			)
			terrain:FillBlock(
				CFrame.new(x + STEP, -66, z + STEP),
				Vector3.new(STEP * 2, 4, STEP * 2),
				Enum.Material.Sand
			)
		end
	end
	task.wait()
end
for i, r in { 420, 380, 345, 310 } do -- the shallow shelf, in wide steps
	terrain:FillCylinder(CFrame.new(0, -34 + i * 2.6, 0), 8 + i * 4, r, Enum.Material.Sand)
	task.wait()
end
for _, e in DATA.list do -- light sand banks under each home island, so the water round them turns pale turquoise
	if e.p == "Isle" then
		local at = vec(e.a)
		terrain:FillCylinder(CFrame.new(at.X, -17, at.Z), 18, 78, Enum.Material.Sand)
		terrain:FillCylinder(CFrame.new(at.X, -13, at.Z), 16, 62, Enum.Material.Sand)
	end
end
task.wait()

-- ---- light: the bright afternoon of the painting
Lighting.ClockTime, Lighting.GeographicLatitude, Lighting.Brightness = 14.2, 28, 2.4
Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(112, 110, 112), Color3.fromRGB(136, 142, 150)
Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.35, 0.2
Lighting.ColorShift_Top = Color3.fromRGB(40, 28, 10)
local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Cover, clouds.Density, clouds.Color = 0.52, 0.5, Color3.new(1, 1, 1)
clouds.Parent = terrain
local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
if atmo then
	-- no haze: haze draws a slate strip where the sea meets the sky
	atmo.Density, atmo.Offset, atmo.Haze, atmo.Glare = 0.2, 0, 0, 0
	atmo.Color, atmo.Decay = Color3.fromHex("#d9f3ff"), Color3.fromHex("#9fe3f5")
end
game:GetService("ChangeHistoryService"):SetWaypoint("Build painted map")
return { placed = placed, missing = missing, instances = #map:GetDescendants() }
