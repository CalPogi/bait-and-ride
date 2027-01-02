--!strict
-- What the Low graphics switch (Screens/Settings) turns off, for this player only, on top of what
-- Controllers/Smooth's last level already leaves out (outlines and tiny pieces in Detail, the light sea
-- in Water, fewer tank fish, fewer ride drops):
-- * shadows from the sun (Lighting.GlobalShadows) and from lamps (a light's Shadows);
-- * Lighting's heavy screen effects: bloom, sun rays, depth of field. The menus' blur and the colour
--   grade stay, since they are cheap and the pages rely on them;
-- * particles, fire, smoke and sparkles placed in the map (workspace.Map), such as the embers over
--   the fire pits. Beams and trails stay: the waterfall is drawn with one.
-- Everything goes back as it was when the switch is turned off. Pieces that stream in while it is on
-- are turned off as they come.

local Lighting = game:GetService("Lighting")

local LowGraphics = {
	on = false,
}

local EFFECTS = { "ParticleEmitter", "Fire", "Smoke", "Sparkles" }
local LIGHTS = { "PointLight", "SpotLight", "SurfaceLight" }
local SCREEN = { "BloomEffect", "SunRaysEffect", "DepthOfFieldEffect" }

-- What was turned off, by the property that was true before, so it can go back. Weak keys: a piece
-- that streams out and is destroyed is let go.
local before: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
local shadows: boolean? = nil
local watching: RBXScriptConnection? = nil

local function isAny(inst: Instance, classes: { string }): boolean
	for _, c in classes do
		if inst:IsA(c) then
			return true
		end
	end
	return false
end

-- The property this switch changes on one instance, or nil for one it leaves alone.
local function propertyOf(inst: Instance, inMap: boolean): string?
	if inMap and isAny(inst, EFFECTS) then
		return "Enabled"
	elseif isAny(inst, LIGHTS) then
		return "Shadows"
	elseif inst.Parent == Lighting and isAny(inst, SCREEN) then
		return "Enabled"
	end
	return nil
end

local function dim(inst: Instance, inMap: boolean)
	local prop = propertyOf(inst, inMap)
	if not prop or before[inst] ~= nil then
		return
	end
	if (inst :: any)[prop] == true then
		before[inst] = prop
		;(inst :: any)[prop] = false
	end
end

local function restore()
	for inst, prop in before do
		if inst.Parent then
			(inst :: any)[prop] = true
		end
	end
	table.clear(before)
end

local function turnOn()
	if shadows == nil then
		shadows = Lighting.GlobalShadows
	end
	Lighting.GlobalShadows = false
	for _, inst in Lighting:GetChildren() do
		dim(inst, false)
	end
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, inst in map:GetDescendants() do
			dim(inst, true)
		end
		watching = map.DescendantAdded:Connect(function(inst)
			dim(inst, true)
		end)
	end
end

local function turnOff()
	if watching then
		watching:Disconnect()
		watching = nil
	end
	restore()
	if shadows ~= nil then
		Lighting.GlobalShadows = shadows
		shadows = nil
	end
end

-- Called by Controllers/Settings whenever the switch is set, also on join.
function LowGraphics.set(on: boolean)
	if on == LowGraphics.on then
		return
	end
	LowGraphics.on = on
	if on then
		turnOn()
	else
		turnOff()
	end
end

return LowGraphics
