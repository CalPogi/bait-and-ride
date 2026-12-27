-- Makes ReplicatedStorage.RideKit in Studio (Edit mode): the ramp, buoy and obstacles of the ride, put
-- together from ServerStorage.MapKit at their own size, with outlines. client/Ride/Course clones them.
-- tools/forge/make-ride-kit.py fills in the DATA line. Nothing is uploaded; run it again after a map rebuild
-- that changed one of these pieces.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local DATA: any = nil --DATA--
local kit = ServerStorage.MapKit
local old = ReplicatedStorage:FindFirstChild("RideKit")
if old then
	old:Destroy()
end
local out = Instance.new("Folder")
out.Name = "RideKit"
local half, missing = CFrame.Angles(0, math.pi, 0), {}
local function vec(t): Vector3
	return Vector3.new(t[1], t[2], t[3])
end
for name, info in DATA.pieces do
	local model = Instance.new("Model")
	model.Name = name
	for k, mesh in info.meshes do
		local function add(source: string, m: any, called: string): MeshPart?
			local src = kit:FindFirstChild(source)
			if not src then
				table.insert(missing, source)
				return nil
			end
			local p = src:Clone() :: MeshPart
			p.Name = called
			p.Size = vec(m.size)
			p.CFrame = CFrame.new(vec(m.center)) * half -- the importer turned every mesh half a turn
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow =
				true, false, false, false, false
			p.Parent = model
			return p
		end
		local p = add(`{name}_{k}`, mesh, k)
		if p and k == "L" then
			p.TextureID = ""
			p.Color, p.Material = Color3.fromHex("#ffd23a"), Enum.Material.Neon
		elseif p then
			p.TextureID = "rbxassetid://" .. DATA.sheets[k]
			p.Material = if k == "N" then Enum.Material.Fabric else p.Material
		end
		if info.ink[k] then
			local q = add(`{name}_{k}i`, info.ink[k], "Outline")
			if q then
				q.Color = Color3.fromHex(info.ink[k].color)
			end
		end
	end
	model.WorldPivot = CFrame.identity
	model.Parent = out
end
out.Parent = ReplicatedStorage
return HttpService:JSONEncode({ pieces = #out:GetChildren(), missing = missing })
