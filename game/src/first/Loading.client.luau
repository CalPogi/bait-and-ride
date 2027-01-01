--!strict
-- The loading screen, in ReplicatedFirst so that it is up before the rest of the game has arrived. That is
-- also why it brings its own numbers and picture ids (from Ui/Layers) and requires nothing.
--
-- Controllers/Preload downloads what the player sees first and writes how far it is, 0 to 1, into the
-- PlayerGui attribute "LoadShare". The bar never claims more than that. At 1 the screen is pulled up and
-- PlayerGui gets the attribute "LoadingDone". It can't get stuck: after SKIP seconds a tap closes it, and
-- after GIVE_UP it closes by itself, whatever is still missing.
-- Design board 15.6: the player on the board, towed by a marlin. Positions are px of that 1600x900 picture.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- assets/art/ui/generated/layers. The background is two halves, which overlap by 8 px: Roblox makes a picture
-- wider than 1024 px smaller, and it would look blurred.
local LEFT = "rbxassetid://94433396792686" -- loading-1-background-left
local RIGHT = "rbxassetid://88496677749854" -- loading-1-background-right
local RIDER = "rbxassetid://115041472205390" -- loading-2-rider
local MARLIN = "rbxassetid://80513730344192" -- loading-3-marlin
local FISH = "rbxassetid://90033665952146" -- clownfish
local LINE = Color3.fromHex("14284f")
local PAPER = Color3.new(1, 1, 1)
local GOLD = Color3.fromHex("ffcf2e")

local LEAST = 1.2 -- seconds it stays at least, so a quick join is not a flash
local SKIP = 8
local GIVE_UP = 20
local HERE = 0.1 -- the share of the bar for the map and scripts arriving, before Preload runs
local BAR_W, BAR_H = 960, 72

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

-- The ride: a 1600x900 frame in the middle, as large as the backdrop is drawn.
local scene = make("Frame", sheet, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1600, 900),
	ZIndex = 2,
})
local sceneScale = make("UIScale", scene, {})
picture(scene, LEFT, { Size = UDim2.fromOffset(804, 900) })
picture(scene, RIGHT, { Position = UDim2.fromOffset(796, 0), Size = UDim2.fromOffset(804, 900) })
local cord = make("Frame", scene, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = PAPER,
	BorderSizePixel = 0,
	ZIndex = 2,
})
local rider = picture(scene, RIDER, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(600, 455),
	ZIndex = 3,
})
local marlin = picture(scene, MARLIN, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(224, 310),
	ZIndex = 3,
})

-- Both ride the swell, and the line keeps from the tip of the rod to the hook.
local function ride(age: number)
	local rx, ry = 436 + 6 * math.sin(age * 1.7), 425 + 9 * math.sin(age * 2.3)
	local mx, my = 1355 + 10 * math.sin(age * 2.1 + 1), 500 + 14 * math.sin(age * 2.9)
	rider.Position = UDim2.fromOffset(rx, ry)
	marlin.Position = UDim2.fromOffset(mx, my)
	local tip = Vector2.new(rx + 285, ry - 209)
	local hook = Vector2.new(mx - 104, my - 70)
	local across = hook - tip
	cord.Position = UDim2.fromOffset((tip.X + hook.X) / 2, (tip.Y + hook.Y) / 2)
	cord.Size = UDim2.fromOffset(across.Magnitude, 5)
	cord.Rotation = math.deg(math.atan2(across.Y, across.X))
end
ride(0)

-- The name keeps to the top edge and the bar to the bottom one, whatever the screen's shape.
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
	sceneScale.Scale = math.max(size.X / 1600, size.Y / 900)
	topScale.Scale = k
	lowScale.Scale = math.max(k, math.min(0.55, size.X / 900)) -- words stay readable on a phone
end
fit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local function words(parent: Instance, text: string, x: number, y: number, size: number): TextLabel
	local grow = math.max(1, size / 100) -- Roblox draws text no larger than 100: the rest is a UIScale
	local label = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(1400 / grow, size * 1.4 / grow),
		Font = Enum.Font.FredokaOne,
		Text = text,
		TextSize = size / grow,
		TextColor3 = PAPER,
		ZIndex = 5,
	})
	make("UIStroke", label, {
		Thickness = math.max(2.5, size / 11) / grow,
		Color = LINE,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
	make("UIScale", label, { Scale = grow })
	return label
end

local hang = make("Frame", top, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(836, 108),
	Size = UDim2.fromOffset(900, 220),
})
local SIZE = 180
words(hang, "Bait", 224, 110, SIZE)
words(hang, "&", 439, 110, SIZE).TextColor3 = GOLD
words(hang, "Ride", 665, 110, SIZE)

local bar = make("Frame", low, {
	BackgroundColor3 = Color3.fromHex("4a322c"),
	Position = UDim2.fromOffset(836 - BAR_W / 2, 106),
	Size = UDim2.fromOffset(BAR_W, BAR_H),
})
make("UICorner", bar, { CornerRadius = UDim.new(1, 0) })
make("UIStroke", bar, { Thickness = 7, Color = LINE })
local fill = make("Frame", bar, {
	BackgroundColor3 = Color3.new(1, 1, 1),
	Size = UDim2.fromOffset(BAR_H, BAR_H),
})
make("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
make("UIGradient", fill, {
	Color = ColorSequence.new(Color3.fromHex("ffe24a"), Color3.fromHex("ffb514")),
	Rotation = 90,
})
local percent = words(bar, "0%", BAR_W - 96, BAR_H / 2, 50)
local fish = picture(bar, FISH, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(140, 121),
	ZIndex = 6,
})
local tip = words(low, TIPS[math.random(#TIPS)], 836, 232, 42)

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
	percent.Text = `{math.floor(shown * 100 + 0.5)}%`
	fish.Position =
		UDim2.fromOffset(w - BAR_H / 2, BAR_H / 2 + (if still then 0 else 4 * math.sin(age * 5)))
	if not still then
		fish.Rotation = 5 * math.sin(age * 5 + 1)
		hang.Rotation = 0.8 * math.sin(age * 1.3)
		ride(age)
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
