--!strict
-- Boats and buoys ride the terrain water: every model tagged "Bob" (set by the map build) rises,
-- falls and rocks a little around where it was placed. Client only, so it costs the server nothing.
-- Only those near the camera, in front of it and showing move: driving all 94 every frame was the client's
-- biggest script cost. The 90 buoys of the lanes show only during a ride (Controllers/SeaLanes).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local State = require(script.Parent.Parent.State)

local RANGE = 220 -- studs from the camera; past this the motion is too small to see
local CLOSE = 80 -- nearer than this it moves every frame, further away every second one
local SIZE = 25 -- studs: a boat reaches this far into the picture from beside it

local Bobbing = {}

type Entry = {
	base: CFrame,
	phase: number,
	lift: number,
	lane: boolean,
	parts: { BasePart }?, -- found when it first moves; nil when it has a seat
	from: { CFrame }, -- where each part sits in the model
	looked: boolean,
}
local live: { [Model]: Entry } = {}

local function add(inst: Instance)
	if inst:IsA("Model") and not live[inst] then
		-- buoys are small and bounce more; boats are heavy and move slowly
		local lift = if inst.Name == "Buoy" then 0.35 else 0.2
		live[inst] = {
			base = inst:GetPivot(),
			phase = math.random() * math.pi * 2,
			lift = lift,
			lane = inst.Parent ~= nil and inst.Parent.Name == "Lanes",
			parts = nil,
			from = {},
			looked = false,
		}
	end
end

-- All parts of a model, to be moved together with every other model in one call. A boat with a seat is
-- left to PivotTo, which carries whoever sits in it.
local function look(m: Model, e: Entry)
	e.looked = true
	local parts: { BasePart } = {}
	local pivot = m:GetPivot()
	for _, d in m:GetDescendants() do
		if d:IsA("Seat") then
			return
		elseif d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(e.from, pivot:Inverse() * d.CFrame)
		end
	end
	e.parts = parts
end

function Bobbing.start()
	for _, m in CollectionService:GetTagged("Bob") do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal("Bob"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Bob"):Connect(function(inst)
		live[inst :: Model] = nil
	end)
	local moved: { BasePart }, to: { CFrame } = {}, {}
	local even = false
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		even = not even
		local eye, ahead = camera.CFrame.Position, camera.CFrame.LookVector
		local riding = State.phase == "Towing"
		local t = os.clock()
		for m, e in live do
			if e.lane and not riding then
				continue
			end
			local off = e.base.Position - eye
			local far = off.Magnitude
			if far > RANGE or (far > CLOSE and even) or off:Dot(ahead) < -SIZE then
				continue
			end
			local w = t * 1.3 + e.phase
			local at = e.base
				* CFrame.new(0, math.sin(w) * e.lift, 0)
				* CFrame.Angles(math.sin(w * 0.8) * 0.025, 0, math.cos(w * 0.7) * 0.035)
			if not e.looked then
				look(m, e)
			end
			local parts = e.parts
			if parts then
				for i, p in parts do
					table.insert(moved, p)
					table.insert(to, at * e.from[i])
				end
			else
				m:PivotTo(at)
			end
		end
		if #moved > 0 then
			workspace:BulkMoveTo(moved, to, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(moved)
			table.clear(to)
		end
	end)
end

return Bobbing
