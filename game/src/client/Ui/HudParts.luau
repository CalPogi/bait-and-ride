--!strict
-- Pieces of the play screen (design board 15.1, 15.9): hanging signs, money pills, side buttons, weather and its
-- card. Each one is made in px of the 1600 × 900 picture and drawn k times as large, so Controllers/Hud can use
-- them at any size. Like Ui/Glossy, a piece is its picture `v3-<name>` once that is uploaded.

local Canvas = require(script.Parent.Canvas)
local Glossy = require(script.Parent.Glossy)
local Kit = require(script.Parent.Kit)
local Layers = require(script.Parent.Layers)

type Surface = Canvas.Surface

local HudParts = {}

local WHITE, INK = "ffffff", Glossy.INK

-- The new picture once it is there, until then one of today's.
local function art(name: string, now: string): string
	return if Layers["v3-" .. name] then "v3-" .. name else now
end

-- A button of w × h picture px, drawn at k, and the surface to draw it on.
local function button(w: number, h: number, k: number): (TextButton, Surface)
	local b = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(w * k, h * k),
	})
	-- a frame of its own: Kit.pressable puts its UIScale on the button
	local inside = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(w, h),
		Parent = b,
	}, { Kit.make("UIScale", { Scale = k }) })
	return b, Canvas.on(inside)
end

-- The rope, in front of the plank: its round end lies on the plank, just under the top edge.
local function rope(s: Surface, x: number)
	Canvas.img(s, "v3-rope", x - 20, -83, 40, 108)
end

-- A sign hanging from two ropes, its picture breaking out at the left. Its top edge is the plank's: the ropes
-- run up out of the button, past the top of the screen.
HudParts.SIGN = Vector2.new(208, 106) -- with the longest word
local WORD = 43
function HudParts.sign(text: string, icon: string, kind: string, k: number): TextButton
	-- the plank is as wide as its word, so the word always stands right beside the picture
	local long = Canvas.textW(text, WORD)
	local w, h = 100 + long + 18, HudParts.SIGN.Y
	local b, s = button(w, h, k)
	local name = "sign-" .. string.lower(text)
	if Layers["v3-" .. name] then
		Canvas.opaque(s, "v3-" .. name, 0, -70, w, h + 70)
	else
		Glossy.slab(s, name, 4, 0, w - 8, h - 4, Glossy.paint[kind], 34, 9)
		rope(s, 44)
		rope(s, w - 40)
		Canvas.fit(s, icon, 40, 46, 98, 98)
	end
	Canvas.text(s, text, 98 + long / 2, 50, WORD, WHITE, INK)
	return b
end

-- A dark pill with an amount, its coin or pearl over the left end. Returns the words, to change them.
function HudParts.money(icon: string, k: number): (Frame, TextLabel)
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(162 * k, 72 * k),
	})
	local inside = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(162, 72),
		Parent = f,
	}, { Kit.make("UIScale", { Scale = k }) })
	local s = Canvas.on(inside)
	local _, bar = Canvas.group(s, 30, 10, 130, 54, {
		BackgroundTransparency = 0.3,
		BackgroundColor3 = Color3.fromHex("1c2c50"),
	})
	Kit.corner(20).Parent = bar
	Canvas.fit(s, icon, 34, 36, 68, 68)
	return f, Canvas.text(s, "0", 113, 37, 34, WHITE, INK, 88)
end

-- A loose picture with its name over its lower edge.
HudParts.SIDE = Vector2.new(140, 140)
function HudParts.side(text: string, icon: string, k: number): TextButton
	local b, s = button(HudParts.SIDE.X, HudParts.SIDE.Y, k)
	Canvas.fit(s, icon, 70, 58, 116, 108)
	Canvas.text(s, text, 70, 116, 34, WHITE, INK, 138)
	return b
end

-- One square of the item bar: dark blue glass like the money, yellow when it is in
-- hand. set(icon, words, chosen): "" for an empty one.
HudParts.SLOT = Vector2.new(96, 96)
function HudParts.slot(index: number, k: number): (TextButton, (string, string, boolean) -> ())
	local w, h = HudParts.SLOT.X, HudParts.SLOT.Y
	local b, s = button(w, h, k)
	local _, glass = Canvas.group(s, 0, 0, w, h)
	local gs = Canvas.on(glass)
	local _, body = Canvas.group(gs, 3, 3, w - 6, h - 6, {
		BackgroundTransparency = 0.3,
		BackgroundColor3 = Color3.fromHex("1c2c50"),
	})
	Kit.corner(20).Parent = body
	Kit.stroke(4, Color3.fromHex(INK)).Parent = body
	local _, yellow = Canvas.group(s, 0, 0, w, h, { Visible = false })
	Glossy.slab(Canvas.on(yellow), "slot-yellow", 3, 3, w - 6, h - 6, Glossy.paint.yellow, 20, 7)
	local hs, holder = Canvas.group(s, 0, 0, w, h)
	Canvas.text(s, tostring(index), 17, 17, 30, WHITE, INK)
	local tag = Canvas.text(s, "", w / 2, h - 14, 26, WHITE, INK, w - 8)
	local shown = ""
	return b,
		function(icon: string, words: string, chosen: boolean)
			if icon ~= shown then
				shown = icon
				holder:ClearAllChildren()
				if icon ~= "" then
					Canvas.fit(hs, icon, w / 2 + 2, 42, 84, 66)
				end
			end
			yellow.Visible = chosen
			glass.Visible = not chosen
			if tag.Text ~= words then
				Canvas.setText(tag, words)
			end
		end
end

-- The Bag at the end of the item bar: a loose picture with its name, as in the menu, and how full it is.
function HudParts.bag(k: number): (TextButton, (string) -> ())
	local b, s = button(112, 112, k)
	Canvas.fit(s, "bw-ico-bag", 56, 46, 100, 92)
	Canvas.text(s, "Bag", 56, 92, 34, WHITE, INK)
	Glossy.slab(s, "count", 52, -6, 74, 32, Glossy.paint.red, 15, 4)
	local words = Canvas.text(s, "0/40", 89, 9, 24, WHITE, INK, 68)
	return b, function(t: string)
		Canvas.setText(words, t)
	end
end

-- The gear.
function HudParts.gear(k: number): TextButton
	local b, s = button(76, 76, k)
	if Layers["v3-gear"] then
		Canvas.fit(s, "v3-gear", 38, 38, 76, 76)
	else
		for i = 0, 3 do -- four bars make eight teeth
			local tooth = Kit.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromHex("e8eef6"),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(38, 38),
				Size = UDim2.fromOffset(17, 70),
				Rotation = i * 45,
				ZIndex = 1,
				Parent = s.root,
			})
			Kit.corner(5).Parent = tooth
			Kit.stroke(4, Color3.fromHex(INK)).Parent = tooth
		end
		for i, d in { 50, 24 } do
			local disc = Kit.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromHex(if i == 1 then "e8eef6" else "5f86b8"),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(38, 38),
				Size = UDim2.fromOffset(d, d),
				ZIndex = 1 + i,
				Parent = s.root,
			})
			Kit.corner(d / 2).Parent = disc
			if i == 2 then
				Kit.stroke(4, Color3.fromHex(INK)).Parent = disc
			end
		end
	end
	return b
end

-- The weather in the corner with the time it has left. Returns a function that changes both.
function HudParts.weather(k: number): (TextButton, (string, string) -> ())
	local b, s = button(124, 128, k)
	local hs, holder = Canvas.group(s, 0, 0, 124, 96)
	local clock = Canvas.text(s, "", 62, 110, 34, WHITE, INK, 120)
	local shown = ""
	return b,
		function(id: string, left: string)
			if id ~= shown then
				shown = id
				holder:ClearAllChildren()
				Canvas.fit(hs, art("wx-" .. id, "wx-" .. id), 62, 48, 120, 96)
			end
			if clock.Text ~= left then
				Canvas.setText(clock, left)
			end
		end
end

local SKY: { [string]: string } = {
	sunny = "blue",
	rain = "deep",
	storm = "storm",
	fog = "grey",
	["golden-hour"] = "orange",
	["blood-moon"] = "red",
	aurora = "teal",
	meteor = "purple",
}

-- The card under the weather: what it does, how long it lasts, which rare fish are up. fish: what to draw of
-- them. Returns the card and its "Ends in" words.
HudParts.CARD = Vector2.new(491, 497)
function HudParts.weatherCard(
	weather: { id: string, name: string, effect: string },
	fish: { { id: string, name: string, rarity: string } },
	k: number,
	close: () -> ()
): (Frame, TextLabel)
	local w = HudParts.CARD.X
	local h = if #fish > 0 then HudParts.CARD.Y else 222
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Active = true,
		Size = UDim2.fromOffset(w * k, h * k),
	})
	local inside = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(w, h),
		Parent = f,
	}, { Kit.make("UIScale", { Scale = k }) })
	local s = Canvas.on(inside)
	local kind = SKY[weather.id] or "blue"
	Glossy.slab(s, "weather-" .. weather.id, 0, 0, w, h, Glossy.paint[kind], 30, 8)
	Canvas.fit(s, art("wx-" .. weather.id, "wx-" .. weather.id), 86, 44, 152, 132)
	Canvas.text(s, weather.name, 272, 46, 66, WHITE, INK, 230)
	Glossy.close(s, 409, 0, 80, 80, close)
	Glossy.slab(s, "big-ends", 96, 93, 302, 48, Glossy.paint.yellow, 24, 5)
	Canvas.fit(s, "hud-clock", 150, 117, 38, 38)
	local ends = Canvas.text(s, "Ends in 0:00", 274, 117, 36, WHITE, Glossy.line.yellow, 214)
	local long = math.min(450, Canvas.textW(weather.effect, 32) + 76)
	Glossy.slab(s, "big-effect", 249 - long / 2, 159, long, 43, Glossy.paint.purple, 22, 4)
	Canvas.text(s, weather.effect, 249, 180, 32, WHITE, Glossy.line.purple, 420)
	if #fish > 0 then
		Canvas.text(s, "Rare fish up now", 249, 232, 37, WHITE, INK, 450)
		for i, sp in fish do
			local look = Glossy.rarity[sp.rarity] or Glossy.rarity.Other
			local x = 30 + (i - 1) * 238
			Glossy.slab(s, "fish-" .. look.paint, x, 266, 213, 216, Glossy.paint[look.paint], 20, 6)
			Canvas.fit(s, sp.id, x + 106, 340, 186, 126)
			Canvas.text(s, sp.name, x + 106, 422, 30, WHITE, Glossy.line[look.paint] or INK, 204)
			local cw = Canvas.textW(sp.rarity, 34 * 0.72) + 34
			Glossy.chip(s, x + 106 - cw / 2, 459, 34, look.chip, sp.rarity)
		end
	end
	return f, ends
end

return table.freeze(HudParts)
