-- Brings a map that is already built up to date with build.luau, without building it again: run in Studio in
-- Edit mode, then save. Safe to run twice. It writes on every dark outline how thick its line is
-- (attribute "Ink", for Controllers/Detail) and takes the shadow off the flat grass mats.
local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Edit mode only")

local written, lost, mats = 0, {}, 0
local function visit(parent: Instance)
	local before: BasePart? = nil
	for _, inst in parent:GetChildren() do -- build.luau puts each outline right behind its piece
		if inst:IsA("MeshPart") and inst.Name == "Outline" then
			local piece = before
			if piece and (piece.Position - inst.Position).Magnitude < 1 then
				local grown = (inst.Size - piece.Size) / 2
				inst:SetAttribute("Ink", math.max(grown.X, grown.Y, grown.Z))
				written += 1
			else
				table.insert(lost, inst:GetFullName())
			end
		elseif inst:IsA("MeshPart") then
			before = inst
			if string.find(inst.Name, "^Grass%d_") then
				inst.CastShadow = false
				mats += 1
			end
		end
		if #inst:GetChildren() > 0 then
			visit(inst)
		end
	end
end
visit(workspace.Map)
game:GetService("ChangeHistoryService"):SetWaypoint("Outline widths")
return { written = written, lost = lost, mats = mats }
