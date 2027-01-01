--!strict
-- Draws the interact prompts (Style = Custom, made by Controllers/WorldPrompts) as a cream card that
-- matches the speech bubble: a key cap, who or what it is, and what the key does. The card is also a
-- button, so touch players tap it.

local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Floating = require(script.Parent.Parent.Ui.Floating)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)

local KEY = 46 -- key cap size in design px

local PromptBubbles = {}

-- The card carries the keeper's name, so the name over their head steps aside meanwhile.
local function nameTag(prompt: ProximityPrompt, shown: boolean)
	local model = prompt:FindFirstAncestorOfClass("Model")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = if shown
			then Enum.HumanoidDisplayDistanceType.Viewer
			else Enum.HumanoidDisplayDistanceType.None
	end
end

local function keyCap(prompt: ProximityPrompt, parent: Instance)
	local cap = Kit.make("Frame", {
		BackgroundColor3 = Theme.PAPER2,
		BackgroundTransparency = Theme.GLASS2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(KEY, KEY),
		LayoutOrder = 1,
		Parent = parent,
	}, { Kit.corner(12), Kit.stroke(3) })
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Gamepad then
		Kit.make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode),
			Size = UDim2.fromOffset(KEY, KEY),
			Parent = cap,
		})
		return
	end
	local touch = input == Enum.PreferredInput.Touch
	Kit.text(
		if touch then "Tap" else UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode),
		if touch then 20 else 26,
		{
			Font = Theme.DISPLAY,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(KEY, KEY),
			Parent = cap,
		}
	)
	if touch then
		Kit.pad(10, 0).Parent = cap
	end
end

local function show(prompt: ProximityPrompt)
	local at = prompt.Parent
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom or not at or not at:IsA("BasePart") then
		return
	end
	local head = at.Parent and at.Parent:FindFirstChild("Head")
	local anchor = if head and head:IsA("BasePart") then head else at
	local float = Floating.new("PromptBubble")
	local card = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.PAPER,
		BackgroundTransparency = Theme.GLASS,
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = float.Holder,
	}, {
		Kit.corner(20),
		Kit.stroke(3),
		Kit.pad(14, 10),
		Kit.list(Enum.FillDirection.Horizontal, 12),
	})
	keyCap(prompt, card)
	local words = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 2,
		Parent = card,
	}, { Kit.list(Enum.FillDirection.Vertical, 0) })
	if prompt.ObjectText ~= "" then
		Kit.text(
			prompt.ObjectText,
			18,
			{ TextColor3 = Theme.NAME, Font = Theme.DISPLAY, LayoutOrder = 1, Parent = words }
		)
	end
	Kit.text(prompt.ActionText, 22, { Font = Theme.DISPLAY, LayoutOrder = 2, Parent = words })
	Kit.halo(card)

	card.MouseButton1Down:Connect(function()
		prompt:InputHoldBegin()
	end)
	card.MouseButton1Up:Connect(function()
		prompt:InputHoldEnd()
	end)
	nameTag(prompt, false)
	local function place()
		float.place(anchor.Position + Vector3.new(0, 1.6, 0))
	end
	place()
	Kit.pop(card)
	local follow = RunService.RenderStepped:Connect(place)
	prompt.PromptHidden:Once(function()
		follow:Disconnect()
		float.Gui:Destroy()
		-- a talk switches the prompts off (Controllers/Dialogue) and its bubble carries the name until it ends
		if not ProximityPromptService.Enabled then
			ProximityPromptService:GetPropertyChangedSignal("Enabled"):Wait()
		end
		nameTag(prompt, true)
	end)
end

function PromptBubbles.start()
	ProximityPromptService.PromptShown:Connect(show)
end

return PromptBubbles
