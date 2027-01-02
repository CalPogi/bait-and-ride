--!strict
-- What a player's settings may hold, for both sides: the server checks every change and every save
-- with it, and the Settings page can never put the client in a state the server would refuse.
-- No Roblox calls in here, so it runs in the offline tests too.

local Types = require(script.Parent.Types)

type Settings = Types.Settings

local SettingsRules = {}

-- Sliders (0 to 1) and switches, by name.
SettingsRules.SLIDERS = table.freeze({ "music", "sounds" })
SettingsRules.SWITCHES = table.freeze({ "lowGraphics", "shake" })
SettingsRules.NAMES = table.freeze({ "music", "sounds", "lowGraphics", "shake" })

-- Slider values are kept in steps of 5%, as the page shows them: 20 steps. Divided, not multiplied,
-- so 0.3 stays exactly the 0.3 the page sends and the same value compares equal.
local STEPS = 20

function SettingsRules.defaults(): Settings
	return { music = 1, sounds = 1, lowGraphics = false, shake = true }
end

-- The value to keep for one setting, or nil when the name or the value is not allowed.
function SettingsRules.check(name: unknown, value: unknown): (string?, (number | boolean)?)
	if typeof(name) ~= "string" then
		return nil, nil
	end
	if table.find(SettingsRules.SLIDERS, name) then
		if typeof(value) ~= "number" or value ~= value then
			return nil, nil -- NaN fails value == value
		end
		local v = math.clamp(value :: number, 0, 1)
		return name, math.round(v * STEPS) / STEPS
	elseif table.find(SettingsRules.SWITCHES, name) then
		if typeof(value) ~= "boolean" then
			return nil, nil
		end
		return name, value
	end
	return nil, nil
end

-- A whole settings table from a save, made safe: each known name keeps a value that passes check,
-- anything missing or broken gets its default, and unknown names are dropped.
function SettingsRules.clean(raw: unknown): Settings
	local out = SettingsRules.defaults() :: any
	if typeof(raw) ~= "table" then
		return out
	end
	for _, name in SettingsRules.NAMES do
		local ok, value = SettingsRules.check(name, (raw :: any)[name])
		if ok then
			out[name] = value
		end
	end
	return out
end

return table.freeze(SettingsRules)
