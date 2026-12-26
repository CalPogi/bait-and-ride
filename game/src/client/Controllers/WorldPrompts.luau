--!strict
-- World stalls and boards that open a screen when you walk up to them.
-- In Studio, tag a part "OpensScreen" and give it attributes:
--   Screen = "Leaderboards" (or "Shop", "Surf", "Tank", "Daily", ...)
--   Label  = "View leaderboards" (optional prompt text)
-- e.g. the three leaderboards at the spawn plaza (board 2.4).
-- Stall keepers: a part tagged "Npc" with attribute Npc = key in shared/Data/Npcs gets a Talk prompt
-- that opens the floating speech bubble (Controllers/Dialogue).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)

local Dialogue = require(script.Parent.Dialogue)
local Router = require(script.Parent.Parent.Ui.Router)

local WorldPrompts = {}

local function attach(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("ScreenPrompt") then
		return
	end
	local screen = part:GetAttribute("Screen")
	if typeof(screen) ~= "string" then
		return
	end
	local label = part:GetAttribute("Label")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ScreenPrompt"
	prompt.ActionText = if typeof(label) == "string" then label else "Open"
	prompt.ObjectText = screen
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by Controllers/PromptBubbles
	prompt.Triggered:Connect(function()
		Router.open(screen)
	end)
	prompt.Parent = part
end

local function attachNpc(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("TalkPrompt") then
		return
	end
	local key = part:GetAttribute("Npc")
	local npc = if typeof(key) == "string" then Npcs[key] else nil
	if not npc then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = npc.name
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by Controllers/PromptBubbles
	prompt.Triggered:Connect(function()
		Dialogue.open(key :: string, part)
	end)
	prompt.Parent = part
end

function WorldPrompts.start()
	for _, part in CollectionService:GetTagged("OpensScreen") do
		attach(part)
	end
	CollectionService:GetInstanceAddedSignal("OpensScreen"):Connect(attach)
	for _, part in CollectionService:GetTagged("Npc") do
		attachNpc(part)
	end
	CollectionService:GetInstanceAddedSignal("Npc"):Connect(attachNpc)
end

return WorldPrompts
