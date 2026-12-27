-- Moves the fish of freshly inserted models (workspace[IMPORT], any depth) into ReplicatedStorage.FishModels,
-- one skinned MeshPart per species id, replacing old ones. Run in Edit mode, with Rojo's FishRigs in place.
-- Returns one line per fish; a line that starts with BAD came in broken (bones lost, scaled or turned).
local IMPORT: string = "FishImport"

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local rigs = ReplicatedStorage.Shared.Data.FishRigs

-- fish axes (x forward, y left, z up) to Roblox axes
local function place(v: { number }): Vector3
	return Vector3.new(-v[2], v[3], -v[1])
end

local stock = ReplicatedStorage:FindFirstChild("FishModels") or Instance.new("Folder")
stock.Name = "FishModels"
stock.Parent = ReplicatedStorage

-- the id is the mesh's own name, or else the name of a model around it (BaitRideFish_<id>)
local function idOf(part: Instance): string?
	local at: Instance? = part
	while at and at ~= workspace do
		local id = string.gsub(at.Name, "^BaitRideFish_", "")
		if rigs:FindFirstChild(id) then
			return id
		end
		at = at.Parent
	end
	return nil
end

-- Bones that Roblox left out of a mesh, known and too weak to be missed. FishPose skips them.
local LOST: { [string]: { [string]: true } } = { clownfish = { JawYF = true, JawYB = true } }

local lines = {}
local bad = 0
local unknown = {}
local seen: { [string]: boolean } = {}
local import = workspace[IMPORT]
for _, part in import:GetDescendants() do
	if not part:IsA("MeshPart") then
		continue
	end
	local id = idOf(part)
	if not id or seen[id] then
		table.insert(unknown, part:GetFullName())
		continue
	end
	seen[id] = true

	local rig = (require :: any)(rigs[id])
	local low, high = place(rig.box[1]), place(rig.box[2])
	local size = (high - low):Abs()
	local middle = (low + high) / 2

	-- Bones may hang beside the mesh in the model: bring the root along.
	local model = part.Parent :: Instance
	if not part:FindFirstChildWhichIsA("Bone", true) then
		local root = model:FindFirstChildWhichIsA("Bone", true)
		if root then
			root.Parent = part
		end
	end

	local bones: { [string]: Bone } = {}
	local count = 0
	for _, bone in part:GetDescendants() do
		if bone:IsA("Bone") then
			bones[bone.Name] = bone
			count += 1
		end
	end
	-- An upload comes in facing the other way round. FishPose finds that turn by itself, so both are fine.
	local missing, lost = {}, 0
	local off, turned, facing = math.huge, 0, 0
	for _, half in { 0, 180 } do
		local seat = CFrame.Angles(0, math.rad(half), 0)
		local far, twist = 0, 0
		for _, bone in rig.bones do
			local found = bones[bone.name]
			if found then
				local at = part.CFrame:ToObjectSpace(found.WorldCFrame)
				far = math.max(far, (at.Position - seat * (place(bone.pivot) - middle)).Magnitude)
				local _, angle = (seat:Inverse() * at.Rotation):ToAxisAngle()
				twist = math.max(twist, math.abs(math.deg(angle)))
			end
		end
		if far < off then
			off, turned, facing = far, twist, half
		end
	end
	for _, bone in rig.bones do
		if bones[bone.name] then
			continue
		elseif LOST[id] and LOST[id][bone.name] then
			lost += 1
		else
			table.insert(missing, bone.name)
		end
	end

	local textured = part.TextureID ~= "" or part:FindFirstChildWhichIsA("SurfaceAppearance") ~= nil
	local gap = (part.Size - size):Abs()
	local long = math.max(size.X, size.Y, size.Z)
	local ok = #missing == 0
		and textured
		and math.max(gap.X, gap.Y, gap.Z) < 0.03 * long
		and off < 0.03 * long
		and turned < 1
	if not ok then
		bad += 1
	end
	table.insert(
		lines,
		string.format(
			"%s %s: bones %d of %d (+Root)%s, size %.2f %.2f %.2f, box %.2f %.2f %.2f, bones off %.3f, twisted %.1f, facing %d%s%s",
			if ok then "ok " else "BAD",
			id,
			count,
			#rig.bones,
			if #missing > 0 then " missing " .. table.concat(missing, " ") else "",
			part.Size.X,
			part.Size.Y,
			part.Size.Z,
			size.X,
			size.Y,
			size.Z,
			off,
			turned,
			facing,
			if lost > 0 then `, {lost} known lost` else "",
			if textured then "" else ", NO TEXTURE"
		)
	)

	local old = stock:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	part.Name = id
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.CollisionFidelity = Enum.CollisionFidelity.Box
	part.DoubleSided = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	part.CFrame = CFrame.new()
	part.Parent = stock
	task.wait()
end
-- Anything not understood stays in the import folder to be looked at.
if #unknown == 0 then
	import:Destroy()
end
table.sort(lines)
local report = table.concat(lines, "\n")
print(report)
return {
	moved = #lines,
	bad = bad,
	unknown = unknown,
	total = #stock:GetChildren(),
	report = report,
}
