-- Moves the pieces of a freshly inserted library (workspace[IMPORT]) into ServerStorage.MapKit, ready
-- for build.luau. Fill IMPORT and COLLIDE ({ [piece] = "precise" | "hull" | "box" | "none" }) first.
local IMPORT: string = "KitImport"
local COLLIDE: { [string]: string } = {}

local ServerStorage = game:GetService("ServerStorage")
local FIDELITY = {
	precise = Enum.CollisionFidelity.PreciseConvexDecomposition,
	hull = Enum.CollisionFidelity.Hull,
	box = Enum.CollisionFidelity.Box,
	none = Enum.CollisionFidelity.Box,
}
local kit = ServerStorage:FindFirstChild("MapKit") or Instance.new("Folder")
kit.Name = "MapKit"
kit.Parent = ServerStorage

local import = workspace[IMPORT]
local moved = 0
local unknown = {}
for _, p in import:GetDescendants() do
	if not p:IsA("MeshPart") then
		continue
	end
	local outline = string.match(p.Name, "_%ui$") ~= nil -- tools/world/outline.py; never collides
	local collide = if outline then "none" else COLLIDE[p.Name]
	if not collide then
		table.insert(unknown, p.Name)
		continue
	end
	local old = kit:FindFirstChild(p.Name)
	if old then
		old:Destroy()
	end
	p.CollisionFidelity = FIDELITY[collide]
	p.DoubleSided = not outline -- an outline drawn from both sides hides its piece
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.new(1, 1, 1)
	p.Anchored = true
	p.CFrame = CFrame.new()
	p.Parent = kit
	moved += 1
	task.wait()
end
import:Destroy()
return { moved = moved, unknown = unknown, total = #kit:GetChildren() }
