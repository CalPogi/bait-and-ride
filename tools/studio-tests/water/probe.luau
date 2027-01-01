-- What can Roblox do for the realistic sea? Run in Edit mode in a NEW, EMPTY place. Uploads nothing, saves nothing.
local AssetService, Lighting, Workspace = game:GetService("AssetService"), game:GetService("Lighting"), game:GetService("Workspace")
assert(#Workspace:GetChildren() < 12, "not an empty place: stop")
local out = {}
local function log(k, v) table.insert(out, k .. ": " .. tostring(v)) end
local function try(k, f) local ok, r = pcall(f) log(k, ok and (r == nil and "ok" or r) or ("FAILED " .. tostring(r))) return ok and r end
local home = Instance.new("Folder") home.Name = "WaterProbe" home.Parent = Workspace

local function image(n, f)
	local im = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	local b = buffer.create(n * n * 4)
	for y = 0, n - 1 do for x = 0, n - 1 do
		local r, g, bl, a = f(x / n, y / n)
		buffer.writeu32(b, (y * n + x) * 4, bit32.bor(r // 1, bit32.lshift(g // 1, 8), bit32.lshift(bl // 1, 16), bit32.lshift(a // 1, 24)))
	end end
	im:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
	return Content.fromObject(im)
end
-- foam: white spots, see-through between them
local foam = image(256, function(u, v) local s = math.sin(u * 50) * math.sin(v * 50) return 255, 255, 255, s > 0.2 and 255 or 0 end)
local bumps = image(256, function(u, v) return 128 + 90 * math.sin(u * 75), 128 + 90 * math.sin(v * 50), 230, 255 end)
local rough = image(64, function() return 50, 50, 50, 255 end)
local warm = image(256, function(u, v) return 255 * v, 150, 255 * (1 - v), 255 end)

-- a sheet of n x n with a colour per vertex: navy to green
local function sheet(n, size)
	local m = AssetService:CreateEditableMesh()
	local P, C, U, N, T = {}, {}, {}, {}, {}
	for j = 0, n - 1 do for i = 0, n - 1 do
		local x, z = i / (n - 1), j / (n - 1)
		table.insert(P, m:AddVertex(Vector3.new((x - 0.5) * size, size * 0.12 * math.sin(x * 6), (z - 0.5) * size)))
		table.insert(C, m:AddColor(Color3.new(0.02, 0.1 + 0.6 * x, 0.2 + 0.35 * x), 1))
		table.insert(U, m:AddUV(Vector2.new(x, z)))
		table.insert(N, m:AddNormal(Vector3.yAxis))
	end end
	for j = 0, n - 2 do for i = 0, n - 2 do
		local a, b, c, d = j * n + i + 1, j * n + i + 2, (j + 1) * n + i + 1, (j + 1) * n + i + 2
		for _, t in { { a, c, b }, { b, c, d } } do
			local f = m:AddTriangle(P[t[1]], P[t[2]], P[t[3]])
			m:SetFaceColors(f, { C[t[1]], C[t[2]], C[t[3]] }) m:SetFaceUVs(f, { U[t[1]], U[t[2]], U[t[3]] }) m:SetFaceNormals(f, { N[t[1]], N[t[2]], N[t[3]] })
		end
	end end
	return m, P, C, U, N
end
local function show(mesh, name, x)
	local p = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	p.Name, p.Anchored, p.CanCollide, p.DoubleSided, p.Color, p.Position = name, true, false, true, Color3.new(1, 1, 1), Vector3.new(x, 20, 0)
	p.Parent = home
	return p
end
-- A: no picture, B: TextureContent, C to E: SurfaceAppearance in each alpha mode
local looks = { "A plain", "B texture", "C overlay", "D transparency", "E overlay half see-through" }
for i, name in looks do
	try(name, function()
		local p = show((sheet(20, 30)), name, (i - 3) * 36)
		if i == 2 then p.TextureContent = foam end
		if i >= 3 then
			local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = foam, NormalMap = bumps, RoughnessMap = rough })
			s.AlphaMode = i == 4 and Enum.AlphaMode.Transparency or Enum.AlphaMode.Overlay
			s.Parent = p
			if i == 5 then p.Transparency = 0.3 end
		end
	end)
end
-- speed: rewrite everything each frame, as the big wave needs
for _, n in { 64, 90 } do
	try("speed " .. n * n .. " vertices", function()
		local m, P, _, U, N = sheet(n, 60)
		local part = show(m, "speed" .. n, 400)
		local pos, uv, nor = table.create(#P), table.create(#P), table.create(#P)
		local t0 = os.clock()
		for k = 1, 30 do
			for i = 1, #P do pos[i] = Vector3.new(i % n, math.sin(i + k), i // n) uv[i] = Vector2.new(i % n + k, i // n) nor[i] = Vector3.yAxis end
		end
		local t1 = os.clock()
		for _ = 1, 30 do m:BatchSetValues(P, pos) end
		local t2 = os.clock()
		for _ = 1, 30 do m:BatchSetValues(U, uv) end
		local t3 = os.clock()
		for _ = 1, 30 do m:BatchSetValues(N, nor) end
		local t4 = os.clock()
		part:Destroy()
		return string.format("fill %.2f ms, positions %.2f, uvs %.2f, normals %.2f (one frame each)", (t1 - t0) * 1000 / 30, (t2 - t1) * 1000 / 30, (t3 - t2) * 1000 / 30, (t4 - t3) * 1000 / 30)
	end)
end
try("sky from a made picture", function()
	local s = Instance.new("Sky")
	for _, f in { "SkyboxBackContent", "SkyboxDownContent", "SkyboxFrontContent", "SkyboxLeftContent", "SkyboxRightContent", "SkyboxUpContent" } do (s :: any)[f] = warm end
	s.CelestialBodiesShown = false s.Name = "ProbeSky" s.Parent = Lighting
end)
try("spray from a made picture", function()
	local p = Instance.new("Part") p.Anchored, p.Size, p.Position, p.Parent = true, Vector3.one, Vector3.new(0, 45, 0), home
	local e = Instance.new("ParticleEmitter") e.TextureContent = foam e.Size = NumberSequence.new(4) e.Rate = 20 e.Parent = p
end)
Lighting.ClockTime = 7
Workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 60, 110), Vector3.new(0, 20, 0))
try("lighting", function() return tostring(Lighting.LightingStyle) end) -- Technology is not readable through the MCP
return table.concat(out, "\n")
