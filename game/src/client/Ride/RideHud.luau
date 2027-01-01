--!strict
-- What the screen shows from the throw to the catch: distance, bite, the fight card, the line, prompts and
-- fades. Show decides what and when; this only draws it. Cards and keys are the see-through cream glass of
-- the Run button and the dialogues (Kiel, 2026-12-27: "not wood"), a pressed key turns orange like Run.
-- No arrows anywhere (Kiel, 2026-12-27): a dash is told in words, by the lit key and by the fish itself.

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

local function key(id: string, name: string, note: string, at: UDim2, anchor: Vector2, wide: number)
	local b = Kit.card({
		Size = UDim2.fromOffset(wide, 116),
		AnchorPoint = anchor,
		Position = at,
		Radius = 28,
		Parent = ui.canvas,
	})
	Kit.text(name, 44, {
		Font = Theme.DISPLAY,
		AnchorPoint = MIDDLE,
		Position = UDim2.fromScale(0.5, 0.38),
		Parent = b,
	})
	ui[id .. "Note"] = Kit.text(note, 20, {
		AnchorPoint = MIDDLE,
		Position = UDim2.fromScale(0.5, 0.76),
		Parent = b,
	})
	Kit.halo(b)
	keep(id, b)
end
function RideHud.lit(id: string, on: boolean)
	ui[id].BackgroundColor3 = if on then Theme.ORANGE1 else Theme.PAPER
	ui[id].BackgroundTransparency = if on then Theme.PRESSED else Theme.GLASS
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
	-- on a phone the line fills the room between the thumbstick and Reel
	local box, wide, x = ui.tension, 740, UDim.new(0.5, 20)
	if touch() then
		wide = math.min(740, size.X / s - 266 - 174)
		x = UDim.new(1, -266 - wide / 2)
	end
	box.Size = UDim2.fromOffset(wide, 116)
	homes.tension = UDim2.new(x, UDim.new(1, -24))
	-- the sheets and bars cover the whole glass, also what a phone keeps free round its notch
	local camera = workspace.CurrentCamera
	local whole = if camera then camera.ViewportSize else size
	edge = Vector2.new(math.max(0, whole.X - size.X), math.max(0, whole.Y - size.Y))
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
	for _, side in { "Left", "Right" } do -- red at the edges when the line is about to break
		local id = "danger" .. side
		ui[id] = Kit.make("Frame", {
			Size = UDim2.fromScale(0.16, 1),
			AnchorPoint = Vector2.new(if side == "Left" then 0 else 1, 0),
			Position = UDim2.fromScale(if side == "Left" then 0 else 1, 0),
			BackgroundColor3 = Color3.fromRGB(226, 40, 20),
			BorderSizePixel = 0,
			ZIndex = 1,
			Visible = false,
			Parent = gui,
		}, {
			Kit.make("UIGradient", {
				Transparency = if side == "Left"
					then NumberSequence.new(0, 1)
					else NumberSequence.new(1, 0),
			}),
		})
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
	title("hush", "", 40, nil, UDim2.new(0.5, 0, 1, -130))

	-- the fight card
	local fight = Kit.card({
		Size = UDim2.fromOffset(720, 140),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 20),
		Radius = 22,
		Parent = ui.canvas,
	})
	Kit.make("Frame", {
		BackgroundColor3 = Theme.PAPER2,
		BackgroundTransparency = Theme.GLASS2,
		Size = UDim2.fromOffset(100, 118),
		Position = UDim2.fromOffset(11, 11),
		Parent = fight,
	}, {
		Kit.corner(16),
		Kit.title(
			"???",
			34,
			Theme.GOLD,
			{ AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5) }
		),
	})
	ui.fightTitle = Kit.text("", 29, {
		Font = Theme.DISPLAY,
		Position = UDim2.fromOffset(126, 10),
		Parent = fight,
	})
	ui.fightNote = Kit.text("", 20, { Position = UDim2.fromOffset(126, 46), Parent = fight })
	local tub = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(230, 220, 196),
		Size = UDim2.new(1, -144, 0, 22),
		Position = UDim2.fromOffset(126, 76),
		ClipsDescendants = true,
		Parent = fight,
	}, { Kit.corner(11) })
	ui.strength = Kit.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
		Parent = tub,
	}, { Kit.corner(11), Kit.gradient(Color3.fromRGB(255, 179, 107), Color3.fromRGB(226, 85, 15)) })
	ui.metres = Kit.text("", 22, { -- while reeling it in
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(126, 118),
		Visible = false,
		Parent = fight,
	})
	-- three hearts, drawn from round shapes: the fonts have no heart
	ui.lives = {}
	for i = 1, 3 do
		local heart = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(30, 28),
			Position = UDim2.fromOffset(126 + (i - 1) * 40, 104),
			Visible = false,
			Parent = fight,
		})
		for k, q in { { 9, 9, 0 }, { 21, 9, 0 }, { 15, 14, 45 } } do
			Kit.make("Frame", {
				Size = UDim2.fromOffset(17, 17),
				AnchorPoint = MIDDLE,
				Position = UDim2.fromOffset(q[1], q[2]),
				Rotation = q[3],
				BorderSizePixel = 0,
				Parent = heart,
			}, if k < 3 then { Kit.round() } else {})
		end
		ui.lives[i] = heart
	end
	Kit.halo(fight)
	keep("fight", fight)

	-- keys, and the line
	key("steerL", "A", "Steer", UDim2.new(0, 24, 1, -24), Vector2.new(0, 1), 130)
	key("steerR", "D", "Steer", UDim2.new(0, 168, 1, -24), Vector2.new(0, 1), 130)
	key("reel", "Reel", "", UDim2.new(1, -24, 1, -24), Vector2.one, 230)
	local box = Kit.card({
		Size = UDim2.fromOffset(740, 116),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 20, 1, -24),
		Radius = 22,
		Parent = ui.canvas,
	})
	Kit.text("Line tension", 28, {
		Font = Theme.DISPLAY,
		Position = UDim2.fromOffset(18, 10),
		Parent = box,
	})
	ui.tensionNote = Kit.text("", 28, {
		Font = Theme.DISPLAY,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 10),
		Parent = box,
	})
	local bar = Kit.make("Frame", {
		BackgroundColor3 = Theme.PAPER2,
		BackgroundTransparency = Theme.GLASS2,
		Size = UDim2.new(1, -36, 0, 50),
		Position = UDim2.fromOffset(18, 50),
		ClipsDescendants = true,
		Parent = box,
	}, { Kit.corner(18), Kit.stroke(3) })
	ui.pullFill = Kit.make("Frame", { BorderSizePixel = 0, Parent = bar }, {
		Kit.corner(16),
		Kit.make("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(89, 199, 232), Color3.fromRGB(95, 211, 107)),
		}),
	})
	ui.gold = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 194, 40),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = bar,
	}, { Kit.stroke(3) })
	ui.hot = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(224, 51, 31),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = bar,
	})
	ui.needle = Kit.make("Frame", {
		BackgroundColor3 = Theme.PAPER,
		Size = UDim2.new(0, 14, 1, -6),
		AnchorPoint = MIDDLE,
		ZIndex = 3,
		Parent = bar,
	}, { Kit.corner(7), Kit.stroke(3) })
	-- the time left before a line at full tension breaks: it drains along the bottom of the bar
	ui.strain = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, 0, 0, 12),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		BorderSizePixel = 0,
		ZIndex = 4,
		Visible = false,
		Parent = bar,
	}, { Kit.stroke(3) })
	ui.box = box
	Kit.halo(box)
	keep("tension", box)

	-- words over the ride
	title("gain", "", 92, Theme.CASH, UDim2.new(1, -250, 0, 260))
	title("gainNote", "", 40, nil, UDim2.new(1, -250, 0, 335))
	title("ouch", "", 66, Color3.fromRGB(255, 122, 92), UDim2.new(0.5, 0, 0, 330))
	title("smash", "", 66, Theme.GOLD, UDim2.new(0.5, 0, 0, 330))
	local zone = Kit.make("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 50),
		AnchorPoint = MIDDLE,
		Position = UDim2.new(0.5, 0, 0, 200),
		Font = Theme.DISPLAY,
		TextSize = 31,
		TextColor3 = Theme.INK,
		Parent = ui.canvas,
	}, { Kit.round(), Kit.stroke(3), Kit.pad(28, 5) })
	keep("zone", zone)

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
	title("what", "?", 240, Theme.GOLD, UDim2.fromScale(0.5, 0.45))
	title("rare", "", 104, Theme.GOLD, UDim2.new(0.5, 0, 0, 110))
	title("caught", "", 60, nil, UDim2.new(0.5, 0, 1, -130))
	title("weight", "", 76, Theme.GOLD, UDim2.new(0.5, 0, 1, -64))
	title("record", "New record!", 54, Theme.CASH, UDim2.new(0.5, 0, 0, 200))
	title("heavy", "", 54, nil, UDim2.new(0.5, 0, 0, 330))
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

function RideHud.skip(on: boolean)
	ui.skip.Visible = on
	ui.skipText.Text = if touch() then "Skip" else "Skip (E)"
end

function RideHud.open(on: boolean)
	gui.Enabled = on
	if on then
		layout()
	else
		for id in homes do
			ui[id].Visible = false
		end
		for _, id in { "dark", "white", "fade", "barT", "barB", "dangerLeft", "dangerRight" } do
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

local GOLD_NOTE, RED_NOTE = Color3.fromRGB(160, 90, 0), Color3.fromRGB(194, 29, 16)
-- The catch shows one thing to do at a time: the line and Reel, or the steering keys and the hearts.
local HEART, NO_HEART = Color3.fromRGB(226, 40, 60), Color3.fromRGB(150, 140, 128)
-- red: where the line starts to give. metres: how far the fish still is from the island.
function RideHud.fight(e: any, red: number, feel: string, t: number, metres: number)
	local reeling = e.part == "reel"
	RideHud.text("fightTitle", feel)
	RideHud.text(
		"fightNote",
		if reeling
			then if e.dashRun then "It is running! Let go!" else "Keep the line in the gold"
			elseif e.dashDir ~= 0 then `It is dragging you {if e.dashDir < 0
				then "left"
				else "right"}!`
			else "Hold on until it is worn out"
	)
	RideHud.text("metres", `{math.ceil(metres / 10) * 10} m to your island`)
	ui.metres.Visible = reeling
	for i, heart in ui.lives do
		heart.Visible = not reeling
		for _, piece in heart:GetChildren() do
			piece.BackgroundColor3 = if i <= e.hearts then HEART else NO_HEART
		end
	end
	ui.strength.Size = UDim2.fromScale(math.min(1, e.left), 1)
	local T = e.T
	local zone = if T > red
		then "red"
		elseif T > e.high then "over"
		elseif T >= e.low then "gold"
		else "low"
	ui.pullFill.Size = UDim2.fromScale(T, 1)
	ui.gold.Position, ui.gold.Size = UDim2.fromScale(e.low, 0), UDim2.fromScale(e.high - e.low, 1)
	ui.gold.BackgroundTransparency = if zone == "gold" then 0 else 0.15
	ui.hot.Position, ui.hot.Size = UDim2.fromScale(red, 0), UDim2.fromScale(1 - red, 1)
	ui.hot.BackgroundTransparency = if zone == "red" then 0 else 0.35
	ui.needle.Position = UDim2.fromScale(T, 0.5)
	ui.strain.Visible = e.hot > 0
	ui.strain.Size = UDim2.new(1 - e.hot, 0, 0, 12)
	RideHud.text(
		"tensionNote",
		if e.hot > 0
			then if e.reel then "It is breaking!" else "Wait for it…"
			elseif zone == "red" then if e.reel then "Let go!" else "Easing off"
			elseif zone == "gold" then "Coming closer!"
			elseif zone == "over" then "Ease off"
			elseif e.reel then "Keep reeling"
			else "Hold to reel"
	)
	ui.tensionNote.TextColor3 = if zone == "gold"
		then GOLD_NOTE
		elseif zone == "red" then RED_NOTE
		else Theme.INK
	ui.box.BackgroundColor3 = if zone == "red" then Color3.fromRGB(255, 214, 204) else Theme.PAPER
	local shaky = zone == "red"
	RideHud.put(
		"tension",
		reeling,
		1,
		0,
		if shaky then math.sin(t * 67) * 5 else 0,
		if shaky then math.sin(t * 83) * 4 else 0
	)
	local keys = not touch() and not reeling
	RideHud.put("steerL", keys)
	RideHud.put("steerR", keys)
	RideHud.lit("steerL", e.steer < -0.2)
	RideHud.lit("steerR", e.steer > 0.2)
	RideHud.put("reel", reeling)
	RideHud.lit("reel", e.reel)
	RideHud.text("reelNote", if touch() then "Hold here" else "Space or hold click")
	RideHud.put("fight", true)
end
function RideHud.hideFight()
	for _, id in { "fight", "tension", "steerL", "steerR", "reel" } do
		RideHud.put(id, false)
	end
end

-- A word that pops in at `a` = 0 and is gone after `long` seconds.
function RideHud.flash(id: string, a: number, long: number, turn: number?)
	RideHud.put(id, a >= 0 and a < long, Num.pop(a) * (1 - Num.ease(long - 0.15, long, a)), turn)
end

return RideHud
