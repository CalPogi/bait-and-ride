--!strict
-- The white trail the board leaves on the water. Give it the trail's points, newest first; it keeps none.
--
--   Wake.draw(lane, points)   each: { at = Vector3, side = Vector3, wide = number, age = 0..1, far = studs }
--   Wake.hide()

local Pictures = require(script.Parent.Pictures)
local Sheet = require(script.Parent.Sheet)

local AssetService = game:GetService("AssetService")

local ROWS = 40
local LENGTH = 26 -- studs of trail one picture covers
local LIFT = 0.35 -- above the water, whose grid is coarser than the trail's

export type Point = {
	at: Vector3,
	side: Vector3,
	up: Vector3,
	wide: number,
	age: number,
	far: number,
}

local Wake = {}

local mesh: EditableMesh? = nil
local part: MeshPart? = nil
local vid: { number }, uid: { number }, cid: { number } = {}, {}, {}
local at: { Vector3 }, uv: { Vector2 } = {}, {}

function Wake.build(folder: Instance)
	local m = AssetService:CreateEditableMesh()
	assert(m, "no memory left for the wake")
	local away = m:AddNormal(Sheet.AWAY)
	for j = 1, ROWS do
		for i = 1, 3 do
			-- as big as a trail gets: Roblox decides from this box whether it can be seen
			table.insert(
				vid,
				m:AddVertex(
					Vector3.new((i - 2) * 30, if j % 2 == 0 then 12 else -12, (j - 20.5) * 3.5)
				)
			)
			table.insert(uid, m:AddUV(Vector2.zero))
			table.insert(cid, m:AddColor(Color3.new(1, 1, 1), 1))
		end
	end
	for j = 0, ROWS - 2 do
		for i = 1, 2 do
			local a = j * 3 + i
			for _, t in { { a, a + 1, a + 3 }, { a + 1, a + 4, a + 3 } } do
				local f = m:AddTriangle(vid[t[1]], vid[t[2]], vid[t[3]])
				m:SetFaceUVs(f, { uid[t[1]], uid[t[2]], uid[t[3]] })
				m:SetFaceNormals(f, { away, away, away })
				m:SetFaceColors(f, { cid[t[1]], cid[t[2]], cid[t[3]] })
			end
		end
	end
	local fixed = Sheet.fixed(m, vid, uid, cid)
	local p = Sheet.part(fixed, Pictures.wake(), "Wake")
	p.Transparency = 0.02
	p.LocalTransparencyModifier = 1
	p.Parent = folder
	mesh, part = fixed, p
end

function Wake.draw(lane: CFrame, points: { Point })
	local m, p = mesh, part
	if not m or not p then
		return
	end
	if #points < 2 then
		Wake.hide()
		return
	end
	-- its part stands in the middle of the trail: left at sea level it counted as hidden inside the wave
	local mid = (points[1].at + points[#points].at) / 2
	-- whole pictures taken off the same for every row: wrapping each point alone squeezed the foam into dots
	local off = math.floor(points[#points].far / LENGTH)
	for j = 1, ROWS do
		local u = (j - 1) / (ROWS - 1) * (#points - 1)
		local a = points[math.floor(u) + 1]
		local b = points[math.min(math.floor(u) + 2, #points)]
		local f = u % 1
		local fade = 1 - math.clamp((a.age + (b.age - a.age) * f - 0.8) / 0.2, 0, 1)
		local wide = (a.wide + (b.wide - a.wide) * f) * fade
		local side = a.side:Lerp(b.side, f)
		-- no hard edge at either end: it comes up over the newest tenth and thins out over the older half
		local age = a.age + (b.age - a.age) * f
		local seen = math.clamp(u / (#points - 1) * 10, 0, 1)
			* (1 - math.clamp((age - 0.4) / 0.6, 0, 1))
		local c = a.at:Lerp(b.at, f) + a.up:Lerp(b.up, f) * LIFT - mid
		local far = (a.far + (b.far - a.far) * f) / LENGTH - off
		for i = 0, 2 do
			local n = (j - 1) * 3 + i + 1
			at[n] = c + side * (wide * (i - 1))
			uv[n] = Vector2.new(i / 2, far)
			m:SetColorAlpha(cid[n], seen)
		end
	end
	local writer = m :: any
	writer:BatchSetValues(vid, at)
	writer:BatchSetValues(uid, uv)
	p.CFrame = lane * CFrame.new(mid)
	p.LocalTransparencyModifier = 0
end

function Wake.hide()
	if part then
		part.LocalTransparencyModifier = 1
	end
end

return Wake
