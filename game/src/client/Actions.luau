--!strict
-- Player actions shared by the Cast button, the mouse/touch on the world and the keyboard.
-- One press/release pair drives the whole loop: charge → release → (hook on bite).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)

local Actions = {}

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
	return math.clamp((os.clock() - chargeStart) / Config.CAST_CHARGE_TIME, 0, 1)
end

function Actions.isCharging(): boolean
	return charging
end

function Actions.press()
	local phase = State.phase
	-- A cast starts only at the throwing line (the server checks this too).
	if phase == "Idle" and not charging and CastZone.playerNear(Players.LocalPlayer :: Player) then
		charging = true
		chargeStart = os.clock()
		send(Remotes.CastStart)
	elseif phase == "Bite" then
		send(Remotes.Hook)
	end
end

function Actions.release()
	if charging then
		send(Remotes.CastRelease, Actions.power())
		charging = false
	end
end

function Actions.reel()
	charging = false
	send(Remotes.Reel)
end

function Actions.ramp()
	if State.phase == "Towing" then
		send(Remotes.RampHit)
	end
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
