--!strict
-- The loading screen, in ReplicatedFirst so that it is up before the rest of the game has arrived. That is
-- also why it brings its own numbers and picture ids (from Ui/Layers) and requires nothing.
--
-- Controllers/Preload downloads what the player sees first and writes how far it is, 0 to 1, into the
-- PlayerGui attribute "LoadShare". The bar never claims more than that. At 1 the screen is pulled up and
-- PlayerGui gets the attribute "LoadingDone". It can't get stuck: after SKIP seconds a tap closes it, and
-- after GIVE_UP it closes by itself, whatever is still missing.
-- Drawn at the numbers of tools/mockup/loading/loading.html, in px of a 1672x941 canvas.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BACKDROP = "rbxassetid://94852748238091" -- loading-backdrop
local SIGN = "rbxassetid://109881246388763" -- cl-sign
local FISH = "rbxassetid://90033665952146" -- clownfish
local LINE = Color3.fromRGB(74, 45, 26)
local PAPER = Color3.fromRGB(255, 250, 238)

local LEAST = 1.2 -- seconds it stays at least, so a quick join is not a flash
local SKIP = 8
local GIVE_UP = 20
local HERE = 0.1 -- the share of the bar for the map and scripts arriving, before Preload runs
local BAR_W, BAR_H = 800, 44

local TIPS = {
	"Let go in the gold for a perfect cast.",
	"The fish in your tank earn coins, even while you are away.",
	"The heavier the fish, the bigger it is in your tank.",
}

local playerGui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")

local function make(class: string, parent: Instance, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

local gui = make("ScreenGui", playerGui, {
	Name = "Loading",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
-- a button, so that nothing under it can be pressed
local sheet = make("TextButton", gui, {
	Text = "",
	AutoButtonColor = false,
	BorderSizePixel = 0,
	BackgroundColor3 = Color3.new(1, 1, 1),
	Size = UDim2.fromScale(1, 1),
	ClipsDescendants = true,
})
make("UIGradient", sheet, {
	Color = ColorSequence.new(Color3.fromHex("5fd0ea"), Color3.fromHex("0b6f9c")),
	Rotation = 90,
})

-- A picture that fades in once it is here. It starts a hair short of see-through: Roblox never loads a
-- picture that is fully so.
local function picture(parent: Instance, id: string, props: { [string]: any }): ImageLabel
	local image = make("ImageLabel", parent, props)
	image.BackgroundTransparency = 1
	image.ImageTransparency = 0.99
	image.Image = id
	task.spawn(function()
		while image.Parent and not image.IsLoaded do
			task.wait()
		end
		TweenService:Create(image, TweenInfo.new(0.25), { ImageTransparency = 0 }):Play()
	end)
	return image
end

picture(sheet, BACKDROP, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop })
local shade = make("Frame", sheet, {
	BackgroundColor3 = Color3.fromHex("083852"),
	BorderSizePixel = 0,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.fromScale(1, 0.35),
	ZIndex = 2,
})
make("UIGradient", shade, { Rotation = 90, Transparency = NumberSequence.new(1, 0.18) })

-- The sign hangs from the top edge and the bar keeps to the bottom one, whatever the screen's shape.
local function anchored(y: number): (Frame, UIScale)
	local frame = make("Frame", sheet, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, y),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromOffset(1672, 300),
		ZIndex = 3,
	})
	return frame, make("UIScale", frame, {})
end
local top, topScale = anchored(0)
local low, lowScale = anchored(1)
local function fit()
	local size = gui.AbsoluteSize
	local k = math.min(size.X / 1672, size.Y / 941)
	topScale.Scale = k
	lowScale.Scale = math.max(k, math.min(0.55, size.X / 900)) -- words stay readable on a phone
end
fit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local function words(parent: Instance, text: string, x: number, y: number, size: number): TextLabel
	local label = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(1400, size * 1.4),
		Font = Enum.Font.FredokaOne,
		Text = text,
		TextSize = size,
		TextColor3 = PAPER,
		ZIndex = 5,
	})
	make("UIStroke", label, {
		Thickness = math.max(2.5, size / 11),
		Color = LINE,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
	return label
end

local hang = make("Frame", top, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromOffset(836, -6), -- the cut ends of the ropes stay off the screen as it sways
	Size = UDim2.fromOffset(670, 249),
})
picture(hang, SIGN, { Size = UDim2.fromScale(1, 1) })
words(hang, "Bait & Ride", 335, 174, 104)

local bar = make("Frame", low, {
	BackgroundColor3 = PAPER,
	BackgroundTransparency = 0.5,
	Position = UDim2.fromOffset(836 - BAR_W / 2, 145),
	Size = UDim2.fromOffset(BAR_W, BAR_H),
})
make("UICorner", bar, { CornerRadius = UDim.new(1, 0) })
make("UIStroke", bar, { Thickness = 5, Color = LINE })
local fill = make("Frame", bar, {
	BackgroundColor3 = Color3.new(1, 1, 1),
	Size = UDim2.fromOffset(BAR_H, BAR_H),
})
make("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
make("UIGradient", fill, {
	Color = ColorSequence.new(Color3.fromRGB(255, 193, 99), Color3.fromRGB(255, 138, 31)),
	Rotation = 90,
})
local fish = picture(bar, FISH, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(120, 104),
	ZIndex = 4,
})
local tip = words(low, TIPS[math.random(#TIPS)], 836, 241, 38)

ReplicatedFirst:RemoveDefaultLoadingScreen()

RunService.RenderStepped:Wait() -- count from when the player sees it, not from a frozen first moment
local began = os.clock()
local still = (GuiService :: any).ReducedMotionEnabled == true
local shown = 0
local skipped = false
sheet.Activated:Connect(function()
	skipped = os.clock() - began > SKIP
end)

while true do
	local dt = RunService.RenderStepped:Wait()
	local age = os.clock() - began
	local share = playerGui:GetAttribute("LoadShare")
	local goal = if typeof(share) == "number" then HERE + (1 - HERE) * share else HERE * 0.5
	shown += (goal - shown) * math.min(1, dt * 6)
	local w = BAR_H + (BAR_W - BAR_H) * shown
	fill.Size = UDim2.fromOffset(w, BAR_H)
	fish.Position =
		UDim2.fromOffset(w - BAR_H / 2, BAR_H / 2 + (if still then 0 else 4 * math.sin(age * 5)))
	if not still then
		fish.Rotation = 5 * math.sin(age * 5 + 1)
		hang.Rotation = 0.8 * math.sin(age * 1.3)
	end
	if age > SKIP and tip.Text ~= "Tap to play" then
		tip.Text = "Tap to play"
	end
	if skipped or age > GIVE_UP or (goal >= 1 and shown > 0.99 and age > LEAST) then
		break
	end
end

playerGui:SetAttribute("LoadingDone", true)
if not still then
	local up = TweenService:Create(
		sheet,
		TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.fromScale(0, -1.05) }
	)
	up:Play()
	up.Completed:Wait()
end
gui:Destroy()
