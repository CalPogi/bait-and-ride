--!strict
-- Stall keepers come alive: every model tagged "Keeper" (a Roblox R15 rig the map build puts inside each stall)
-- plays the standard Roblox idle on loop, and waves when you press its Talk prompt (Controllers/WorldPrompts).
-- Client only: the rigs are anchored and nothing about them needs the server.

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local IDLE = "rbxassetid://507766388" -- Roblox's own R15 idle
local WAVE = "rbxassetid://507770239" -- Roblox's own R15 wave emote

local Keepers = {}

local waves: { [Model]: AnimationTrack } = {}

local function animator(model: Model): Animator?
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then
		return nil
	end
	local a = hum:FindFirstChildOfClass("Animator")
	if not a then
		a = Instance.new("Animator")
		a.Parent = hum
	end
	return a
end

local function load(
	a: Animator,
	id: string,
	looped: boolean,
	priority: Enum.AnimationPriority
): AnimationTrack
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local track = a:LoadAnimation(anim)
	track.Looped = looped
	track.Priority = priority
	return track
end

local function add(inst: Instance)
	if not inst:IsA("Model") or waves[inst] then
		return
	end
	local a = animator(inst)
	if not a then
		return
	end
	-- the build gives the dynamic head a smile; set it again here in case the animator resets the face
	local face = inst:FindFirstChild("Head")
		and (inst :: any).Head:FindFirstChildOfClass("FaceControls")
	if face then
		face.LeftLipCornerPuller, face.RightLipCornerPuller = 0.9, 0.9
		face.LeftCheekRaiser, face.RightCheekRaiser = 0.5, 0.5
	end
	local idle = load(a, IDLE, true, Enum.AnimationPriority.Idle)
	idle:Play(0.2, 1, 0.9 + math.random() * 0.2) -- small speed spread so neighbours don't breathe in step
	waves[inst] = load(a, WAVE, false, Enum.AnimationPriority.Action)
end

function Keepers.start()
	for _, m in CollectionService:GetTagged("Keeper") do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal("Keeper"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Keeper"):Connect(function(inst)
		waves[inst :: Model] = nil
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name ~= "TalkPrompt" then
			return
		end
		local model = prompt:FindFirstAncestorOfClass("Model")
		local wave = model and waves[model]
		if wave and not wave.IsPlaying then
			wave:Play(0.15)
		end
	end)
end

return Keepers
