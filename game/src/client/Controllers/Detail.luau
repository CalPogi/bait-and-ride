--!strict
--!native
-- Leaves out the parts of the map that nobody can see from where the camera is:
-- * a dark outline once its line is thinner than about half a pixel (it is an extra mesh as heavy as the
--   piece itself, and outlines are 4 of every 10 triangles of the map);
-- * whatever lies wholly under the sea while the camera is above it: the sea is opaque (Controllers/Water);
-- * a piece only a few pixels large.
-- Measured in pixels, so a phone's small screen leaves out more than a monitor. Local to each player.
-- The ride's lanes are not touched: Controllers/SeaLanes shows and hides those.

local RunService = game:GetService("RunService")

local Smooth = require(script.Parent.Smooth)

local LINE = { 0.5, 0.8, 1.3 } -- pixels: thinnest outline drawn, by Smooth.level
local SMALL = { 3, 4.5, 7 } -- pixels from the middle to the edge of the smallest piece drawn
local SLACK = 0.9 -- goes at 90% of the size at which it comes, so nothing flickers at the limit
local EACH = 250 -- parts looked at in a frame
local STILL = 1.5 -- studs the camera may move before anything is looked at again
local JUMP = 40 -- a camera that moves this far in one frame has everything looked at in that frame
local SEA = 0.05 -- the height of the sea's surface

type Entry = {
	part: MeshPart,
	at: Vector3,
	reach: number, -- half its diagonal, in studs
	line: number, -- how thick its outline is, or 0 for a piece
	sunk: boolean, -- all of it is under the sea
	hidden: boolean,
	place: number, -- in `list`
}

local list: { Entry } = {}
local known: { [Instance]: Entry } = {}

local Detail = {}

-- How thick an outline is: the map build writes it down (tools/forge/build.luau). Else as in
-- tools/world/mapkit.py, for a piece that was not made larger.
local function thickness(part: MeshPart): number
	local ink = part:GetAttribute("Ink")
	if typeof(ink) == "number" then
		return ink
	end
	local big = math.max(part.Size.X, part.Size.Y, part.Size.Z)
	return if big < 4 then 0.05 elseif big < 30 then 0.075 else 0.1
end

local function add(inst: Instance)
	if not inst:IsA("MeshPart") or known[inst] then
		return
	end
	local entry: Entry = {
		part = inst,
		at = inst.Position,
		reach = inst.Size.Magnitude / 2,
		line = if inst.Name == "Outline" then thickness(inst) else 0,
		sunk = inst.Position.Y + inst.Size.Y / 2 < SEA, -- the map only turns pieces about their upright
		hidden = false,
		place = #list + 1,
	}
	known[inst] = entry
	table.insert(list, entry)
end

local function drop(inst: Instance)
	local entry = known[inst]
	if not entry then
		return
	end
	known[inst] = nil
	local last = list[#list]
	list[entry.place] = last
	last.place = entry.place
	list[#list] = nil
	entry.part.LocalTransparencyModifier = 0
end

function Detail.start()
	local map = workspace:WaitForChild("Map")
	local fresh = true -- something changed: look at everything again
	local function watch(group: Instance)
		if group.Name == "Lanes" then
			return
		end
		-- pieces come and go with streaming
		group.DescendantAdded:Connect(function(inst)
			add(inst)
			fresh = true
		end)
		group.DescendantRemoving:Connect(drop)
		for _, inst in group:GetDescendants() do
			add(inst)
		end
		fresh = true
	end
	map.ChildAdded:Connect(watch)
	for _, group in map:GetChildren() do
		watch(group)
	end

	local nextOne, left = 1, 0 -- where the round is, and how many it still has to look at
	local from, before = Vector3.zero, Vector3.zero -- the camera at the round's start, and a frame ago
	local zoom, level, off, under = 0, 0, false, false
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		-- pixels that one stud takes up at a distance of one stud
		local pixels = camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView / 2))
		local below = eye.Y < SEA + 0.5
		local all = (eye - before).Magnitude > JUMP or below ~= under or Smooth.off ~= off
		before = eye
		if
			all
			or fresh
			or (eye - from).Magnitude > STILL
			or math.abs(pixels / math.max(zoom, 1) - 1) > 0.05
			or Smooth.level ~= level
		then
			if all or left <= 0 then
				from, zoom, level, off, under = eye, pixels, Smooth.level, Smooth.off, below
				fresh = false
				left = #list
			end
		end
		if left <= 0 then
			return
		end

		local thin, small = LINE[Smooth.level + 1], SMALL[Smooth.level + 1]
		local count = math.min(if all then #list else math.min(EACH, left), #list)
		left -= count
		for _ = 1, count do
			if nextOne > #list then
				nextOne = 1
			end
			local e = list[nextOne]
			nextOne += 1
			local scale = pixels / math.max((e.at - eye).Magnitude - e.reach, 1)
			local slack = if e.hidden then 1 else SLACK
			local hide = not off
				and (
					(e.sunk and not below)
					or e.reach * scale < small * slack
					or (e.line > 0 and e.line * scale < thin * slack)
				)
			if hide ~= e.hidden then
				e.hidden = hide
				e.part.LocalTransparencyModifier = if hide then 1 else 0
			end
		end
	end)
end

return Detail
