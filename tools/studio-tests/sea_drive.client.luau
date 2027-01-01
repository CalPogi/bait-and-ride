-- Shows the game's own sea modules in an empty place (built by tools/sea/test-place.py). Not in the game.
-- Workspace attributes: View = "dock", "swap" (the same with the ride's sheet, its wave 6 s away to the left), "back" (far out, the wave dies and the calm sea takes over),
-- "out", "up", "ride", "film" (calm, the wave grows, a cut to the ride from second 4 on); Hold = seconds into the ride to stand still at (nil plays).
-- Results: SeaCalm and SeaReady (seconds until the calm sea shows, until the wave is there too), SeaError, SeaMs (script time a frame of the sea).
local RunService, ReplicatedStorage, Workspace =
	game:GetService("RunService"), game:GetService("ReplicatedStorage"), game:GetService("Workspace")
local Sea, SeaShape = require(script.Parent:WaitForChild("Sea")), require(ReplicatedStorage.Shared.SeaShape)
local function part(size, cf, color, material)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, color, material or Enum.Material.SmoothPlastic
	p.Parent = Workspace
	return p
end
-- a few cartoon-coloured things, to see how the light treats them
part(Vector3.new(70, 10, 70), CFrame.new(0, -3.6, -190), Color3.fromHex("f0d9a0"), Enum.Material.Sand)
for i = 0, 8 do
	part(Vector3.new(14, 0.8, 4.4), CFrame.new(0, 3.2, -222 - i * 4.6), Color3.fromHex("a9652f"), Enum.Material.Wood)
end
part(Vector3.new(4, 16, 4), CFrame.new(-20, 9, -190), Color3.fromHex("8a5a30"))
part(Vector3.new(18, 6, 18), CFrame.new(-20, 19, -190), Color3.fromHex("4fb84a"))
part(Vector3.new(6, 5, 6), CFrame.new(18, 3, -200), Color3.fromHex("f0392f"))
part(Vector3.new(6, 5, 6), CFrame.new(26, 3, -206), Color3.fromHex("fffaf0"))
local rider, board =
	part(Vector3.new(2, 5, 1.4), CFrame.new(), Color3.fromRGB(38, 104, 214)),
	part(Vector3.new(2.3, 0.4, 6.4), CFrame.new(), Color3.fromRGB(16, 20, 29))
local first = os.clock()
local ok, why = pcall(Sea.start)
if not ok then
	warn("[sea test]", why)
	Workspace:SetAttribute("SeaError", tostring(why))
	return
end
Workspace:SetAttribute("SeaCalm", os.clock() - first)
while not Sea.ready do
	task.wait()
end
Workspace:SetAttribute("SeaReady", os.clock() - first) -- seconds
local cam = Workspace.CurrentCamera
local function smooth(a, b, x)
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
-- a made-up ride: in from the dock's side, up and down the wall, 5 s in the tube, out again
local function at(T, t0)
	local r = 315 + 78 * T
	local pull = 36 * smooth(7, 8.5, T) * (1 - smooth(13.5, 15, T))
	-- on the open wall from foot to lip; in the tube around the middle, where the wall stands upright at
	-- about 0.6 (SeaShape.toK)
	local deep = pull / 36
	local s = (0.45 + 0.3 * math.sin(T * 1.3)) * (1 - deep) + (0.45 + 0.15 * math.sin(T * 1.3)) * deep
	local w = {
		z = SeaShape.breakAt(-r, pull, T - 1.5),
		t = t0 + T,
		lock = t0 + 1.5,
		size = smooth(-1, 0.3, T) * (1 - smooth(18, 20, T)),
		rider = -r,
		tube = smooth(12, 30, pull),
		low = 0.2 + 0.04 * math.sin(T),
		high = 0.72 + 0.04 * math.sin(T),
	}
	local x, y, z, nx, ny, nz = SeaShape.face(w, -r - w.z, s)
	return w, Vector3.new(x, y, z), Vector3.new(nx, ny, nz), s
end
local clock, began, was, slow = 0, Sea.now(), nil, 0
RunService:BindToRenderStep("Drive", Enum.RenderPriority.Camera.Value + 1, function(dt)
	cam.CameraType = Enum.CameraType.Scriptable
	local view = Workspace:GetAttribute("View") or "dock"
	if view ~= was then
		was, clock, began = view, 0, Sea.now()
	end
	local hold = Workspace:GetAttribute("Hold")
	clock = (clock + dt) % 20
	local lane = Sea.lane()
	local T = hold or clock
	if view == "film" then
		if clock < 4.4 then
			view = if clock < 1 then "dock" else "swap"
		else
			view = "ride"
		end
		T = if view == "ride" then clock - 0.4 else clock - 1
		began = Sea.now() - T
	end
	if view == "ride" then
		if hold or clock < dt * 1.5 then
			began = Sea.now() - T
		end
		local w, p, n = at(T, began)
		Sea.ride(w)
		local cf = CFrame.fromMatrix(p + n * 0.3, n:Cross(Vector3.zAxis).Unit, n) -- y along the normal
		board.CFrame, rider.CFrame = lane * cf, lane * cf * CFrame.new(0, 2.8, 0)
		-- the camera stands off the wall, 24 studs behind: above the rider it would be inside the water in the tube
		local _, _, _, s = at(math.max(0, T - 0.25), began)
		local ex, ey, ez, mx, my = SeaShape.face(w, p.Z + 24 - w.z, s)
		local e = Vector3.new(ex + mx * 11, ey + my * 11 + 1, ez)
		cam.FieldOfView = 66
		cam.CFrame = lane * CFrame.lookAt(e, p + n * 3 + Vector3.new(0, 1, -14))
		local trail = {}
		for i = 0, 20 do
			local u = T - i * 0.08
			if u < 0 then
				break
			end
			local _, old, _, su = at(u, began)
			-- the trail stays where the board passed along the crest, on today's water
			local ax, ay, az, kx, ky, kz = SeaShape.face(w, old.Z - w.z, su)
			local a, m = Vector3.new(ax, ay, az), Vector3.new(kx, ky, kz)
			table.insert(
				trail,
				{
					at = a,
					side = Vector3.zAxis:Cross(m).Unit,
					up = m,
					wide = 1.1 + 3.4 * (i / 20) ^ 0.7,
					age = i / 20,
					far = 78 * u % 2600,
				}
			)
		end
		Sea.wake(lane, trail)
	else
		if hold then
			began = Sea.now() - hold
		end
		Sea.ride(
			if view == "swap"
				then { z = -900, t = Sea.now(), lock = began + 3.4, size = smooth(0, 2.6, T) }
				elseif view == "back" and T < 1.6 then {
					z = -1500,
					t = Sea.now(),
					lock = began - 15,
					size = 1 - smooth(0, 1.6, T),
				}
				else nil
		)
		cam.FieldOfView = 62
		cam.CFrame = lane
			* (
				({
					swap = CFrame.lookAt(Vector3.new(6, 11, -226), Vector3.new(0, 3, -330)),
					back = CFrame.lookAt(Vector3.new(40, 26, -1480), Vector3.new(0, 6, -1640)),
					dock = CFrame.lookAt(Vector3.new(6, 11, -226), Vector3.new(0, 3, -330)),
					out = CFrame.lookAt(Vector3.new(60, 22, -430), Vector3.new(-10, 4, -240)),
					up = CFrame.lookAt(Vector3.new(0, 160, -60), Vector3.new(0, 0, -420)),
				})[view] or CFrame.new(0, 20, -230)
			)
	end
end)
RunService:BindToRenderStep("DriveA", Enum.RenderPriority.Last.Value - 1, function()
	slow = os.clock()
end)
RunService:BindToRenderStep("DriveB", Enum.RenderPriority.Last.Value + 1, function()
	Workspace:SetAttribute("SeaMs", ((Workspace:GetAttribute("SeaMs") or 0) * 0.95 + (os.clock() - slow) * 50))
end)
