--!strict
-- The ramps and lane buoys (workspace.Map.Lanes) belong to the ride: they fade in when a hooked fish
-- starts to pull the player and fade out when the ride ends, so the sea is open the rest of the time.
-- Local to each player: one player's ride does not show the lanes to the others.

local TweenService = game:GetService("TweenService")

local State = require(script.Parent.Parent.State)

local FADE = TweenInfo.new(0.5)

local SeaLanes = {}

type Look = { transparency: number, collide: boolean }
local parts: { [BasePart]: Look } = {}
local lights: { [Light]: boolean } = {}
local shown = false

local function apply(inst: Instance, fade: boolean)
	if inst:IsA("BasePart") then
		local look = parts[inst]
		local goal = if shown then look.transparency else 1
		inst.CanCollide = shown and look.collide -- nobody bumps into a ramp they cannot see
		if fade then
			TweenService:Create(inst, FADE, { Transparency = goal }):Play()
		else
			inst.Transparency = goal
		end
	elseif inst:IsA("Light") then
		inst.Enabled = shown and lights[inst]
	end
end

local function add(inst: Instance)
	if inst:IsA("BasePart") and not parts[inst] then
		parts[inst] = { transparency = inst.Transparency, collide = inst.CanCollide }
	elseif inst:IsA("Light") and lights[inst] == nil then
		lights[inst] = inst.Enabled
	else
		return
	end
	apply(inst, false)
end

function SeaLanes.start()
	local lanes = workspace:WaitForChild("Map"):WaitForChild("Lanes")
	-- pieces come and go with streaming
	lanes.DescendantAdded:Connect(add)
	lanes.DescendantRemoving:Connect(function(inst)
		parts[inst :: any] = nil
		lights[inst :: any] = nil
	end)
	for _, inst in lanes:GetDescendants() do
		add(inst)
	end
	State.PhaseChanged:Connect(function(phase)
		local riding = phase == "Towing"
		if riding == shown then
			return
		end
		shown = riding
		for part in parts do
			apply(part, true)
		end
		for light in lights do
			apply(light, true)
		end
	end)
end

return SeaLanes
