--!strict
-- What the screen shows from the throw to the catch: distance, bite, the fight card, the line, prompts and
-- fades. Show decides what and when; this only draws it. Cards and keys are the see-through cream glass of
-- the Run button and the dialogues (Kiel, 2026-12-27: "not wood"), a pressed key turns orange like Run.
-- No arrows anywhere (Kiel, 2026-12-27): a dash is told in words, by the lit key and by the fish itself.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Num = require(script.Parent.Num)

local RideHud = {}

local W, H = 1600, 900
local gui: ScreenGui
local uiScale: UIScale
local ui: { [string]: any } = {}
local scales: { [string]: UIScale } = {}
local homes: { [string]: UDim2 } = {}
local edge = Vector2.zero -- how much of the screen lies outside the safe area, at most, on each side

local MIDDLE = Vector2.new(0.5, 0.5)
local BLACK = Color3.fromRGB(6, 32, 47)

local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
RideHud.touch = touch

local function keep(id: string, g: GuiObject): any
	ui[id] = g
	scales[id] = g:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = g })
	homes[id] = g.Position
	g.Visible = false
	return g
end

-- on: shown or not. scale, turn, dx, dy: for pops and shakes.
function RideHud.put(
	id: string,
	on: boolean,
	scale: number?,
	turn: number?,
	dx: number?,
	dy: number?
)
	local g = ui[id]
	if g.Visible ~= on then
		g.Visible = on
	end
	if not on then
		return
	end
	scales[id].Scale = math.max(0.01, scale or 1)
	g.Rotation = turn or 0
	g.Position = homes[id] + UDim2.fromOffset(dx or 0, dy or 0)
end
-- Moves something to a point of the screen, 0 to 1.
function RideHud.aim(id: string, x: number, y: number)
	homes[id] = UDim2.fromScale(x, y)
end
function RideHud.text(id: string, s: string)
	if ui[id].Text ~= s then
		ui[id].Text = s
	end
end
function RideHud.tint(id: string, c: Color3)
	ui[id].TextColor3 = c
end
function RideHud.fill(id: string, c: Color3)
	ui[id].BackgroundColor3 = c
end
-- A full-screen sheet of colour. a: 0 clear, 1 solid.
function RideHud.sheet(id: string, a: number)
	ui[id].Visible = a > 0.01
	ui[id].BackgroundTransparency = 1 - math.clamp(a, 0, 1)
end

local function title(
	id: string,
	s: string,
	size: number,
	color: Color3?,
	at: UDim2,
	anchor: Vector2?
)
	return keep(
		id,
		Kit.title(
			s,
			size,
			color,
			{ AnchorPoint = anchor or MIDDLE, Position = at, Parent = ui.canvas }
		)
	)
end

local function layout()
	local size = gui.AbsoluteSize
	if size.X < 1 then
		return
	end
	local s = math.min(size.X / W, size.Y / H)
	if touch() then
		s = math.max(s, math.min(size.X / 1180, size.Y / 600))
	end
	uiScale.Scale = s
	ui.canvas.Size = UDim2.fromOffset(size.X / s, size.Y / s)
	-- the sheets and bars cover the whole glass, also what a phone keeps free round its notch
	local glass = GuiService:GetInsetArea(Enum.ScreenInsets.None)
	edge = Vector2.new(
		math.max(0, -glass.Min.X, glass.Max.X - size.X),
		math.max(0, glass.Height - size.Y)
	)
	for side, id in { [0] = "Left", [1] = "Right" } do
		for name, wide in { danger = 0.16, press = 0.13 } do
			local f = ui[name .. id]
			f.Position = UDim2.new(side, (2 * side - 1) * edge.X, 0, -edge.Y)
			f.Size = UDim2.new(wide, 2 * wide * edge.X, 1, 2 * edge.Y)
		end
	end
	for _, id in { "dark", "white", "fade" } do
		ui[id].Position = UDim2.fromOffset(-edge.X, -edge.Y)
		ui[id].Size = UDim2.new(1, 2 * edge.X, 1, 2 * edge.Y)
	end
	for _, id in { "barT", "barB" } do
		ui[id].Size = UDim2.new(1, 2 * edge.X, 0.082, edge.Y)
	end
end

function RideHud.build(onSkip: () -> ())
	if gui then
		return
	end
	gui = Kit.make("ScreenGui", {
		Name = "RideHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ClipToDeviceSafeArea = false, -- the film bars and sheets run on under a phone's notch
		DisplayOrder = 3,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
		Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui"),
	})
	-- sheets under the words
	local function sheet(id: string, color: Color3, z: number)
		ui[id] = Kit.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = z,
			Visible = false,
			Parent = gui,
		})
	end
	sheet("dark", Color3.fromRGB(3, 28, 56), 1)
	-- red at both edges when the line is about to break, white at the one that is pressed
	local function glow(id: string, side: string, wide: number, color: Color3, clear: number)
		ui[id] = Kit.make("Frame", {
			Size = UDim2.fromScale(wide, 1),
			AnchorPoint = Vector2.new(if side == "Left" then 0 else 1, 0),
			Position = UDim2.fromScale(if side == "Left" then 0 else 1, 0),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 1,
			Visible = false,
			Parent = gui,
		}, {
			Kit.make("UIGradient", {
				Transparency = if side == "Left"
					then NumberSequence.new(clear, 1)
					else NumberSequence.new(1, clear),
			}),
		})
	end
	for _, side in { "Left", "Right" } do
		glow("danger" .. side, side, 0.16, Color3.fromRGB(226, 40, 20), 0)
		glow("press" .. side, side, 0.13, Color3.new(1, 1, 1), 0.75)
	end
	for i, id in { "barT", "barB" } do
		ui[id] = Kit.make("Frame", {
			Size = UDim2.fromScale(1, 0.082),
			AnchorPoint = Vector2.new(0, i - 1),
			Position = UDim2.fromScale(0, i - 1),
			BackgroundColor3 = BLACK,
			BorderSizePixel = 0,
			ZIndex = 1,
			Visible = false,
			Parent = gui,
		})
	end

	ui.canvas = Kit.make("Frame", { BackgroundTransparency = 1, ZIndex = 2, Parent = gui })
	uiScale = Kit.make("UIScale", { Parent = ui.canvas })
	sheet("white", Color3.fromRGB(255, 253, 240), 3)
	sheet("fade", Color3.fromRGB(11, 79, 116), 9)

	-- cast
	title("km", "", 110, nil, UDim2.new(0.5, 0, 0, 130))
	local band = Kit.make("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 48),
		AnchorPoint = MIDDLE,
		Position = UDim2.new(0.5, 0, 0, 222),
		Font = Theme.DISPLAY,
		TextSize = 30,
		TextColor3 = Theme.INK,
		Parent = ui.canvas,
	}, { Kit.round(), Kit.stroke(3), Kit.pad(24, 4) })
	keep("band", band)
	title("perfect", "", 84, Theme.GOLD, UDim2.new(0.5, 0, 0, 330))
	title("waiting", "", 34, nil, UDim2.new(0.5, 0, 1, -62))
	title("bang", "!", 220, Theme.GOLD, UDim2.new(0.5, 0, 0, 340))
	title("hook", "", 54, nil, UDim2.new(0.5, 0, 1, -80))

	-- three hearts for the drag, drawn from round shapes: the fonts have no heart
	local lives = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(122, 34),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 26),
		Parent = ui.canvas,
	})
	ui.hearts = {}
	for i = 1, 3 do
		ui.hearts[i] = {}
		for _, grow in { 7, 0 } do -- the dark outline first
			for k, q in { { 9, 9, 0 }, { 21, 9, 0 }, { 15, 14, 45 } } do
				local piece = Kit.make("Frame", {
					Size = UDim2.fromOffset(17 + grow, 17 + grow),
					AnchorPoint = MIDDLE,
					Position = UDim2.fromOffset(q[1] + 4 + (i - 1) * 42, q[2] + 4),
					Rotation = q[3],
					BackgroundColor3 = Theme.LINE,
					BorderSizePixel = 0,
					ZIndex = if grow > 0 then 1 else 2,
					Parent = lives,
				}, if k < 3 then { Kit.round() } else { Kit.corner(if grow > 0 then 5 else 2) })
				if grow == 0 then
					table.insert(ui.hearts[i], piece)
				end
			end
		end
	end
	keep("lives", lives)

	-- words over the ride
	title("gain", "", 92, Theme.CASH, UDim2.new(1, -250, 0, 260))
	title("gainNote", "", 40, nil, UDim2.new(1, -250, 0, 335))
	title("tube", "", 72, nil, UDim2.new(0.5, 0, 0, 150))
	-- build-up and catch
	local ask = Kit.make("Frame", {
		BackgroundColor3 = Theme.LINE,
		BackgroundTransparency = 0.5,
		Size = UDim2.fromOffset(200, 200),
		AnchorPoint = MIDDLE,
		Position = UDim2.fromScale(0.8, 0.66),
		Parent = ui.canvas,
	}, { Kit.round(), Kit.stroke(10, Theme.GOLD) })
	Kit.title("Pull!", 64, nil, {
		AnchorPoint = MIDDLE,
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = ask,
	})
	keep("pull", ask)
	keep(
		"pullRing",
		Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(200, 200),
			AnchorPoint = MIDDLE,
			Position = UDim2.fromScale(0.8, 0.66),
			Parent = ui.canvas,
		}, { Kit.round(), Kit.stroke(8, Color3.new(1, 1, 1)) })
	)
	local what = title("what", "?", 240, Theme.GOLD, UDim2.fromScale(0.5, 0.45))
	local outline = what:FindFirstChildWhichIsA("UIStroke")
	if outline then
		outline.Thickness = 12 -- as thin as in the film, so that the water shows round it
	end
	title("rare", "", 104, Theme.GOLD, UDim2.new(0.5, 0, 0, 110))
	title("caught", "", 60, nil, UDim2.new(0.5, 0, 1, -130))
	title("weight", "", 76, Theme.GOLD, UDim2.new(0.5, 0, 1, -64))
	title("record", "New record!", 54, Theme.CASH, UDim2.new(0.5, 0, 0, 200))
	title("lost", "", 110, Color3.fromRGB(255, 122, 92), UDim2.new(0.5, 0, 0, 330))
	title("lostNote", "", 36, nil, UDim2.new(0.5, 0, 0, 420))

	local skip = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.PAPER,
		Size = UDim2.fromOffset(150, 56),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 24),
		Parent = ui.canvas,
	}, { Kit.corner(20), Kit.stroke(3) })
	ui.skipText = Kit.text("", 24, {
		Font = Theme.DISPLAY,
		AnchorPoint = MIDDLE,
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = skip,
	})
	Kit.make("UIScale", { Parent = skip })
	Kit.pressable(skip, onSkip)
	ui.skip = skip
	skip.Visible = false

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

-- The mouse pointer stays off the picture during a catch, unless there is a button to click.
local function pointer(on: boolean)
	UserInputService.MouseIconEnabled = on
end

function RideHud.skip(on: boolean)
	ui.skip.Visible = on
	pointer(not gui.Enabled or on)
	ui.skipText.Text = if touch() then "Skip" else "Skip (E)"
end

function RideHud.open(on: boolean)
	gui.Enabled = on
	pointer(not on or ui.skip.Visible)
	if on then
		layout()
	else
		for id in homes do
			ui[id].Visible = false
		end
		for _, id in
			{
				"dark",
				"white",
				"fade",
				"barT",
				"barB",
				"dangerLeft",
				"dangerRight",
				"pressLeft",
				"pressRight",
			}
		do
			ui[id].Visible = false
		end
		ui.skip.Visible = false
	end
end

-- Only the fade to the dock and back. a: 0 clear, 1 covered.
function RideHud.fadeOnly(a: number)
	gui.Enabled = a > 0.01
	RideHud.sheet("fade", a)
end

function RideHud.bars(a: number)
	for i, id in { "barT", "barB" } do
		ui[id].Visible = a > 0.01
		ui[id].Position = if i == 1
			then UDim2.new(0, -edge.X, -0.082 * (1 - a), -edge.Y * (2 - a))
			else UDim2.new(0, -edge.X, 1 + 0.082 * (1 - a), edge.Y * (2 - a))
	end
end
function RideHud.danger(a: number)
	for _, id in { "dangerLeft", "dangerRight" } do
		ui[id].Visible = a > 0.01
		ui[id].BackgroundTransparency = 1 - math.clamp(a, 0, 1) * 0.85
	end
end

-- Kiel: "Too much input". Reeling shows nothing but the glow on the half that is pressed (the line, the
-- rod and the body say the rest); the drag shows the three hearts. New players get words from the tutorial.
local HEART, NO_HEART = Color3.fromRGB(226, 40, 60), Color3.fromRGB(150, 140, 128)
function RideHud.press(steer: number)
	ui.pressLeft.Visible = steer < -0.2
	ui.pressRight.Visible = steer > 0.2
end
function RideHud.lives(left: number?)
	RideHud.put("lives", left ~= nil)
	for i, heart in ui.hearts do
		for _, piece in heart do
			piece.BackgroundColor3 = if left and i <= left then HEART else NO_HEART
		end
	end
end

-- A word that pops in at `a` = 0 and is gone after `long` seconds.
function RideHud.flash(id: string, a: number, long: number, turn: number?)
	RideHud.put(id, a >= 0 and a < long, Num.pop(a) * (1 - Num.ease(long - 0.15, long, a)), turn)
end

return RideHud
