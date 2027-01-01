--!strict
-- Where a player may cast: standing on or right next to a part tagged "CastZone" (the throwing line
-- along the water's edge). Used by the server to accept CastStart and by the HUD to show the Cast
-- button. To add a throwing line in Studio: a thin invisible, non-colliding part along the edge,
-- tagged CastZone. With an integer attribute "Index" it is an island's own line: only the player who
-- claimed that plot (player attribute "Plot", set by the server) casts there. Without one it is for all.
-- ponytail: a place with no CastZone parts lets the player cast anywhere (so an unbuilt map stays
-- playable); tag the edge parts to turn the rule on.

local CollectionService = game:GetService("CollectionService")

local CastZone = {}

CastZone.TAG = "CastZone"
-- How far outside a zone part (studs, measured flat) still counts as at the line (6 let players cast from
-- dock corners, facing other docks); the server allows a
-- little more for lag.
CastZone.MARGIN = 3
CastZone.SERVER_SLACK = 4

-- Flat distance from pos to the part's box (0 inside it); the part's height is ignored.
local function flatDistance(part: BasePart, pos: Vector3): number
	local p = part.CFrame:PointToObjectSpace(pos)
	local hx, hz = part.Size.X / 2, part.Size.Z / 2
	local dx = math.max(math.abs(p.X) - hx, 0)
	local dz = math.max(math.abs(p.Z) - hz, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- Whether this line is one the player may use: a shared one, or their own island's.
function CastZone.allows(player: Player, zone: Instance): boolean
	local index = zone:GetAttribute("Index")
	return index == nil or index == player:GetAttribute("Plot")
end

-- true when pos is within margin studs of a zone the player may use (or the place has no zones at all).
function CastZone.near(player: Player, pos: Vector3, margin: number?): boolean
	local parts = CollectionService:GetTagged(CastZone.TAG)
	if #parts == 0 then
		return true
	end
	local m = margin or CastZone.MARGIN
	for _, part in parts do
		if
			part:IsA("BasePart")
			and CastZone.allows(player, part)
			and flatDistance(part, pos) <= m
		then
			return true
		end
	end
	return false
end

-- The player's character root, if it is in the world.
function CastZone.playerNear(player: Player, margin: number?): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return CastZone.near(player, root.Position, margin)
end

return CastZone
