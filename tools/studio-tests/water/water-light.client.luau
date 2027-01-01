--!native
--!optimize 2
-- The LIGHTER version (see water.client.luau for the first): half the points, swell maths split into rows and columns, glitter painted with dark flecks over
-- vertex colours that follow the sun, so it also shows at low graphics. The sea and wave of the approved film, rebuilt with what Roblox has: reshaped sheets (EditableMesh), a colour per vertex for navy and green,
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
local nrm = raw("normal")
local BUMP = Workspace:GetAttribute("WaterBump") or 1.1
local function slope(v: number): number return clamp(128 + (v - 128) * BUMP, 0, 255) // 1 end
local normalMap = picture(1024, 1024, function(i) local k = ((i // 1024) % 512 * 512 + i % 512) * 3 return slope(rd(nrm, k)), slope(rd(nrm, k + 1)), rd(nrm, k + 2), 255 end) -- twice across a tile
local ROUGH = (Workspace:GetAttribute("WaterRough") or 0.4) * 255 // 1
local roughMap = picture(16, 16, function() return ROUGH, ROUGH, ROUGH, 255 end)
local looks = {}
-- shade 0 is a dark ripple, 1 is white foam; where the picture is see-through the vertex colour (sky shine, sun, green) comes out
local function look(level: string): SurfaceAppearance
	if looks[level] then return looks[level]:Clone() end
	local f = raw("look" .. level)
	local n = sqrt(buffer.len(f) / 2)
	local gain = level == "T" and 1.45 or level == "0" and 0.35 or 1 -- more foam in the tube, hardly any on the open sea
	local color = picture(n, n, function(i) local c = rd(f, i * 2) / 255 return mix(4, 243, c) // 1, mix(19, 242, c) // 1, mix(58, 238, c) // 1, min(255, rd(f, i * 2 + 1) * (c > 0.2 and gain or level == "C" and 0.5 or 1)) // 1 end)
	local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = color, NormalMap = normalMap, RoughnessMap = roughMap })
	s.AlphaMode = Enum.AlphaMode.Overlay
	looks[level] = s
	return s:Clone()
end

-- a mesh that can still grow reserves 10 MB of the same budget whatever its size; a fixed-size copy about 1 MB. Point ids stay; normal and UV ids are read back.
local function fixedMesh(m: EditableMesh, vid: { number }, nid: { number }, uid: { number }, cid: { number }?): EditableMesh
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
			if cid then cid[a] = fx:GetFaceColors(f)[c] end
		end
	end
	if split > 0 then warn("[water] corners with their own normal or UV", split) end
	return fx
end

-- ---------- the numbers the sea obeys (same as the film, without its smallest ripple, which these points are too far apart to show) ----------
local DOCK, H, TAU = 247, 60, math.pi * 2
local G = 9.81 / 0.28
local C60 = sqrt(G * 2.28 * 60)
local TRAINS = {}
for i, v in { { 230, 2.3, 0 }, { 150, 1.5, 0.34 }, { 96, 1, -0.42 }, { 61, 0.6, 0.62 } } do
	local k = TAU / v[1]
	TRAINS[i] = { a = v[2], kx = k * cos(v[3]), kz = k * sin(v[3]), w = sqrt(G * k), ph = (i - 1) * 2.1, b = 0.5 * k * v[2] * v[2] }
end
export type State = { z: number, t: number, ox: number, lock: number, r0: number, zc: number, hh: number }
-- the big wave of the ride, and the low shore wave seen from the dock: where the crest stands, how high, and how much swell there is around it.
-- The swell is split into what only changes along a row and what only changes along a column, so a point costs a few multiplications and no sines.
local KIND = {
	G = {
		crest = function(s: State, q: number): (number, number)
			local a = 1 - ease(-70, 120, abs(q - 60) - 190)
			local h = mix(0.96 + 0.26 * sin(q * 0.0125 + 1) + 0.07 * sin(q * 0.029), 1, a)
			return H * (1 + (h - 1) * 0.3) * mix(0.03, 1, ease(-DOCK - 40, -DOCK - 230, q + s.z)), s.ox + 0.4 * mix(26 * sin(q * 0.0062 + 0.6), 0, a)
		end,
		col = function(s: State, x: number): (number, number, number) -- along, side part, factor
			return x + max(0, C60 * (s.t - s.lock)), ease(45, 190, abs(x)), mix(0.12, 1, ease(60, 330, abs(x - s.ox - 40)))
		end,
		row = function(s: State, z: number): (number, number, number) -- across, side part, factor
			return z, ease(-s.r0, -s.r0 - 140, z), ease(-DOCK + 60, -DOCK - 200, z)
		end,
		run = function(s: State) return s.ox + C60 * (s.t - s.lock) end,
		lift = 0.6,
	},
	O = {
		crest = function(s: State, q: number): (number, number)
			local u = (q + 60) / 620
			return s.hh * (0.3 + 0.7 * exp(-u * u)) * (0.95 + 0.05 * sin(q * 0.021)), mix(5, 14, s.hh / H) * sin(q * 0.0062 + 0.6) * ease(150, 400, abs(q))
		end,
		col = function(s: State, x: number): (number, number, number)
			return x + s.zc, 0, mix(0.22, 1, ease(-DOCK, -DOCK - 300, x + s.zc)) * mix(0.15, 1, ease(40, 200, abs(x - 1.6 * s.hh)))
		end,
		row = function(s: State, z: number): (number, number, number) return -z, mix(0.18, 1, ease(45, 190, abs(z))), 1 end,
		run = function(s: State) return s.zc end,
		lift = 0,
	},
}

-- ---------- a sheet of water ----------
local TILE = 80
local V3, dot, cross, unit = vector.create, vector.dot, vector.cross, vector.normalize
local SUN = Vector3.new(0.62, 0.25, -1).Unit :: any
local SKY, GOLD = V3(0.40, 0.50, 0.66), V3(1, 0.85, 0.66)
local function water(kind: string)
	local K = (KIND :: any)[kind]
	local b = raw("sheet" .. kind)
	local nq, nk = buffer.readf32(b, 0), buffer.readf32(b, 4)
	local o = 8
	local function floats(n: number): { number } local t = table.create(n) for i = 1, n do t[i] = buffer.readf32(b, o) o += 4 end return t end
	local QS, KK, KX = floats(nq), floats(nk), floats(nk) -- KX: fixed x, or 1e9 on the wave itself
	local N = nq * nk
	local SX, SY, AM = floats(N), floats(N), floats(N)
	local POS, NOR, UVS = table.create(N, Vector3.zero :: any), table.create(N, Vector3.yAxis :: any), table.create(N, Vector2.zero)
	local i0, i1 = nk, 1 -- first and last column on the wave
	for i = 1, nk do if KX[i] > 1e8 then i0 = min(i0, i) i1 = i else KX[i] = clamp(KX[i], -4100, 3600) end end
	local AR = table.create(N, 0) -- length of the wave's skin from its foot, for a wave of height 1
	local mid0 = 1
	for j = 1, nq do
		if abs(QS[j]) < abs(QS[mid0]) then mid0 = j end
		for i = i1 - 1, i0, -1 do local n = (j - 1) * nk + i AR[n] = AR[n + 1] - sqrt((SX[n + 1] - SX[n]) ^ 2 + (max(0, SY[n + 1]) - max(0, SY[n])) ^ 2) end
	end
	local BASE, GREEN, SHINE, COL = table.create(N), table.create(N, 0), table.create(N, 0), table.create(N)
	for j = 1, nq do
		local q = QS[j]
		for i = 1, nk do
			local n = (j - 1) * nk + i
			local up = KX[i] > 1e8 and max(0, SY[n]) * (kind == "O" and 0.9 or 1) or 0
			local k = KK[i]
			local bk = 1 - ease(7.2, 8.7, k)
			local thin = up + 0.2 * math.noise(i * 0.34, q * 0.012, 3)
			local gl = max(ease(0.56, 0.90, thin), ease(0.10, 0.42, thin) * bk) * ease(0.12, 0.42, up + 0.25 * bk * (up > 0 and 1 or 0))
			local nv = ease(0.1, 0.5, up) * 0.8
			local m = ease(0.35, 0.95, thin + 0.15 * bk)
			local r, g, bl = mix(0.025, 0.07, m), mix(0.34, 0.60, m), mix(0.40, 0.50, m)
			local top = ease(0.86, 1.02, up) * 0.7
			r, g, bl = mix(r, 0.20, top), mix(g, 0.70, top), mix(bl, 0.60, top)
			BASE[n] = V3(mix(mix(0.02, 0.03, nv), r, gl), mix(mix(0.09, 0.15, nv), g, gl), mix(mix(0.26, 0.32, nv), bl, gl))
			COL[n] = Color3.new(BASE[n].x, BASE[n].y, BASE[n].z)
			GREEN[n] = gl
			local tube = k >= 8 and ease(-45, 10, q) * (1 - ease(150, 200, q)) or 0
			SHINE[n] = (1 - 0.6 * gl) * (1 - 0.75 * tube)
		end
	end
	-- one piece per amount of foam, and one without dark ripples (C) for the green
	local PIECE = {}
	local function levelOf(j: number, i: number): string
		local n = (j - 1) * nk + i
		local a = (AM[n] + AM[n + 1] + AM[n + nk] + AM[n + nk + 1]) / 4
		local q, k = (QS[j] + QS[j + 1]) / 2, KK[i]
		if k >= 8.4 and q > -30 and q < 170 and a > 0.12 and a < 0.9 then return "T" end
		if a < 0.27 and max(GREEN[n], GREEN[n + 1], GREEN[n + nk], GREEN[n + nk + 1]) > 0.1 then return "C" end
		return a < 0.10 and "0" or a < 0.27 and "1" or a < 0.5 and "2" or "3"
	end
	-- where green meets rippled water both sides start from the dark ripple's own colour, so no seam shows
	local touchC, touchR = table.create(N, false), table.create(N, false)
	for j = 1, nq - 1 do for i = 1, nk - 1 do
		local n, t = (j - 1) * nk + i, levelOf(j, i) == "C" and touchC or touchR
		t[n], t[n + 1], t[n + nk], t[n + nk + 1] = true, true, true, true
	end end
	for n = 1, N do
		if touchC[n] then SHINE[n], GREEN[n] = 0, max(GREEN[n], 0.05) if touchR[n] and AM[n] < 0.27 then BASE[n] = V3(0.016, 0.078, 0.235) end end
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
	local S = { parts = {} }
	local XC, AX, EX = table.create(nk, 0), table.create(nk, 0), table.create(nk, 0)
	local CC, SS = {}, {}
	for a = 1, 4 do CC[a], SS[a] = table.create(nk, 0), table.create(nk, 0) end
	local phase = 0
	local function local_(s: State): CFrame return kind == "G" and CFrame.new(0, 0, s.z) or CFrame.new(0, 0, s.zc) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.new(0, 0, s.z) end
	function S.fill(s: State, eye: Vector3, all: boolean?)
		local T1, T2, T3, T4 = TRAINS[1], TRAINS[2], TRAINS[3], TRAINS[4]
		local c1, c2, c3, c4, s1, s2, s3, s4 = CC[1], CC[2], CC[3], CC[4], SS[1], SS[2], SS[3], SS[4]
		local A1, A2, A3, A4, B1, B2, B3, B4 = T1.a, T2.a, T3.a, T4.a, T1.b, T2.b, T3.b, T4.b
		local h0, cx0 = K.crest(s, QS[mid0])
		for i = 1, nk do
			local x = KX[i] > 1e8 and cx0 + SX[(mid0 - 1) * nk + i] * h0 or KX[i] + s.ox
			if kind == "O" and KK[i] == 16 then x = max(x, 3.36 * s.hh + 6 + 1.5 * (i - i1 - 1)) end
			local al
			al, AX[i], EX[i] = K.col(s, x)
			XC[i] = x
			c1[i], c2[i], c3[i], c4[i] = cos(T1.kx * al), cos(T2.kx * al), cos(T3.kx * al), cos(T4.kx * al)
			s1[i], s2[i], s3[i], s4[i] = sin(T1.kx * al), sin(T2.kx * al), sin(T3.kx * al), sin(T4.kx * al)
		end
		local run, zshift = K.run(s), s.z - floor(s.z / TILE) * TILE
		local off = run - floor(run / TILE) * TILE
		local lift, flat, t = K.lift, -(B1 + B2 + B3 + B4), s.t
		for j = 1, nq do
			local q = QS[j]
			local h, cx = K.crest(s, q)
			local z = s.z + q
			local ac, az, ez = K.row(s, z)
			local p = T1.kz * ac - T1.w * t + T1.ph
			local r1, i1_ = cos(p), sin(p)
			p = T2.kz * ac - T2.w * t + T2.ph
			local r2, i2_ = cos(p), sin(p)
			p = T3.kz * ac - T3.w * t + T3.ph
			local r3, i3_ = cos(p), sin(p)
			p = T4.kz * ac - T4.w * t + T4.ph
			local r4, i4_ = cos(p), sin(p)
			local base = (j - 1) * nk
			local far1, far2, g1, g2 = 0, 0, 0, 0
			if kind == "G" then
				local e = ease(-DOCK - 150, -DOCK - 420, z)
				far1, far2 = s.ox - 940 + 34 * sin(z * 0.0042 + 2), s.ox + 980 + 34 * sin(z * 0.0042 + 3)
				g1, g2 = 34 * e * (0.62 + 0.38 * sin(z * 0.0075 + 4.2)), 30 * e * (0.62 + 0.38 * sin(z * 0.0075 + 6.3))
			end
			local v = (zshift + q) / TILE
			local foot, head = cx + SX[base + i1] * h, cx + SX[base + i0] * h - AR[base + i0] * h
			for i = 1, nk do
				local n = base + i
				local a = max(AX[i], az) * EX[i] * ez
				local y = 0
				if a > 0.004 then
					local w1, w2, w3, w4 = c1[i] * r1 - s1[i] * i1_, c2[i] * r2 - s2[i] * i2_, c3[i] * r3 - s3[i] * i3_, c4[i] * r4 - s4[i] * i4_
					y = a * (w1 * (A1 + 2 * B1 * w1) + w2 * (A2 + 2 * B2 * w2) + w3 * (A3 + 2 * B3 * w3) + w4 * (A4 + 2 * B4 * w4) + flat + lift)
				end
				if i >= i0 and i <= i1 then
					POS[n] = V3(cx + SX[n] * h, y + max(0, SY[n]) * h, q)
					UVS[n] = Vector2.new((AR[n] * h + off) / TILE, v)
				else
					local x = XC[i]
					if g1 > 0.05 then
						local d = (x - far1) / 120
						if d > -3 and d < 3 then y += g1 * exp(-d * d) end
						d = (x - far2) / 130
						if d > -3 and d < 3 then y += g2 * exp(-d * d) end
					end
					POS[n] = V3(x, y, q)
					UVS[n] = Vector2.new((x - (i < i0 and head or foot) + off) / TILE, v)
				end
			end
		end
		phase = (phase + 1) % 3
		local cf = local_(s)
		local E, L = cf:PointToObjectSpace(eye) :: any, cf:VectorToObjectSpace(SUN :: any) :: any
		for j = 1, nq do
			local a, c = (j > 1 and -nk or 0), (j < nq and nk or 0)
			local base = (j - 1) * nk
			local paint = all or j % 3 == phase -- colours follow the eye and the sun a third of the rows at a time
			for n = base + 1, base + nk do
				local l, r = n > base + 1 and n - 1 or n, n < base + nk and n + 1 or n
				local nn = unit(cross(POS[n + c] - POS[n + a], POS[r] - POS[l]))
				NOR[n] = nn
				if paint then
					local V = unit(E - POS[n])
					local f = dot(nn, V)
					if f < 0 then nn, f = -nn, -f end
					f = 1 - f
					local k = BASE[n]
					local sp = dot(nn, unit(V + L))
					k += (SKY - k) * ((0.03 + 0.62 * f * f * f * f) * (touchC[n] and 0 or 1))
					if sp > 0.86 then k += GOLD * (1.35 * sp ^ 34 * SHINE[n]) end
					COL[n] = Color3.new(min(1, k.x), min(1, k.y), min(1, k.z))
				end
			end
		end
	end
	function S.send(all: boolean?)
		for a, p in PIECE do
			local ix, P, N2, U = p.ix, p.P, p.N, p.U
			local mid = p.mid
			for a = 1, #ix do local n = ix[a] P[a], N2[a], U[a] = POS[n] - mid, NOR[n], UVS[n] end
			p.mesh:BatchSetValues(p.vid, P) p.mesh:BatchSetValues(p.nid, N2) p.mesh:BatchSetValues(p.uid, U)
			if all or a % 3 == phase then
				local C = p.C
				for a = 1, #ix do C[a] = COL[ix[a]] end
				p.mesh:BatchSetValues(p.cid, C)
			end
		end
	end
	function S.build(s: State, eye: Vector3)
		S.fill(s, eye, true)
		local row = (mid0 - 1) * nk
		local TX, TZ = tiles(nk, function(i) return POS[row + i].x end), tiles(nq, function(j) return QS[j] end)
		local faces = {}
		for j = 1, nq - 1 do for i = 1, nk - 1 do local l = levelOf(j, i) .. " " .. TX[i] .. " " .. TZ[j] faces[l] = faces[l] or {} table.insert(faces[l], (j - 1) * nk + i) end end
		for key, list in faces do
			local level = key:sub(1, 1)
			local lo, hi = POS[list[1]] :: Vector3, POS[list[1]] :: Vector3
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
			m = fixedMesh(m, vid, nid, uid, cid)
			local part = AssetService:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
			part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.DoubleSided, part.Color = "Water" .. kind .. level, true, false, false, false, false, true, Color3.new(1, 1, 1)
			look(level).Parent = part
			part.Parent = stage
			table.insert(S.parts, part)
			table.insert(PIECE, { mesh = m, ix = ix, vid = vid, nid = nid, uid = uid, cid = cid, P = table.create(#ix), N = table.create(#ix), U = table.create(#ix), C = table.create(#ix), part = part, mid = mid })
			print("[water] piece", kind, key, #ix, "points", #list * 2, "triangles")
		end
	end
	function S.place(s: State) local cf = local_(s) for _, p in PIECE do p.part.CFrame = cf * CFrame.new(p.mid) end end
	function S.show(on: boolean) for _, p in S.parts do p.LocalTransparencyModifier = on and 0 or 1 end end
	function S.raw() return POS, NOR, UVS, COL, nq, nk end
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
	Lighting.Brightness, Lighting.ExposureCompensation = Workspace:GetAttribute("WaterSun") or 0.7, 0 -- a stronger sun lays a grey-purple sheen over smooth water at low graphics
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(190, 198, 212), Color3.fromRGB(205, 213, 226)
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.35, 0.2
	Lighting.ColorShift_Top = Color3.fromRGB(40, 26, 8)
	Lighting.GlobalShadows = true
	Lighting.FogStart, Lighting.FogEnd = 220, 2100
end

local HAZE: { Color3 } = {}
do
	local faces = { Ft = raw("skyFt"), Bk = raw("skyBk"), Rt = raw("skyRt"), Lf = raw("skyLf") }
	local n = sqrt(buffer.len(faces.Ft) / 3)
	for a = 0, 63 do
		local x, z = sin(a / 64 * math.pi * 2), -cos(a / 64 * math.pi * 2)
		local side = abs(z) >= abs(x)
		local b = side and (z < 0 and faces.Ft or faces.Bk) or (x > 0 and faces.Rt or faces.Lf)
		local m = max(abs(x), abs(z))
		local u = (side and (z < 0 and x or -x) or (x > 0 and z or -z)) / m
		local i = (clamp(((1 - 0.02 / m) / 2 * n) // 1, 0, n - 1) * n + clamp(((u + 1) / 2 * n) // 1, 0, n - 1)) * 3
		HAZE[a] = Color3.fromRGB(rd(b, i), rd(b, i + 1), rd(b, i + 2))
	end
end
local function haze(look: Vector3)
	local a = (math.atan2(look.X, -look.Z) / (math.pi * 2) * 64) % 64
	Lighting.FogColor = HAZE[a // 1 % 64]:Lerp(HAZE[(a // 1 + 1) % 64], a % 1)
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
local tail, tailE = spray(Vector3.new(2.4, 0.4, 3), 34, 0.3, 1.4, NumberRange.new(0.35, 0.7), 0.6, 9, WHITE)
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
local drawn = -1
local function drawWake(f: number, z: number)
	if f == drawn then return end -- the film has 30 steps a second
	drawn = f
	local o = f * (WROWS * 10 + 1) * 2
	local n = buffer.readi16(WK, o)
	wakePart.LocalTransparencyModifier = n > 1 and 0 or 1
	if n < 2 then return end
	local E = pose(f, 37).Position - Vector3.new(0, 0, z) -- 6% nearer the eye, against being covered by these coarser sheets; the wake still drops out for moments, see the vault note
	for j = 0, WROWS - 1 do
		local r = min(j, n - 1)
		for i = 0, 2 do
			local a = o + 2 + (r * 10 + i * 3) * 2
			wp[j * 3 + i + 1] = Vector3.new(buffer.readi16(WK, a) / 16, buffer.readi16(WK, a + 2) / 16, buffer.readi16(WK, a + 4) / 16):Lerp(E, 0.06)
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
SEA.G.build((state(rideFrame)), pose(rideFrame, 37).Position)
SEA.O.build((state(frameAt(3))), pose(frameAt(3), 37).Position)
print(string.format("[water] built in %.1f s", os.clock() - started))
Workspace:SetAttribute("WaterReady", true)

local cam = Workspace.CurrentCamera
local lastLook, lastRide = Vector3.zero, false
local fillMs, sendMs, clock, shown = 0, 0, 0, ""
RunService.RenderStepped:Connect(function(dt)
	cam.CameraType = Enum.CameraType.Scriptable
	local hold = Workspace:GetAttribute("WaterTime")
	local t
	if hold then t = hold else clock = (clock + dt) % 23 t = clock < 8 and clock or 24.8 + (clock - 8) end
	local f = frameAt(t)
	local s, ride = state(f)
	cam.CFrame, cam.FieldOfView = pose(f, 37), num(f, 10)
	local cut = cam.CFrame.LookVector:Dot(lastLook) < 0.9 or ride ~= lastRide -- a cut to another view: paint every colour at once
	lastLook, lastRide = cam.CFrame.LookVector, ride
	haze(cam.CFrame.LookVector)
	local sea = ride and SEA.G or SEA.O
	local which = ride and "G" or "O"
	if which ~= shown then shown = which SEA.G.show(ride) SEA.O.show(not ride) for _, p in dockParts do p.LocalTransparencyModifier = 0 end for _, e in { crashE, lipE, mouthE, tailE } do e.Enabled = ride end end
	if not Workspace:GetAttribute("WaterFreeze") then
		local a = os.clock() sea.fill(s, cam.CFrame.Position, cut)
		local b = os.clock() sea.send(cut)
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
	for _, d in dome do d[1].Position = cam.CFrame.Position + d[2] end
	cam.Focus = cam.CFrame * CFrame.new(0, 0, -40)
end)
task.spawn(function() while task.wait(1) do Workspace:SetAttribute("WaterFill", fillMs) Workspace:SetAttribute("WaterSend", sendMs) end end)
