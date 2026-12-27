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
local notice = signal()
local drawResult = signal()
local showChanged = signal()
local landed = signal()

local State = {
	profile = nil :: Types.PlayerProfile?,
	phase = "Idle" :: Types.FishingPhase,
	phaseData = {} :: { [string]: any },
	phaseStartedAt = 0,
	-- true from the throw until the player stands on the dock again: the cast, the ride and the catch fill
	-- the screen (Controllers/Ride), so the HUD and everything you can walk up to step aside.
	showing = false,

	ProfileChanged = profileChanged.Event, -- (profile)
	PhaseChanged = phaseChanged.Event, -- (phase, data)
	Caught = caught.Event, -- (item, value, isNew, isBest), the moment the server says so
	Landed = landed.Event, -- the same, once the player has seen the catch: show cards on this one
	ShowChanged = showChanged.Event, -- (showing)
	Notice = notice.Event, -- (text)
	DrawResult = drawResult.Event, -- (bannerId, results)
}

local listening = false

function State.setShowing(on: boolean)
	if State.showing ~= on then
		State.showing = on
		showChanged:Fire(on)
	end
end
function State.land(item: any, value: number, isNew: boolean, isBest: boolean)
	landed:Fire(item, value, isNew, isBest)
end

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
	Remotes.get(Remotes.DrawResult).OnClientEvent:Connect(function(bannerId, results)
		drawResult:Fire(bannerId, results)
	end)
	Remotes.get(Remotes.Notice).OnClientEvent:Connect(function(text)
		notice:Fire(text)
	end)
end

return State
