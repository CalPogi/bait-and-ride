--!native
--!optimize 2
-- The sea and wave of the approved film, rebuilt with what Roblox has: reshaped sheets (EditableMesh), a colour per vertex for navy and green,
-- foam pictures with holes, a ripple map for the sun's glitter, a painted sky, spray emitters. Test only: everything is made at runtime, nothing is uploaded.
-- Workspace attributes: WaterTime = film second to hold (nil plays), WaterFreeze = true keeps the water from being recomputed. Results: WaterFill, WaterSend (ms a frame).
local AssetService, EncodingService, Lighting, ReplicatedStorage, RunService, Workspace =
	game:GetService("AssetService"), game:GetService("EncodingService"), game:GetService("Lighting"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("Workspace")
local data = ReplicatedStorage:WaitForChild("WaterData")
local sin, cos, sqrt, max, min, exp, abs, clamp, floor = math.sin, math.cos, math.sqrt, math.max, math.min, math.exp, math.abs, math.clamp, math.floor
local function ease(a: number, b: number, x: number): number local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function mix(a: number, b: number, t: number): number return a + (b - a) * t end
local function raw(name: string): buffer
	local s, i = {}, 1
	local f = data:WaitForChild(name)
	while f:FindFirstChild(tostring(i)) do s[i] = (f[tostring(i)] :: StringValue).Value i += 1 end
	return EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(table.concat(s))), Enum.CompressionAlgorithm.Zstd)
end
print("[water] start")
local stage = Instance.new("Folder") stage.Name = "Water" stage.Parent = Workspace

-- ---------- pictures ----------
-- a sky and spray only draw fixed pictures, a SurfaceAppearance only takes editable ones and goes grey when its picture is freed.
-- Editable ones eat a small memory budget, so the fixed ones free their original.
local function still(im: EditableImage): Content
	local ok, r, r2 = pcall(function() return (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(im)) end)
	local got = typeof(r) == "Content" and r or typeof(r2) == "Content" and r2
	if not ok or not got then warn("[water] fixed picture failed", r, r2) Workspace:SetAttribute("WaterStillFailed", tostring(r) .. " " .. tostring(r2)) return Content.fromObject(im) end
	im:Destroy()
	return got
end
local function picture(w: number, h: number, px: (number) -> (number, number, number, number), fixed: boolean?): Content
	local im = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
	assert(im, "no memory left for pictures")
	local b = buffer.create(w * h * 4)
	for i = 0, w * h - 1 do
		local r, g, bl, a = px(i)
		buffer.writeu8(b, i * 4, r) buffer.writeu8(b, i * 4 + 1, g) buffer.writeu8(b, i * 4 + 2, bl) buffer.writeu8(b, i * 4 + 3, a)
	end
	im:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), b)
	return fixed and still(im) or Content.fromObject(im)
end
local rd = buffer.readu8
local nrm, wht = raw("normal"), raw("white")
local BUMP = Workspace:GetAttribute("WaterBump") or 1.3 -- ripples and glitter only draw at high graphics quality; at the low levels the water is flat
local function slope(v: number): number return clamp(128 + (v - 128) * BUMP, 0, 255) // 1 end
local normalMap = picture(512, 512, function(i) return slope(rd(nrm, i * 3)), slope(rd(nrm, i * 3 + 1)), rd(nrm, i * 3 + 2), 255 end)
local looks = {}
local ROUGH = Workspace:GetAttribute("WaterRough") or 0.22
local function look(level: string): SurfaceAppearance
	if looks[level] then return looks[level]:Clone() end
	local f = raw("foam" .. level)
	local faint = ({ ["0"] = 0.2, ["1"] = 0.5, ["2"] = 0.55, ["3"] = 0.75, T = 0.45 } :: any)[level] -- the film's foam lets the water through
	local color = picture(1024, 1024, function(i) local v = rd(wht, i) return v, min(255, v * 1.015), min(255, v * 1.03), rd(f, i) * faint // 1 end)
	local rough = picture(256, 256, function(i) local v = mix(ROUGH * 255, 235, rd(f, (i // 256) * 4096 + (i % 256) * 4) / 255) // 1 return v, v, v, 255 end)
	local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = color, NormalMap = normalMap, RoughnessMap = rough })
	s.AlphaMode = Enum.AlphaMode.Overlay
	looks[level] = s
	return s:Clone()
end

-- a mesh that can still grow reserves 10 MB of the same budget whatever its size; a fixed-size copy about 1 MB. Point ids stay; normal and UV ids are read back.
local function fixedMesh(m: EditableMesh, vid: { number }, nid: { number }, uid: { number }): EditableMesh
	local fx = AssetService:CreateEditableMeshAsync(Content.fromObject(m), { FixedSize = true })
	m:Destroy()
	local slot, split = {}, 0
	for a, v in vid do slot[v] = a end
	local seen = {}
	for _, f in fx:GetFaces() do
		local v, n, u = fx:GetFaceVertices(f), fx:GetFaceNormals(f), fx:GetFaceUVs(f)
		for c = 1, 3 do
			local a = slot[v[c]]
			if seen[a] and (nid[a] ~= n[c] or uid[a] ~= u[c]) then split += 1 end
			seen[a], nid[a], uid[a] = true, n[c], u[c]
		end
	end
	if split > 0 then warn("[water] corners with their own normal or UV", split) end
	return fx
end

-- ---------- the numbers the sea obeys (same as the film) ----------
local DOCK, H, TAU = 247, 60, math.pi * 2
local G = 9.81 / 0.28
local C60 = sqrt(G * 2.28 * 60)
local TRAINS = {}
for i, v in { { 230, 2.3, 0 }, { 150, 1.5, 0.34 }, { 96, 1, -0.42 }, { 61, 0.6, 0.62 }, { 39, 0.34, -0.75 } } do
	local k = TAU / v[1]
	TRAINS[i] = { a = v[2], kx = k * cos(v[3]), kz = k * sin(v[3]), w = sqrt(G * k), ph = (i - 1) * 2.1, e = k * v[2] }
end
local T1, T2, T3_, T4, T5 = TRAINS[1], TRAINS[2], TRAINS[3], TRAINS[4], TRAINS[5]
local function train(T: any, along: number, across: number, t: number): number
	local c = cos(T.kx * along + T.kz * across - T.w * t + T.ph)
	local e = T.e -- cos 2x and cos 3x come from cos x
	return T.a * (c + 0.5 * e * (2 * c * c - 1) + 0.375 * e * e * (4 * c * c - 3) * c)
end
local function openSea(along: number, across: number, t: number): number
	return train(T1, along, across, t) + train(T2, along, across, t) + train(T3_, along, across, t) + train(T4, along, across, t) + train(T5, along, across, t)
end
export type State = { z: number, t: number, ox: number, lock: number, r0: number, zc: number, hh: number }
-- the big wave of the ride, and the low shore wave seen from the dock: where the crest stands, how high, and the swell around it
local KIND = {
	G = {
		crest = function(s: State, q: number): (number, number)
			local a = 1 - ease(-70, 120, abs(q - 60) - 190)
			local h = mix(0.96 + 0.26 * sin(q * 0.0125 + 1) + 0.07 * sin(q * 0.029), 1, a)
			return H * (1 + (h - 1) * 0.3) * mix(0.03, 1, ease(-DOCK - 40, -DOCK - 230, q + s.z)), s.ox + 0.4 * mix(26 * sin(q * 0.0062 + 0.6), 0, a)
		end,
		swell = function(s: State, x: number, z: number): number
			local X, shift = x - s.ox, max(0, C60 * (s.t - s.lock))
			local a = max(ease(45, 190, abs(x)), ease(-s.r0, -s.r0 - 140, z)) * mix(0.12, 1, ease(60, 330, abs(X - 40))) * ease(-DOCK + 60, -DOCK - 200, z)
			local y = 0
			local d = (X + 940 - 34 * sin(z * 0.0042 + 2)) / 120
			if abs(d) < 4 then y += 34 * exp(-d * d) * (0.62 + 0.38 * sin(z * 0.0075 + 4.2)) end
			d = (X - 980 - 34 * sin(z * 0.0042 + 3)) / 130
			if abs(d) < 4 then y += 30 * exp(-d * d) * (0.62 + 0.38 * sin(z * 0.0075 + 6.3)) end
			if a < 0.004 then return y * ease(-DOCK - 150, -DOCK - 420, z) end
			return a * (openSea(x + shift, z, s.t) + 0.6) + y * ease(-DOCK - 150, -DOCK - 420, z)
		end,
		run = function(s: State) return s.ox + C60 * (s.t - s.lock) end,
	},
	O = {
		crest = function(s: State, q: number): (number, number)
			local u = (q + 60) / 620
			return s.hh * (0.3 + 0.7 * exp(-u * u)) * (0.95 + 0.05 * sin(q * 0.021)), mix(5, 14, s.hh / H) * sin(q * 0.0062 + 0.6) * ease(150, 400, abs(q))
		end,
		swell = function(s: State, x: number, z: number): number
			local wz, wx = x + s.zc, -z
			return mix(0.18, 1, ease(45, 190, abs(wx))) * mix(0.22, 1, ease(-DOCK, -DOCK - 300, wz)) * mix(0.15, 1, ease(40, 200, abs(x - 1.6 * s.hh))) * openSea(wz, wx, s.t)
		end,
		run = function(s: State) return s.zc end,
	},
}

-- ---------- a sheet of water ----------
local TILE = Workspace:GetAttribute("WaterTile") or 40
local function water(kind: string)
	local K = (KIND :: any)[kind]
	local b = raw("sheet" .. kind)
	local nq, nk = buffer.readf32(b, 0), buffer.readf32(b, 4)
	local o = 8
	local function floats(n: number): { number } local t = table.create(n) for i = 1, n do t[i] = buffer.readf32(b, o) o += 4 end return t end
	local QS, KK, KX = floats(nq), floats(nk), floats(nk) -- KX: fixed x, or 1e9 on the wave itself
	local N = nq * nk
	local SX, SY, AM = floats(N), floats(N), floats(N)
	local PX, PY, PZ, AR = table.create(N, 0), table.create(N, 0), table.create(N, 0), table.create(N, 0)
	local POS, NOR, UVS = table.create(N, Vector3.zero), table.create(N, Vector3.yAxis), table.create(N, Vector2.zero)
	for i = 1, nk do if KX[i] < 1e8 then KX[i] = clamp(KX[i], -4100, 4100) end end
	local endK = 1
	for i = 1, nk do if KX[i] > 1e8 then endK = i end end
	local COL = table.create(N)
	for j = 1, nq do
		local q = QS[j]
		for i = 1, nk do
			local n = (j - 1) * nk + i
			local up = KX[i] > 1e8 and max(0, SY[n]) * (kind == "O" and 0.9 or 1) or 0
			local k = KK[i]
			local bk = 1 - ease(7.2, 8.7, k)
			local thin = up + 0.2 * math.noise(i * 0.23, q * 0.012, 3)
			local gl = max(ease(0.56, 0.90, thin), ease(0.10, 0.42, thin) * bk) * ease(0.12, 0.42, up + 0.25 * bk * (up > 0 and 1 or 0))
			local nv = ease(0.1, 0.5, up) * 0.8
			local m = ease(0.35, 0.95, thin + 0.15 * bk)
			local r, g, bl = mix(0.025, 0.07, m), mix(0.34, 0.60, m), mix(0.40, 0.50, m)
			local top = ease(0.86, 1.02, up) * 0.7
			r, g, bl = mix(r, 0.20, top), mix(g, 0.70, top), mix(bl, 0.60, top)
			COL[n] = Color3.new(mix(mix(0.012, 0.03, nv), r, gl), mix(mix(0.045, 0.13, nv), g, gl), mix(mix(0.155, 0.27, nv), bl, gl))
		end
	end
	-- one piece per amount of foam: the same pattern with bigger or smaller holes
	local PIECE = {}
	local function levelOf(j: number, i: number): string
		local n = (j - 1) * nk + i
		local a = (AM[n] + AM[n + 1] + AM[n + nk] + AM[n + nk + 1]) / 4
		local q, k = (QS[j] + QS[j + 1]) / 2, KK[i]
		if k >= 8.4 and q > -30 and q < 170 and a > 0.12 and a < 0.9 then return "T" end
		return a < 0.10 and "0" or a < 0.27 and "1" or a < 0.5 and "2" or "3"
	end
	-- a mesh may be 2048 studs across at most, so the sheet is cut into tiles of up to 1950
	local function tiles(n: number, at: (number) -> number): { number }
		local t, tile, lo, hi = {}, 1, at(1), at(1)
		for i = 1, n - 1 do
			local a, b = at(i), at(i + 1)
			if max(hi, a, b) - min(lo, a, b) > 1950 then tile += 1 lo, hi = a, a end
			lo, hi = min(lo, a, b), max(hi, a, b)
			t[i] = tile
		end
		return t
	end
	local S = { state = nil :: State?, parts = {} }
	function S.fill(s: State)
		local run, shift = K.run(s), floor(s.z / TILE) * TILE
		local arcShift = floor(run / TILE) * TILE
		for j = 1, nq do
			local q = QS[j]
			local h, cx = K.crest(s, q)
			local z, arc, lx, ly = s.z + q, 0, 0, 0
			local base = (j - 1) * nk
			for i = 1, nk do
				local n = base + i
				local x, y
				if KX[i] > 1e8 then x, y = cx + SX[n] * h, max(0, SY[n]) * h else x, y = KX[i] + s.ox, 0 if kind == "O" and KK[i] == 16 then x = max(KX[i], 3.36 * s.hh + 6 + 1.5 * (i - endK - 1)) end end
				y += K.swell(s, x, z)
				if i > 1 then arc += sqrt((x - lx) ^ 2 + (y - ly) ^ 2) else arc = x end
				lx, ly = x, y
				PX[n], PY[n], PZ[n], AR[n] = x, y, q, arc
				POS[n] = Vector3.new(x, y, q)
			end
			local zero = AR[base + endK] - run + arcShift
			for i = base + 1, base + nk do UVS[i] = Vector2.new((AR[i] - zero) / TILE, (z - shift) / TILE) end
		end
		for j = 1, nq do
			local a, b2 = (j > 1 and -nk or 0), (j < nq and nk or 0)
			for i = 1, nk do
				local n = (j - 1) * nk + i
				local l, r = i > 1 and n - 1 or n, i < nk and n + 1 or n
				local ux, uy, uz = PX[r] - PX[l], PY[r] - PY[l], PZ[r] - PZ[l]
				local vx, vy, vz = PX[n + b2] - PX[n + a], PY[n + b2] - PY[n + a], PZ[n + b2] - PZ[n + a]
				NOR[n] = Vector3.new(vy * uz - vz * uy, vz * ux - vx * uz, vx * uy - vy * ux).Unit
			end
		end
	end
	function S.send(first: boolean?)
		for _, p in PIECE do
			local ix, P, N2, U = p.ix, p.P, p.N, p.U
			local mid = p.mid
			for a = 1, #ix do local n = ix[a] P[a], N2[a], U[a] = POS[n] - mid, NOR[n], UVS[n] end
			p.mesh:BatchSetValues(p.vid, P) p.mesh:BatchSetValues(p.nid, N2) p.mesh:BatchSetValues(p.uid, U)
		end
	end
	function S.build(s: State)
		S.fill(s)
		local row = (nq // 2) * nk
		local TX, TZ = tiles(nk, function(i) return PX[row + i] end), tiles(nq, function(j) return QS[j] end)
		local faces = {}
		for j = 1, nq - 1 do for i = 1, nk - 1 do local l = levelOf(j, i) .. " " .. TX[i] .. " " .. TZ[j] faces[l] = faces[l] or {} table.insert(faces[l], (j - 1) * nk + i) end end
		for key, list in faces do
			local level = key:sub(1, 1)
			local lo, hi = POS[list[1]], POS[list[1]]
			for _, n in list do for _, c in { n, n + 1, n + nk, n + nk + 1 } do lo, hi = lo:Min(POS[c]), hi:Max(POS[c]) end end
			local mid = (lo + hi) / 2
			local m = AssetService:CreateEditableMesh()
			assert(m, "no memory left for meshes")
			local map, ix, vid, nid, uid, cid = {}, {}, {}, {}, {}, {}
			local function at(n: number): number
				local a = map[n]
				if a then return a end
				table.insert(ix, n) a = #ix map[n] = a
				vid[a], nid[a], uid[a], cid[a] = m:AddVertex(POS[n] - mid), m:AddNormal(NOR[n]), m:AddUV(UVS[n]), m:AddColor(COL[n], 1)
				return a
			end
			for _, n in list do
				local a, c, b1, d = at(n), at(n + 1), at(n + nk), at(n + nk + 1)
				for _, t in { { a, b1, c }, { c, b1, d } } do
					local f = m:AddTriangle(vid[t[1]], vid[t[2]], vid[t[3]])
					m:SetFaceNormals(f, { nid[t[1]], nid[t[2]], nid[t[3]] }) m:SetFaceUVs(f, { uid[t[1]], uid[t[2]], uid[t[3]] }) m:SetFaceColors(f, { cid[t[1]], cid[t[2]], cid[t[3]] })
				end
			end
			m = fixedMesh(m, vid, nid, uid)
			local part = AssetService:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
			part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.DoubleSided, part.Color = "Water" .. kind .. level, true, false, false, false, false, true, Color3.new(1, 1, 1)
			look(level).Parent = part
			part.Parent = stage
			table.insert(S.parts, part)
			table.insert(PIECE, { mesh = m, ix = ix, vid = vid, nid = nid, uid = uid, P = table.create(#ix), N = table.create(#ix), U = table.create(#ix), part = part, mid = mid })
			print("[water] piece", kind, key, #ix, "points", #list * 2, "triangles")
		end
	end
	-- local space to the world: the dock's sheet lies across the view
	function S.place(s: State) local cf = kind == "G" and CFrame.new(0, 0, s.z) or CFrame.new(0, 0, s.zc) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.new(0, 0, s.z) for _, p in PIECE do p.part.CFrame = cf * CFrame.new(p.mid) end end
	function S.show(on: boolean) for _, p in S.parts do p.LocalTransparencyModifier = on and 0 or 1 end end
	function S.raw() return POS, NOR, UVS, nq, nk end
	return S
end

-- ---------- light and sky ----------
local function setLight()
	for _, c in Lighting:GetChildren() do if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") then c:Destroy() end end -- a new place comes with its own bloom
	local tone = Instance.new("ColorGradingEffect") tone.TonemapperPreset = Enum.TonemapperPreset.Retro tone.Parent = Lighting -- keeps whites white
	local skyObject = Instance.new("Sky")
	-- seen from inside, Roblox's left and right are swapped and its top is a quarter turn round
	for name, prop in { Ft = "SkyboxFrontContent", Bk = "SkyboxBackContent", Lf = "SkyboxRightContent", Rt = "SkyboxLeftContent", Up = "SkyboxUpContent", Dn = "SkyboxDownContent" } do
		local b = raw("sky" .. name)
		local n = sqrt(buffer.len(b) / 3)
		local S = skyObject :: any
		S[prop] = picture(n, n, function(i) if name == "Up" then i = (i % n) * n + n - 1 - i // n end return rd(b, i * 3), rd(b, i * 3 + 1), rd(b, i * 3 + 2), 255 end, true)
	end
	skyObject.CelestialBodiesShown = false
	skyObject.Parent = Lighting
	-- turn the sun to where it stands in the painted sky
	local want, best = Vector3.new(0.62, 0.25, -1).Unit, -2
	local bt, bl = 6, 0
	for lat = -90, 90, 3 do Lighting.GeographicLatitude = lat for c = 0, 24, 0.1 do Lighting.ClockTime = c local d = Lighting:GetSunDirection():Dot(want) if d > best then best, bt, bl = d, c, lat end end end
	Lighting.GeographicLatitude, Lighting.ClockTime = bl, bt
	print("[water] sun", bt, bl, "match", best)
	Lighting.Brightness, Lighting.ExposureCompensation = 2.2, 0
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(150, 160, 175), Color3.fromRGB(170, 180, 195)
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.35, 0.45
	Lighting.ColorShift_Top = Color3.fromRGB(40, 26, 8)
	Lighting.GlobalShadows = true
	Lighting.FogColor, Lighting.FogStart, Lighting.FogEnd = Color3.fromRGB(158, 156, 162), 60, 2200
end

-- ---------- rider, board, dock ----------
local function block(size: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material, p.Anchored, p.CanCollide, p.CanQuery, p.Shape = size, color, material or Enum.Material.SmoothPlastic, true, false, false, shape or Enum.PartType.Block
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = stage
	return p
end
local skin, shirt, short, straw, black, cyan = Color3.fromRGB(226, 178, 138), Color3.fromRGB(38, 104, 214), Color3.fromRGB(196, 168, 118), Color3.fromRGB(226, 190, 128), Color3.fromRGB(16, 20, 29), Color3.fromRGB(34, 255, 230)
local function A(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame return CFrame.new(x, y, z) * CFrame.Angles(rx or 0, ry or 0, rz or 0) end
local RIDER = {
	{ block(Vector3.new(1.0, 2.0, 1.0), short), A(0, 1.0, -0.9, 0.25) }, { block(Vector3.new(1.0, 2.0, 1.0), short), A(0, 1.0, 1.0, -0.25) },
	{ block(Vector3.new(1.1, 2.0, 1.9), shirt), A(0.1, 2.9, 0, 0, 0, -0.3) }, { block(Vector3.new(0.8, 1.9, 0.8), skin), A(0.3, 3.2, -1.6, 1.0) }, { block(Vector3.new(0.8, 1.9, 0.8), skin), A(-0.1, 3.3, 1.6, -1.0) },
	{ block(Vector3.new(1.4, 1.4, 1.4), skin), A(0.5, 4.5, -0.1) }, { block(Vector3.new(0.3, 2.8, 2.8), straw, nil, Enum.PartType.Cylinder), A(0.55, 5.15, -0.1, 0, 0, 1.45) }, { block(Vector3.new(0.9, 1.6, 1.6), straw, nil, Enum.PartType.Cylinder), A(0.6, 5.6, -0.1, 0, 0, 1.45) },
}
local BOARD = {
	{ block(Vector3.new(2.2, 0.3, 6.2), black), A(0, 0.12, 0.3) }, { block(Vector3.new(1.5, 0.3, 1.6), black), A(0, 0.35, -3.4, 0.28) }, { block(Vector3.new(2.3, 0.12, 6.4), cyan, Enum.Material.Neon), A(0, -0.1, 0.3) },
	{ block(Vector3.new(0.2, 1.1, 0.9), black), A(-0.95, 0.6, 3.4, -0.5) }, { block(Vector3.new(0.2, 1.1, 0.9), black), A(0.95, 0.6, 3.4, -0.5) },
	{ block(Vector3.new(0.35, 0.35, 0.35), cyan, Enum.Material.Neon, Enum.PartType.Ball), A(-1.0, 1.1, 3.9) }, { block(Vector3.new(0.35, 0.35, 0.35), cyan, Enum.Material.Neon, Enum.PartType.Ball), A(0, 1.1, 4.2) }, { block(Vector3.new(0.35, 0.35, 0.35), cyan, Enum.Material.Neon, Enum.PartType.Ball), A(1.0, 1.1, 3.9) },
}
local dockParts = {}
for i = 0, 13 do local p = block(Vector3.new(15, 0.6, 1.9), Color3.fromRGB(196, 120, 60), Enum.Material.Wood) p.CFrame = CFrame.new(0, 3.7, -DOCK + 1 + i * 2.1) table.insert(dockParts, p) end
for _, x in { -7.6, 7.6 } do for i = 0, 2 do local p = block(Vector3.new(7, 1.6, 1.6), Color3.fromRGB(120, 66, 32), Enum.Material.Wood, Enum.PartType.Cylinder) p.CFrame = CFrame.new(x, 3, -DOCK + 1 + i * 10) * CFrame.Angles(0, 0, math.pi / 2) table.insert(dockParts, p) end end

-- ---------- spray ----------
local puffB = raw("puff")
local puff = picture(128, 128, function(i) return 255, 255, 255, rd(puffB, i) end, true)
local function spray(size: Vector3, rate: number, s0: number, s1: number, life: NumberRange, alpha: number, up: number, color: Color3): (Part, ParticleEmitter)
	local p = block(size, Color3.new(1, 1, 1)) p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.TextureContent = puff
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.Rate, e.Lifetime, e.LockedToPart, e.Speed, e.EmissionDirection = rate, life, true, NumberRange.new(up * 0.4, up), Enum.NormalId.Top
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s0), NumberSequenceKeypoint.new(1, s1) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 1 - alpha), NumberSequenceKeypoint.new(1, 1) })
	e.Color, e.LightInfluence, e.LightEmission, e.Rotation, e.RotSpeed = ColorSequence.new(color), 0.2, 0, NumberRange.new(0, 360), NumberRange.new(-25, 25)
	e.Parent = p
	return p, e
end
local CREAM, WHITE = Color3.fromRGB(246, 234, 212), Color3.fromRGB(236, 238, 240)
local crash, crashE = spray(Vector3.new(44, 34, 260), 55, 12, 34, NumberRange.new(1.6, 2.8), 0.5, 14, WHITE)
local lip, lipE = spray(Vector3.new(10, 6, 200), 60, 2, 9, NumberRange.new(0.7, 1.4), 0.45, 8, CREAM)
local mouth, mouthE = spray(Vector3.new(90, 62, 50), 46, 30, 46, NumberRange.new(1.8, 2.8), 0.5, 3, CREAM)
local tail, tailE = spray(Vector3.new(2.4, 0.4, 3), 16, 0.4, 1.5, NumberRange.new(0.35, 0.7), 0.6, 9, WHITE)
tailE.SpreadAngle = Vector2.new(35, 35) tailE.LockedToPart = false tailE.Acceleration = Vector3.new(0, -30, 0)

-- ---------- what the film did, 30 times a second ----------
local F = raw("frames")
local first, count = buffer.readf32(F, 0), buffer.readf32(F, 4)
local REC = buffer.readf32(F, 8) -- numbers per frame
local function num(f: number, i: number): number return buffer.readf32(F, 12 + (f * REC + i) * 4) end
local function pose(f: number, i: number): CFrame
	local function v(a: number): Vector3 return Vector3.new(num(f, i + a), num(f, i + a + 1), num(f, i + a + 2)) end
	return CFrame.fromMatrix(v(9), v(0), v(3), v(6)):Orthonormalize()
end
local WK = raw("wake")
local WROWS = 40
local wakeMesh = AssetService:CreateEditableMesh()
local wv, wu, wn = {}, {}, {}
for j = 1, WROWS do for i = 1, 3 do table.insert(wv, wakeMesh:AddVertex(Vector3.new(i, 0, j))) table.insert(wu, wakeMesh:AddUV(Vector2.zero)) table.insert(wn, wakeMesh:AddNormal(Vector3.yAxis)) end end
for j = 0, WROWS - 2 do for i = 1, 2 do local a = j * 3 + i for _, t in { { a, a + 1, a + 3 }, { a + 1, a + 4, a + 3 } } do local f = wakeMesh:AddTriangle(wv[t[1]], wv[t[2]], wv[t[3]]) wakeMesh:SetFaceUVs(f, { wu[t[1]], wu[t[2]], wu[t[3]] }) wakeMesh:SetFaceNormals(f, { wn[t[1]], wn[t[2]], wn[t[3]] }) end end end
wakeMesh = fixedMesh(wakeMesh, wv, wn, wu)
local wakePart = AssetService:CreateMeshPartAsync(Content.fromObject(wakeMesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
wakePart.Name, wakePart.Anchored, wakePart.CanCollide, wakePart.CanQuery, wakePart.CastShadow, wakePart.DoubleSided = "Wake", true, false, false, false, true
do
	local a, w = raw("wakeA"), raw("wakeW")
	local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = picture(256, 512, function(i) local v = rd(w, i) return v, v, v, rd(a, i) end) })
	s.AlphaMode = Enum.AlphaMode.Transparency s.Parent = wakePart wakePart.Transparency = 0.02 wakePart.Parent = stage
end
local wp, wuv = table.create(#wv), table.create(#wv)
local function drawWake(f: number, z: number)
	local o = f * (WROWS * 10 + 1) * 2
	local n = buffer.readi16(WK, o)
	wakePart.LocalTransparencyModifier = n > 1 and 0 or 1
	if n < 2 then return end
	for j = 0, WROWS - 1 do
		local r = min(j, n - 1)
		for i = 0, 2 do
			local a = o + 2 + (r * 10 + i * 3) * 2
			wp[j * 3 + i + 1] = Vector3.new(buffer.readi16(WK, a) / 16, buffer.readi16(WK, a + 2) / 16, buffer.readi16(WK, a + 4) / 16)
			wuv[j * 3 + i + 1] = Vector2.new(i / 2, buffer.readi16(WK, o + 2 + (r * 10 + 9) * 2) / 16 / 26)
		end
	end
	wakeMesh:BatchSetValues(wv, wp) wakeMesh:BatchSetValues(wu, wuv)
	wakePart.CFrame = CFrame.new(0, 0, z)
end
local function state(f: number): (State, boolean)
	local ride = num(f, 0) > 0.5
	return { z = num(f, ride and 1 or 5), t = num(f, ride and 2 or 6), ox = ride and num(f, 3) or 0, lock = num(f, 4), zc = num(f, 7), hh = num(f, 8), r0 = num(f, 9) }, ride
end

-- second way to a sky, if the first does not draw: a box of glowing pictures round the camera (attribute WaterDome = true)
local dome: { any } = {}
local function buildDome()
	local R = 2600
	local dirs = { Ft = { Vector3.new(0, 0, -1), Vector3.yAxis }, Bk = { Vector3.zAxis, Vector3.yAxis }, Rt = { Vector3.xAxis, Vector3.yAxis }, Lf = { Vector3.new(-1, 0, 0), Vector3.yAxis }, Up = { Vector3.yAxis, Vector3.zAxis }, Dn = { Vector3.new(0, -1, 0), Vector3.new(0, 0, -1) } }
	for name, d in dirs do
		local b = raw("sky" .. name)
		local n = sqrt(buffer.len(b) / 3)
		local m = AssetService:CreateEditableMesh()
		if not m then warn("[water] dome: no memory") return end
		local right = d[1]:Cross(d[2])
		local v, u, ids = {}, {}, {}
		for i, c in { { -1, 1 }, { 1, 1 }, { 1, -1 }, { -1, -1 } } do v[i] = m:AddVertex((d[1] + right * c[1] + d[2] * c[2]) * R) u[i] = m:AddUV(Vector2.new((c[1] + 1) / 2, (1 - c[2]) / 2)) end
		for _, t in { { 1, 3, 2 }, { 1, 4, 3 }, { 1, 2, 3 }, { 1, 3, 4 } } do local f = m:AddTriangle(v[t[1]], v[t[2]], v[t[3]]) m:SetFaceUVs(f, { u[t[1]], u[t[2]], u[t[3]] }) end
		local p = AssetService:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = Enum.CollisionFidelity.Box })
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Dome" .. name, true, false, false, false, false
		local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = picture(n, n, function(i) return rd(b, i * 3), rd(b, i * 3 + 1), rd(b, i * 3 + 2), 255 end), EmissiveMask = picture(4, 4, function() return 255, 255, 255, 255 end) })
		s.EmissiveStrength = 1
		s.Parent = p
		p.Parent = stage
		table.insert(dome, { p, d[1] * R })
	end
	Lighting.FogEnd = 1e6
end

setLight()
if Workspace:GetAttribute("WaterDome") then buildDome() end
local started = os.clock()
local SEA: any = { G = water("G"), O = water("O") }
local function frameAt(t: number): number return clamp(floor((t - first) * 30 + 0.5), 0, count - 1) end
local rideFrame = frameAt(30)
SEA.G.build((state(rideFrame)))
SEA.O.build((state(frameAt(3))))
print(string.format("[water] built in %.1f s", os.clock() - started))
Workspace:SetAttribute("WaterReady", true)

local cam = Workspace.CurrentCamera
local fillMs, sendMs, clock, shown = 0, 0, 0, ""
RunService.RenderStepped:Connect(function(dt)
	cam.CameraType = Enum.CameraType.Scriptable
	local hold = Workspace:GetAttribute("WaterTime")
	local t
	if hold then t = hold else clock = (clock + dt) % 23 t = clock < 8 and clock or 24.8 + (clock - 8) end
	local f = frameAt(t)
	local s, ride = state(f)
	local sea = ride and SEA.G or SEA.O
	local which = ride and "G" or "O"
	if which ~= shown then shown = which SEA.G.show(ride) SEA.O.show(not ride) for _, p in dockParts do p.LocalTransparencyModifier = 0 end for _, e in { crashE, lipE, mouthE, tailE } do e.Enabled = ride end end
	if not Workspace:GetAttribute("WaterFreeze") then
		local a = os.clock() sea.fill(s)
		local b = os.clock() sea.send()
		local c = os.clock()
		fillMs, sendMs = mix(fillMs, (b - a) * 1000, 0.05), mix(sendMs, (c - b) * 1000, 0.05)
	end
	sea.place(s)
	drawWake(f, num(f, 13 + 11) )
	local me, bd = pose(f, 13), pose(f, 25)
	for _, r in RIDER do r[1].CFrame = me * r[2] r[1].LocalTransparencyModifier = ride and 0 or 1 end
	for _, r in BOARD do r[1].CFrame = bd * r[2] r[1].LocalTransparencyModifier = ride and 0 or 1 end
	if ride then
		crash.CFrame = CFrame.new(s.ox + 62, 20, s.z + 170) lip.CFrame = CFrame.new(s.ox + 2, 60, s.z - 30) mouth.CFrame = CFrame.new(s.ox + 92, 36, s.z - 30) tail.CFrame = bd * CFrame.new(0, 0.3, 4.4)
		mouthE.Enabled = num(f, 11) > 0.1
	end
	cam.CFrame, cam.FieldOfView = pose(f, 37), num(f, 10)
	for _, d in dome do d[1].Position = cam.CFrame.Position + d[2] end
	cam.Focus = cam.CFrame * CFrame.new(0, 0, -40)
end)
task.spawn(function() while task.wait(1) do Workspace:SetAttribute("WaterFill", fillMs) Workspace:SetAttribute("WaterSend", sendMs) end end)
