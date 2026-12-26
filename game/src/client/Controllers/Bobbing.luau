--!strict
-- Boats and buoys ride the terrain water: every model tagged "Bob" (set by the map build) rises,
-- falls and rocks a little around where it was placed. Client only, so it costs the server nothing.
-- Only those near the camera move: driving all 94 every frame was the client's biggest script cost.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local RANGE = 220 -- studs from the camera; past this the motion is too small to see

local Bobbing = {}

type Entry = { base: CFrame, phase: number, lift: number }
local live: { [Model]: Entry } = {}

local function add(inst: Instance)
	if inst:IsA("Model") and not live[inst] then
		-- buoys are small and bounce more; boats are heavy and move slowly
		local lift = if inst.Name == "Buoy" then 0.35 else 0.2
		live[inst] = { base = inst:GetPivot(), phase = math.random() * math.pi * 2, lift = lift }
	end
end

function Bobbing.start()
	for _, m in CollectionService:GetTagged("Bob") do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal("Bob"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Bob"):Connect(function(inst)
		live[inst :: Model] = nil
	end)
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local t = os.clock()
		for m, e in live do
			if (e.base.Position - eye).Magnitude > RANGE then
				continue
			end
			local w = t * 1.3 + e.phase
			m:PivotTo(
				e.base
					* CFrame.new(0, math.sin(w) * e.lift, 0)
					* CFrame.Angles(math.sin(w * 0.8) * 0.025, 0, math.cos(w * 0.7) * 0.035)
			)
		end
	end)
end

return Bobbing
