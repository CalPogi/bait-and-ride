--!strict
-- World stalls and boards that open a screen when you walk up to them.
-- In Studio, tag a part "OpensScreen" and give it attributes:
--   Screen = "Leaderboards" (or "Shop", "Surf", "Tank", "Daily", ...)
--   Label  = "View leaderboards" (optional prompt text)
-- e.g. the three leaderboards at the spawn plaza (board 2.4).

local CollectionService = game:GetService("CollectionService")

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
	prompt.Triggered:Connect(function()
		Router.open(screen)
	end)
	prompt.Parent = part
end

function WorldPrompts.start()
	for _, part in CollectionService:GetTagged("OpensScreen") do
		attach(part)
	end
	CollectionService:GetInstanceAddedSignal("OpensScreen"):Connect(attach)
end

return WorldPrompts
