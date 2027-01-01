--!strict
-- The map's own water lies flat at 0, and would cover every trough of the swell. So it is lowered, on this
-- player's screen only: a little by the islands, where people swim and the swell stays above -0.7, and to
-- -16 further out, below the trough in front of the big wave (about -13).
-- The map streams in and out, and its water comes back at its old height. So lines through the top layer of the water
-- are read, at most one a frame, each one cell wide and as long as the whole area: the near ones, which lie round the
-- camera, and the wide ones. Only a block where a line finds water that stands too high is read whole, and lowered.
-- In Studio any read takes about 1 ms on average, however short: now and then it has to wait. So few reads count,
-- not small ones: a line is read again when the camera has moved on, often while high water turns up, and otherwise
-- seldom, as nothing tells when terrain streams in. Beyond FAR the map has not streamed in.
local BLOCK, CELL, NEAR, FAR, AHEAD, SWIM = 64, 4, 576, 1152, 192, 300
local REST = 2 -- seconds before a block is lowered again
local TOP = { "LiquidOccupancy" }
local ALL = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
-- Where in its blocks a line runs. Open water shows at once, a strip along a shore after some rounds.
local PLACES = { 8, 0, 12, 4, 10, 2, 14, 6, 9, 1, 13, 5, 11, 3, 15, 7 }

local Sink = {}

local todo: { [Vector3]: boolean } = {} -- blocks with water to lower, by their corner
local done: { [Vector3]: number } = {}
type Line = { z: number, t: number, round: number } -- where its middle was, when it was read, how often
-- moved: blocks the camera may go on before a line is read again. Otherwise after some seconds: soon while water is
-- being lowered, shore until all places in the blocks had their turn, late after that
type Lines = {
	reach: number,
	moved: number,
	soon: number,
	shore: number,
	late: number,
	at: { [number]: Line },
}
local near: Lines = { reach = NEAR, moved = 3, soon = 0.6, shore = 1, late = 10, at = {} }
local wide: Lines = { reach = FAR, moved = 4, soon = 1.2, shore = 6, late = 20, at = {} }
local STIR = 3 -- seconds after the last high water in which more is likely
local stirred = -STIR
local was: Vector3? = nil
local frame = 0

local function lower(corner: Vector3)
	local terrain = workspace.Terrain :: any
	local x, z = corner.X, corner.Z
	local region = Region3.new(Vector3.new(x, -20, z), Vector3.new(x + BLOCK, 0, z + BLOCK))
	local cells = terrain:ReadVoxelChannels(region, CELL, ALL)
	local changed = false
	for i, slab in cells.LiquidOccupancy do
		for j, row in slab do
			for k, w in row do
				if w > 0.02 then
					local by = Vector3.new(x + i * CELL - 2, 0, z + k * CELL - 2).Magnitude < SWIM
					local most = if by then (if j == 5 then 0.8 else 1) elseif j == 1 then 1 else 0
					if w > most + 0.02 then
						row[k], changed = most, true
					end
				end
			end
		end
	end
	if changed then
		terrain:WriteVoxelChannels(region, CELL, {
			SolidMaterial = cells.SolidMaterial,
			SolidOccupancy = cells.SolidOccupancy,
			LiquidOccupancy = cells.LiquidOccupancy,
		})
	end
end

-- The line that has waited longest for its time, and how long: 1 is due.
local function next(lines: Lines, middle: Vector3, now: number): (number, number)
	local reach, stir = lines.reach, now - stirred < STIR
	local best, most = 0, 0
	for left = middle.X - reach, middle.X + reach, BLOCK do
		local line, wait = lines.at[left], 1e3
		if line and math.abs(line.z - middle.Z) < lines.moved * BLOCK then
			local limit = if stir
				then lines.soon
				elseif line.round < #PLACES then lines.shore
				else lines.late
			wait = (now - line.t) / limit
		end
		if wait > most then
			best, most = left, wait
		end
	end
	return best, most
end
-- Reads a line, and notes the blocks with water that stands too high.
local function look(lines: Lines, left: number, middle: Vector3, now: number)
	local reach = lines.reach
	local line = lines.at[left] or { z = 0, t = 0, round = 0 }
	lines.at[left] = line
	line.z, line.t = middle.Z, now
	line.round += 1
	local x, z = left + PLACES[(line.round - 1) % #PLACES + 1] * CELL, middle.Z - reach
	local region =
		Region3.new(Vector3.new(x, -CELL, z), Vector3.new(x + CELL, 0, z + 2 * reach + BLOCK))
	local row = (workspace.Terrain :: any):ReadVoxelChannels(region, CELL, TOP).LiquidOccupancy[1][1]
	local across = (x + 2) * (x + 2)
	for k, w in row do
		if w > 0.02 then
			local there = z + k * CELL - 2
			if w > 0.82 or across + there * there >= SWIM * SWIM then
				local corner = Vector3.new(left, 0, there // BLOCK * BLOCK)
				if (corner - middle).Magnitude <= FAR then
					todo[corner], stirred = true, now
					if line.round >= #PLACES then
						line.round = 0 -- this water is new: all places once more
					end
				end
			end
		end
	end
end

-- Once a frame. most: how many blocks may be lowered now. light: for weak devices, a line every second frame.
function Sink.step(eye: CFrame, most: number, light: boolean?)
	local ahead = eye.LookVector * Vector3.new(1, 0, 1)
	local p = eye.Position + (if ahead.Magnitude > 0.1 then ahead.Unit else ahead) * AHEAD
	local middle = Vector3.new(p.X // BLOCK, 0, p.Z // BLOCK) * BLOCK
	local now = os.clock()
	if not was or (middle - was).Magnitude > 8 * BLOCK then -- somewhere else at once: all of it streams in
		near.at, wide.at, stirred = {}, {}, now
	end
	was = middle
	frame += 1
	if not light or frame % 2 == 0 then
		local a, soon = next(near, middle, now)
		local b, late = next(wide, middle, now)
		if math.max(soon, late) >= 1 then
			if soon >= late then
				look(near, a, middle, now)
			else
				look(wide, b, middle, now)
			end
		end
	end
	for _ = 1, most do
		local best: Vector3?, least = nil, math.huge
		for corner in todo do
			local away = (corner - middle).Magnitude
			if away > FAR or now - (done[corner] or -REST) < REST then
				todo[corner] = nil
			elseif away < least then
				best, least = corner, away
			end
		end
		if not best then
			break
		end
		todo[best], done[best] = nil, now
		lower(best)
	end
end

return Sink
