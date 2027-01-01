--!strict
-- The player's settings (Screens/Settings): heard and seen at once here, kept in the save by the server.

local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

local Audio = require(script.Parent.Parent.Audio)
local Smooth = require(script.Parent.Smooth)
local Show = require(script.Parent.Parent.Ride.Show)
local State = require(script.Parent.Parent.State)

local Settings = {
	now = { music = 1, sounds = 1, lowGraphics = false, shake = true } :: Types.Settings,
}

local function apply()
	local now = Settings.now
	Audio.setVolume("Music", now.music)
	Audio.setVolume("Ambience", now.sounds)
	Audio.setVolume("Effects", now.sounds)
	Smooth.low = now.lowGraphics
	Show.steady = not now.shake
end

-- keep: false while a slider is still being dragged, so that only where it ends is saved.
function Settings.set(name: string, value: number | boolean, keep: boolean)
	(Settings.now :: any)[name] = value
	apply()
	if keep then
		Remotes.get(Remotes.Setting):FireServer(name, value)
	end
end

function Settings.start()
	local conn: RBXScriptConnection
	-- only the first profile: from then on this side knows best
	conn = State.ProfileChanged:Connect(function(p: Types.PlayerProfile)
		conn:Disconnect()
		Settings.now = table.clone(p.settings)
		apply()
	end)
end

return Settings
