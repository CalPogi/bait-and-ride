--!strict
-- Client-side mirror of what the server tells us, plus signals for the UI.
-- The server is the source of truth; this only stores the latest snapshot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local function signal()
	return Instance.new("BindableEvent")
end

local profileChanged = signal()
local phaseChanged = signal()
local caught = signal()
local ramp = signal()
local notice = signal()
local drawResult = signal()

local State = {
	profile = nil :: Types.PlayerProfile?,
	phase = "Idle" :: Types.FishingPhase,
	phaseData = {} :: { [string]: any },
	phaseStartedAt = 0,

	ProfileChanged = profileChanged.Event, -- (profile)
	PhaseChanged = phaseChanged.Event, -- (phase, data)
	Caught = caught.Event, -- (item, value, isNew, isBest)
	Ramp = ramp.Event, -- (amount, combo)
	Notice = notice.Event, -- (text)
	DrawResult = drawResult.Event, -- (bannerId, results)
}

local listening = false

-- Hook up to the server once; safe to call from several controllers.
function State.listen()
	if listening then
		return
	end
	listening = true
	Remotes.get(Remotes.Profile).OnClientEvent:Connect(function(p)
		State.profile = p
		profileChanged:Fire(p)
	end)
	Remotes.get(Remotes.FishingState).OnClientEvent:Connect(function(phase, data)
		State.phase = phase
		State.phaseData = data or {}
		State.phaseStartedAt = os.clock()
		phaseChanged:Fire(phase, State.phaseData)
	end)
	Remotes.get(Remotes.Caught).OnClientEvent:Connect(function(item, value, isNew, isBest)
		caught:Fire(item, value, isNew, isBest)
	end)
	Remotes.get(Remotes.RampCoins).OnClientEvent:Connect(function(amount, combo)
		ramp:Fire(amount, combo)
	end)
	Remotes.get(Remotes.DrawResult).OnClientEvent:Connect(function(bannerId, results)
		drawResult:Fire(bannerId, results)
	end)
	Remotes.get(Remotes.Notice).OnClientEvent:Connect(function(text)
		notice:Fire(text)
	end)
end

return State
