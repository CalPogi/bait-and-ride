--!strict
-- Catch reveal (board 1.5): pop-up for new species and Rare+ catches, with weigh-in, value and
-- Place / Sell / Keep. args = { item, value, isNew, isBest }.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-reveal.ps1, in board px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

local Screen = {}
Screen.title = "Nice catch!"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "1c1410"
local BROWN = "3e2818"

function Screen.build(ctx)
	local args = ctx.args
	local item = args.item
	local species = Fish.byId[item.speciesId]
	local rarity = string.upper(species.rarity)
	local s = Canvas.on(ctx.body)

	-- golden light behind the pop-up
	Canvas.shine(s, 835, 470, 830, 508)

	-- frame, hanging sign + title + wave, close button
	Canvas.opaque(s, "rv-frame", 288, 178, 1093, 671)
	-- sparkles go over the frame like the mock (two sit on its rim)
	Canvas.glint(s, 465, 135, 40)
	Canvas.glint(s, 1210, 125, 40)
	Canvas.glint(s, 262, 448, 52)
	Canvas.glint(s, 1412, 393, 34)
	Canvas.glint(s, 1420, 515, 54)
	Canvas.opaque(s, "rv-sign", 532, 0, 616, 273)
	Canvas.text(
		s,
		if args.isNew then "New species!" else rarity .. "!",
		836,
		191,
		66,
		WHITE,
		BROWN,
		520
	)
	Canvas.img(s, "title-wave", 668, 222, 340, 36)
	Canvas.fit(s, "close-button", 1334, 209, 154, 154)
	Canvas.button(s, 1257, 132, 154, 154, ctx.close)

	-- photo card (left), tilted -2.6 deg around (565, 427): water + fish behind the card's window
	local g1 = Canvas.group(s, 365, 277, 400, 300, { Rotation = -2.6 })
	Canvas.img(g1, "rv-water", 565 - 185, 427 - 140, 370, 280)
	Canvas.fitOpaque(g1, item.speciesId, 568, 432, 230, 204)
	Canvas.opaque(s, "rv-card", 356, 260, 427, 412)
	-- tags: HUGE (any non-Normal size) tilted -8 (mock -10), NEW tilted +8
	if item.sizeId ~= "Normal" then
		local size = string.upper(item.sizeId)
		Canvas.opaque(s, "rv-huge", 379, 263, 175, 102)
		Canvas.textRot(
			s,
			size,
			466,
			313,
			Canvas.rowSize({ size }, 44, Canvas.textW("HUGE", 44)),
			WHITE,
			BROWN,
			-10
		)
	end
	if args.isNew then
		Canvas.opaque(s, "rv-new", 601, 283, 142, 77)
		Canvas.textRot(s, "NEW", 672, 313, 40, WHITE, "6b1410", 8)
	end
	-- name + rarity/zone on the cream strip, tilted with the card around (569, 466)
	local g2 = Canvas.group(s, 399, 266, 340, 400, { Rotation = -2.6 })
	Canvas.text(g2, species.name, 569, 581, 46, INK, nil, 230)
	local rule = Instance.new("Frame")
	rule.BackgroundColor3 = Color3.fromHex("7a6a58")
	rule.BorderSizePixel = 0
	rule.Position = UDim2.fromOffset(484 - 399, 609 - 266)
	rule.Size = UDim2.fromOffset(170, 2)
	rule.ZIndex = 2
	rule.Parent = g2.root
	Canvas.text(g2, `{rarity}  ·  {species.zone}`, 569, 633, 25, INK, nil, 215)

	-- facts (right): brown label plank + cream value plaque, 3 rows
	local px, pw, vx, vw, rh, top = 797, 262, 1055, 259, 78, 316
	local weight = Format.weight(item.weightKg)
		.. (if args.isBest and not args.isNew then " ★" else "")
	local sells = Format.short(args.value)
	local rows = {
		{ ico = "rv-ico-scale", label = "WEIGH-IN", value = weight },
		{ ico = "rv-ico-stack", label = "SELLS FOR", value = sells, coin = "rv-ico-coin" },
		{ ico = "rv-ico-dna", label = "MUTATION", value = item.mutation or "None" },
	}
	local ls = Canvas.rowSize({ rows[1].label, rows[2].label, rows[3].label }, 34, 158)
	local vs = Canvas.rowSize({ rows[1].value, rows[2].value, rows[3].value }, 50, 165)
	for i, q in rows do
		local ry = top + (i - 1) * 100
		local rc = ry + rh / 2 + 2
		Canvas.opaque(s, "rv-plank", px, ry, pw, rh)
		Canvas.opaque(s, "rv-plaque", vx, ry, vw, rh)
		Canvas.iconH(s, q.ico, px + 58, ry + rh / 2, 54, 62)
		Canvas.text(s, q.label, px + 90, rc, ls, WHITE, BROWN, 0, "left")
		local vc = vx + vw / 2
		if q.coin then
			local iw = 56 * Canvas.aspect(q.coin)
			local x0 = vc - (iw + 12 + Canvas.textW(q.value, vs)) / 2
			Canvas.iconH(s, q.coin, x0 + iw / 2, ry + rh / 2, 56, 70)
			Canvas.text(s, q.value, x0 + iw + 12, rc, vs, "4fd23a", "14451a", 0, "left")
		else
			Canvas.text(s, q.value, vc, rc, vs, INK, nil, 200)
		end
	end

	-- buttons across the foot: Place / Sell / Keep
	local btns = {
		{ art = "rv-btn-orange", label = "Place", x = 392, w = 288, ink = "7a2f00" },
		{ art = "rv-btn-green", label = "Sell", x = 705, w = 277, ink = "14451a" },
		{ art = "rv-btn-cream", label = "Keep", x = 1008, w = 280, ink = "4a2c14" },
	}
	local actions: { () -> () } = {
		function()
			Actions.send(Remotes.PlaceFish, item.uid)
			ctx.close()
		end,
		function()
			Actions.send(Remotes.SellFish, { item.uid })
			ctx.close()
		end,
		ctx.close,
	}
	for i, b in btns do
		Canvas.capped(s, b.art, b.x, 685, b.w, 95)
		Canvas.text(s, b.label, b.x + b.w / 2, 735, 52, WHITE, b.ink, 0)
		Canvas.button(s, b.x, 685, b.w, 95, actions[i])
	end
	return {}
end

return Screen
