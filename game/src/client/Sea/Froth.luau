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
-- The two layers lie side by side and overlap: one picture over the whole width would be stretched too far.
local SHIFT = 2 -- columns from the lower layer to the upper one
local PLACES = ACROSS + SHIFT * (LAYERS - 1) -- columns of the band as a whole
local HIGH = 4.2 -- studs a heap stands out from the wall
-- Each place on the wall costs about 10 microseconds to look up: up to NEAR studs ahead it is done every frame, up to
-- FAR every third, beyond that every sixth, and only for every second column.
local NEAR, FAR = 35, 100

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
local HOP = 64
local begun = -1

local function place(b: number, j: number, i: number): number
	return ((b - 1) * ROWS + j - 1) * PLACES + i
end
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
			if n % 8 < 4 then 240 else -240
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
	-- the mesh stands still and jumps ahead now and then, so that only what changes has to be worked out
	local start = rider // HOP * HOP
	local hop = start ~= begun
	begun = start
	local mid = Vector3.new(0, 30, -start - 180)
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
		local ahead = band.from - rider
		local every = if ahead < NEAR then 1 elseif ahead < FAR then 3 else 6
		if not (fresh or hop or (turn + b) % every == 0) then
			continue
		end
		local length = 30
		for j = 1, ROWS do
			local along = (j - 1) / (ROWS - 1)
			local r = band.from + band.long * along
			local low = band.low + band.lowTurn * along
			local top = band.top + band.topTurn * along
			for i = 1, PLACES, 2 do
				local n = place(b, j, i)
				base[n], out[n] = wall(r, low + (top - low) * (i - 1) / (PLACES - 1))
				if i > 1 then
					base[n - 1] = (base[n - 2] + base[n]) / 2
					out[n - 1] = (out[n - 2] + out[n]) / 2
				end
			end
			local first = place(b, j, 1)
			if j == 1 then -- the picture is twice as long as wide
				length = math.max(12, (base[first + ACROSS - 1] - base[first]).Magnitude * 2)
			end
			local ends = math.sin(math.pi * math.clamp(along, 0.02, 0.98)) ^ 0.5
			local seen = band.seen * (if j == 1 or j == ROWS then 0 else 1)
			for layer = 1, LAYERS do
				local skip = (layer - 1) * SHIFT
				for i = 1, ACROSS do
					local across = (i - 1 + skip) / (PLACES - 1)
					-- it boils: heaps rise and fall, each at its own time, and longer than two rows or it zigzags
					local heap = math.sin(math.pi * math.clamp(across, 0.08, 0.92))
						* ends
						* (
							0.75
							+ 0.25 * math.sin(r * 0.2 - t * 5.3 + across * 4)
							+ 0.12 * math.sin(r * 0.33 + t * 7.9 - across * 7)
						)
					local n, q = slot(b, layer, j, i), first + i - 1 + skip
					at[n] = base[q] + out[q] * (0.5 * layer + heap * HIGH) - mid
					-- the picture is torn at its two sides
					uv[n] = Vector2.new(
						0.06 + 0.88 * (i - 1) / (ACROSS - 1),
						(band.long * along) / length
							+ layer * 0.43
							+ band.id * 0.23
							+ t * (if layer == 1 then 0.25 else 0.35)
					)
					m:SetColorAlpha(cid[n], seen)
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
