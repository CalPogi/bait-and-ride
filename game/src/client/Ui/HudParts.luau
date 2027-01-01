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
local ROPE, ROPE_DARK = Color3.fromHex("e0a84f"), Color3.fromHex("5a3510")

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

local function rope(s: Surface, x: number)
	local function piece(y: number, w: number, h: number, radius: number)
		local f = Kit.make("Frame", {
			BackgroundColor3 = ROPE,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x - w / 2, y),
			Size = UDim2.fromOffset(w, h),
			ZIndex = 1,
			Parent = s.root,
		})
		Kit.corner(radius).Parent = f
		Kit.stroke(3, ROPE_DARK).Parent = f
	end
	piece(-70, 11, 78, 2)
	piece(-12, 24, 22, 10) -- the knot
end

-- A sign hanging from two ropes, its picture breaking out at the left. Its top edge is the plank's: the ropes
-- run up out of the button, past the top of the screen.
HudParts.SIGN = Vector2.new(208, 106)
function HudParts.sign(text: string, icon: string, kind: string, k: number): TextButton
	local w, h = HudParts.SIGN.X, HudParts.SIGN.Y
	local b, s = button(w, h, k)
	local name = "sign-" .. string.lower(text)
	if Layers["v3-" .. name] then
		Canvas.opaque(s, "v3-" .. name, 0, -70, w, h + 70)
	else
		rope(s, 44)
		rope(s, 168)
		s.z = 1
		Glossy.slab(s, name, 4, 0, w - 8, h - 4, Glossy.paint[kind], 26, 9)
		Canvas.fit(s, icon, 46, 46, 104, 104)
	end
	Canvas.text(s, text, 146, 50, 43, WHITE, INK, 108)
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
	storm = "violet",
	fog = "grey",
	["golden-hour"] = "orange",
	["blood-moon"] = "red",
	aurora = "teal",
	meteor = "purple",
}

-- The card under the weather: what it does, how long it lasts, which rare fish are up. fish: what to draw of
-- them. Returns the card and its "Ends in" words.
HudParts.CARD = Vector2.new(490, 500)
function HudParts.weatherCard(
	weather: { id: string, name: string, effect: string },
	fish: { { id: string, name: string, rarity: string } },
	k: number,
	close: () -> ()
): (Frame, TextLabel)
	local w = HudParts.CARD.X
	local h = if #fish > 0 then HudParts.CARD.Y else 232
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
	Canvas.fit(s, art("wx-" .. weather.id, "wx-" .. weather.id), 76, 44, 148, 130)
	Canvas.text(s, weather.name, 276, 50, 58, WHITE, INK, 250)
	Glossy.slab(s, "close", 408, 14, 70, 66, Glossy.paint.red, 18, 6)
	Canvas.text(s, "X", 443, 45, 46, WHITE, INK)
	Canvas.button(s, 400, 6, 86, 82, close)
	Glossy.slab(s, "ends", 95, 98, 300, 54, Glossy.paint.yellow, 26, 5)
	local ends = Canvas.text(s, "Ends in 0:00", 245, 123, 36, WHITE, INK, 270)
	Canvas.text(s, weather.effect, 245, 188, 36, "ffe14d", INK, 450)
	if #fish > 0 then
		Canvas.text(s, "Rare fish up now", 245, 236, 36, WHITE, INK, 450)
		for i, sp in fish do
			local look = Glossy.rarity[sp.rarity] or Glossy.rarity.Other
			local x = 18 + (i - 1) * 232
			Glossy.slab(s, "fish-" .. look.paint, x, 264, 222, 216, Glossy.paint[look.paint], 20, 6)
			Canvas.fit(s, sp.id, x + 111, 336, 196, 128)
			Canvas.text(s, sp.name, x + 111, 418, 30, WHITE, INK, 210)
			local cw = Canvas.textW(sp.rarity, 34 * 0.72) + 34
			Glossy.chip(s, x + 111 - cw / 2, 451, 34, look.chip, sp.rarity)
		end
	end
	return f, ends
end

return table.freeze(HudParts)
