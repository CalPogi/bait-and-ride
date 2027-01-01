--!strict
-- The white water on the wave's wall that the rider has to get past (shared/Surf, Foam): tumbling heaps of foam,
-- all in one mesh. They stand still in the lane while the ride comes to them.
--
--   Froth.draw(lane, bands, wall, rider, t)   bands: by place in the mesh, 1 to Froth.BANDS
--   Froth.hide()

local AssetService = game:GetService("AssetService")

local Pictures = require(script.Parent.Pictures)
local Sheet = require(script.Parent.Sheet)

local BANDS, ROWS, ACROSS, LAYERS = 10, 7, 5, 2
local LENGTH = 30 -- studs of foam one picture covers
local HIGH = 4.2 -- studs a heap stands out from the wall
local NEAR = 70 -- studs ahead: nearer ones follow the water every frame, the others every fourth

export type Band = {
	id: number, -- the same for the same white water, every frame
	from: number, -- the nearer end, along the lane
	long: number,
	low: number, -- its edges up the wall at the nearer end, and how much higher they are at the other
	top: number,
	lowTurn: number,
	topTurn: number,
	seen: number,
}
type Wall = (number, number) -> (Vector3, Vector3)

local Froth = {}
Froth.BANDS = BANDS

local mesh: EditableMesh? = nil
local part: MeshPart? = nil
local vid: { number }, uid: { number }, cid: { number } = {}, {}, {}
local at: { Vector3 }, uv: { Vector2 } = {}, {}
-- what each place in the mesh shows, and the water there when it was last looked up
local shown: { number } = table.create(BANDS, 0)
local base: { Vector3 }, out: { Vector3 } = {}, {}
local turn = 0

local function slot(b: number, layer: number, j: number, i: number): number
	return ((b - 1) * LAYERS + layer - 1) * ROWS * ACROSS + (j - 1) * ACROSS + i
end

function Froth.build(folder: Instance)
	local m = AssetService:CreateEditableMesh()
	assert(m, "no memory left for the white water")
	local away = m:AddNormal(Sheet.AWAY)
	for n = 1, BANDS * LAYERS * ROWS * ACROSS do
		-- as far as they ever reach: Roblox decides from this box whether the part can be seen
		local far = Vector3.new(
			if n % 2 == 0 then 70 else -70,
			if n % 4 < 2 then 60 else -60,
			if n % 8 < 4 then 190 else -190
		)
		vid[n] = m:AddVertex(far)
		uid[n] = m:AddUV(Vector2.zero)
		cid[n] = m:AddColor(Color3.new(1, 1, 1), 1)
		at[n], uv[n] = Vector3.zero, Vector2.zero
	end
	for b = 1, BANDS do
		for layer = 1, LAYERS do
			for j = 1, ROWS - 1 do
				for i = 1, ACROSS - 1 do
					local a, c = slot(b, layer, j, i), slot(b, layer, j + 1, i)
					for _, t in { { a, a + 1, c }, { a + 1, c + 1, c } } do
						local f = m:AddTriangle(vid[t[1]], vid[t[2]], vid[t[3]])
						m:SetFaceUVs(f, { uid[t[1]], uid[t[2]], uid[t[3]] })
						m:SetFaceNormals(f, { away, away, away })
						m:SetFaceColors(f, { cid[t[1]], cid[t[2]], cid[t[3]] })
					end
				end
			end
		end
	end
	local fixed = Sheet.fixed(m, vid, uid, cid)
	local p = Sheet.part(fixed, Pictures.wake(), "Froth")
	p.LocalTransparencyModifier = 1
	p.Parent = folder
	mesh, part = fixed, p
end

-- rider: where the player is along the lane. wall(r, s): the place there and which way the wall faces.
function Froth.draw(lane: CFrame, bands: { [number]: Band }, wall: Wall, rider: number, t: number)
	local m, p = mesh, part
	if not m or not p then
		return
	end
	if next(bands) == nil then
		Froth.hide()
		return
	end
	turn += 1
	local mid = Vector3.new(0, 30, -rider - 130)
	for b = 1, BANDS do
		local band = bands[b]
		if not band or band.seen <= 0 then
			if shown[b] ~= -1 then
				shown[b] = -1
				for n = slot(b, 1, 1, 1), slot(b, LAYERS, ROWS, ACROSS) do
					m:SetColorAlpha(cid[n], 0)
				end
			end
			for n = slot(b, 1, 1, 1), slot(b, LAYERS, ROWS, ACROSS) do
				at[n] = Vector3.zero
			end
			continue
		end
		local fresh = shown[b] ~= band.id
		shown[b] = band.id
		local look = fresh or band.from - rider < NEAR or (turn + b) % 4 == 0
		for j = 1, ROWS do
			local along = (j - 1) / (ROWS - 1)
			local r = band.from + band.long * along
			local low = band.low + band.lowTurn * along
			local top = band.top + band.topTurn * along
			local ends = math.sin(math.pi * math.clamp(along, 0.02, 0.98)) ^ 0.5
			for i = 1, ACROSS do
				local across = (i - 1) / (ACROSS - 1)
				local one = slot(b, 1, j, i)
				if look then
					local s = low + (top - low) * across
					base[one], out[one] = wall(r, s)
				end
				-- it boils: heaps rise and fall, each at its own time
				local heap = math.sin(math.pi * math.clamp(across, 0.08, 0.92))
					* ends
					* (
						0.75
						+ 0.25 * math.sin(r * 0.31 - t * 5.3 + across * 4)
						+ 0.2 * math.sin(r * 0.83 + t * 7.9 - across * 7)
					)
				local seen = band.seen * (if j == 1 or j == ROWS then 0 else 1)
				for layer = 1, LAYERS do
					local n = one + (layer - 1) * ROWS * ACROSS
					at[n] = base[one]
						+ out[one] * (0.5 + heap * HIGH * (if layer == 1 then 0.45 else 1))
						- mid
					-- the picture is torn at its two sides; the layers lie apart, so one fills the other's holes
					uv[n] = Vector2.new(
						0.06 + 0.88 * across,
						(band.long * along + layer * 13 + band.id * 7) / LENGTH
							+ t * (if layer == 1 then 0.25 else 0.45)
					)
					if fresh or look then
						m:SetColorAlpha(cid[n], seen)
					end
				end
			end
		end
	end
	local writer = m :: any
	writer:BatchSetValues(vid, at)
	writer:BatchSetValues(uid, uv)
	p.CFrame = lane * CFrame.new(mid)
	p.LocalTransparencyModifier = 0
end

function Froth.hide()
	if part then
		part.LocalTransparencyModifier = 1
	end
end

return Froth
