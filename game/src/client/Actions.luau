--!strict
-- Player actions shared by the Cast button, the mouse/touch on the world and the keyboard.
-- One press/release pair drives the whole loop: charge → release → (hook on bite).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Catch = require(ReplicatedStorage.Shared.Catch)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Router = require(script.Parent.Ui.Router)

local began, threw, hooked =
	Instance.new("BindableEvent"), Instance.new("BindableEvent"), Instance.new("BindableEvent")

local Actions = {
	Charging = began.Event, -- the player started to hold
	Threw = threw.Event, -- (power) and let go
	Hooked = hooked.Event, -- pressed on the bite
}

local charging = false
local chargeStart = 0

local function send(name: string, ...: any)
	Remotes.get(name):FireServer(...)
end
Actions.send = send

-- 0..1 while the player holds, for the power meter.
function Actions.power(): number
	if not charging then
		return 0
	end
	return Catch.power(os.clock() - chargeStart)
end

function Actions.press()
	local phase = State.phase
	-- A cast starts only at the throwing line (the server checks this too).
	if
		phase == "Idle"
		and not State.showing
		and not Router.isOpen() -- the fish card stayed on top of the whole next catch
		and not charging
		and CastZone.playerNear(Players.LocalPlayer :: Player)
	then
		charging = true
		chargeStart = os.clock()
		send(Remotes.CastStart)
		began:Fire()
	elseif phase == "Bite" then
		send(Remotes.Hook)
		hooked:Fire()
	end
end

function Actions.release()
	if charging then
		local power = Actions.power()
		charging = false
		send(Remotes.CastRelease, power)
		threw:Fire(power)
	end
end

function Actions.reel()
	charging = false
	send(Remotes.Reel)
end

-- If the server ends the charge on its own (timeout, full Bag), stop charging here too.
State.PhaseChanged:Connect(function(phase)
	if phase ~= "Charging" and phase ~= "Idle" then
		charging = false
	end
end)
State.Notice:Connect(function()
	if State.phase == "Idle" then
		charging = false
	end
end)

return Actions
