--!strict
-- The map's own water lies flat at 0, and would cover every trough of the swell. So it is lowered, on this
-- player's screen only: a little by the islands, where people swim and the swell stays above -0.7, and to
-- -16 further out, below the trough in front of the big wave (about -13).
-- The map streams in and out, and its water comes back at its old height. So two lines through the top layer of the
-- water are read in turn, one a frame, each one cell wide and as long as the whole area: one of those near the camera,
-- one of all of them. Only a block where a line finds water that stands too high is read whole, and lowered.
-- In Studio any read takes about 1 ms on average, however short: now and then it has to wait. So few reads count,
-- not small ones. Beyond FAR the map has not streamed in.
local BLOCK, CELL, NEAR, FAR, AHEAD, SWIM = 64, 4, 576, 1152, 192, 300
local REST = 2 -- seconds before a block is lowered again
local TOP = { "LiquidOccupancy" }
local ALL = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
-- Where in its blocks a line runs. Open water shows at once, a strip along a shore after some rounds.
local PLACES = { 8, 0, 12, 4, 10, 2, 14, 6, 9, 1, 13, 5, 11, 3, 15, 7 }

local Sink = {}

local todo: { [Vector3]: boolean } = {} -- blocks with water to lower, by their corner
local done: { [Vector3]: number } = {}
local frame = 0
type Lines = { reach: number, x: number, round: number }
local near: Lines = { reach = NEAR, x = -NEAR, round = 1 }
local wide: Lines = { reach = FAR, x = -FAR, round = 1 }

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

-- Reads the next line, and notes the blocks with water that stands too high.
local function look(lines: Lines, middle: Vector3)
	local reach = lines.reach
	local left = middle.X + lines.x
	local x, z = left + PLACES[lines.round] * CELL, middle.Z - reach
	lines.x += BLOCK
	if lines.x > reach then
		lines.x, lines.round = -reach, lines.round % #PLACES + 1
	end
	local region =
		Region3.new(Vector3.new(x, -CELL, z), Vector3.new(x + CELL, 0, z + 2 * reach + BLOCK))
	local row = (workspace.Terrain :: any):ReadVoxelChannels(region, CELL, TOP).LiquidOccupancy[1][1]
	local across = (x + 2) * (x + 2)
	for k, w in row do
		if w > 0.02 then
			local there = z + k * CELL - 2
			if w > 0.82 or across + there * there >= SWIM * SWIM then
				todo[Vector3.new(left, 0, there // BLOCK * BLOCK)] = true
			end
		end
	end
end

-- Once a frame. most: how many blocks may be lowered now. light: for weak devices, a line every second frame.
function Sink.step(eye: CFrame, most: number, light: boolean?)
	local ahead = eye.LookVector * Vector3.new(1, 0, 1)
	local p = eye.Position + (if ahead.Magnitude > 0.1 then ahead.Unit else ahead) * AHEAD
	local middle = Vector3.new(p.X // BLOCK, 0, p.Z // BLOCK) * BLOCK
	frame += 1
	local turn = if light then frame / 2 else frame
	if turn % 2 == 0 then
		look(near, middle)
	elseif turn % 2 == 1 then
		look(wide, middle)
	end
	local now = os.clock()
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
