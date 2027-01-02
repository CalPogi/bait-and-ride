--!strict
-- The player's settings (Screens/Settings): heard and seen at once here, kept in the save by the server.
-- What a page may call:
-- * Settings.now: the values in force (read only; change them with set).
-- * Settings.get(name): one value.
-- * Settings.set(name, value, keep): takes effect at once; keep = false while a slider is still being
--   dragged, so that only where it ends is sent and saved. A name or value the server would refuse
--   (shared/SettingsRules) changes nothing and returns false.
-- * Settings.Changed: fires (name, value) after each change, also for each setting from the save.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SettingsRules = require(ReplicatedStorage.Shared.SettingsRules)

local Audio = require(script.Parent.Parent.Audio)
local LowGraphics = require(script.Parent.Parent.LowGraphics)
local Smooth = require(script.Parent.Smooth)
local Show = require(script.Parent.Parent.Ride.Show)
local State = require(script.Parent.Parent.State)

local changed = Instance.new("BindableEvent")

local Settings = {
	now = SettingsRules.defaults(),
	Changed = changed.Event, -- (name, value)
}

local function apply()
	local now = Settings.now
	Audio.setVolume("Music", now.music)
	Audio.setVolume("Ambience", now.sounds)
	Audio.setVolume("Effects", now.sounds)
	Smooth.low = now.lowGraphics
	LowGraphics.set(now.lowGraphics)
	Show.steady = not now.shake
end

function Settings.get(name: string): (number | boolean)?
	return (Settings.now :: any)[name]
end

function Settings.set(name: string, value: number | boolean, keep: boolean): boolean
	local ok, clean = SettingsRules.check(name, value)
	if not ok or clean == nil then
		warn(`[Settings] {name} can't be {value}`)
		return false
	end
	(Settings.now :: any)[ok] = clean
	apply()
	changed:Fire(ok, clean)
	if keep then
		Remotes.get(Remotes.Setting):FireServer(ok, clean)
	end
	return true
end

local function fromSave(p: Types.PlayerProfile)
	Settings.now = SettingsRules.clean(p.settings)
	apply()
	for _, name in SettingsRules.NAMES do
		changed:Fire(name, (Settings.now :: any)[name])
	end
end

function Settings.start()
	apply() -- the defaults, until the save comes
	-- Only the first profile counts: from then on this side knows best. It may have come already,
	-- before this controller started.
	if State.profile then
		fromSave(State.profile)
		return
	end
	local conn: RBXScriptConnection
	conn = State.ProfileChanged:Connect(function(p: Types.PlayerProfile)
		conn:Disconnect()
		fromSave(p)
	end)
end

return Settings
