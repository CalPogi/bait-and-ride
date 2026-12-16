--!strict
-- Surf Shack (board 4.10): rides, buy only.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-surf.ps1 (approved 2026-12-15), in board px.
-- The Skins tab is drawn as in the mock but inert: the game has no skins data yet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)
local Shop = require(script.Parent.Shop)

type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Surf Shack"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local BROWN = "3e2818"

-- per ride, in Gear.rides order: card colour, rarity, ribbon-stroke colour, picture layer
local STYLE = {
	{ "grey", "Common", "3a3a3a", "sf-ride-body" },
	{ "green", "Uncommon", "1f5a12", "sf-ride-skim" },
	{ "blue", "Rare", "0e3a73", "sf-ride-surf" },
	{ "purple", "Epic", "3a1a63", "sf-ride-padd" },
	{ "gold", "Legendary", "6b4300", "sf-ride-wake" },
	{ "gold", "Legendary", "6b4300", "sf-ride-skis" },
	{ "pink", "Mythic", "7a1f4a", "sf-ride-jet" },
	{ "pink", "Mythic", "7a1f4a", "sf-ride-hydro" },
}

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local profile: Profile? = nil

	-- panel, title sign (icon + title centred as one unit, wave under the title), close button
	Canvas.opaque(s, "shop-panel", 118, 95, 1432, 818)
	Canvas.img(s, "title-sign", 834 - 254.5, 3, 509, 170)
	Canvas.pill(s, "sf-ic-board", 84 * 188 / 236, 84, "Surf Shack", 62, BROWN, 834, 96, 14)
	Canvas.img(s, "title-wave", 834 + (84 * 188 / 236 + 14) / 2 - 80, 126, 160, 24)
	Canvas.fit(s, "close-button", 1494, 128, 128, 128)
	Canvas.button(s, 1430, 64, 128, 128, ctx.close)

	-- cards 4x2 from y 260, 310.75 × 279, gap 12; filled from the profile into one group
	local cw, chh, gap, c0y = 310.75, 279, 12, 260
	local rides = Gear.rides
	local rarities, names, ramps, prices = {}, {}, {}, {}
	for i, ride in rides do
		table.insert(rarities, STYLE[i][2])
		table.insert(names, ride.name)
		table.insert(ramps, `Ramp coins x{ride.rampMult}`)
		table.insert(prices, Format.short(ride.price))
	end
	local rs = Canvas.rowSize(rarities, 30, 190)
	local ns = Canvas.rowSize(names, 32, 270)
	local ps = Canvas.rowSize(ramps, 22, 270)
	local bs = Canvas.rowSize(prices, 32, 150)
	local picH, btnH = 98, 52
	local _, grid = Canvas.group(s, 193, c0y, 4 * cw + 3 * gap, 2 * chh + gap)
	local gs = Canvas.on(grid, 193, c0y)
	local function fill()
		grid:ClearAllChildren()
		local p = profile
		if not p then
			return
		end
		for i, ride in rides do
			local q = STYLE[i]
			local cx0 = 193 + ((i - 1) % 4) * (cw + gap)
			local cy0 = c0y + ((i - 1) // 4) * (chh + gap)
			local mid = cx0 + cw / 2
			-- ribbon (74 source rows) and rim (26) keep their scale, the cream middle stretches
			Canvas.stacked(gs, "sf-card-" .. q[1], cx0, cy0, cw, chh, 74, 26)
			Canvas.text(gs, q[2], mid, cy0 + 26, rs, WHITE, q[3], 0)
			Canvas.iconH(gs, q[4], mid, cy0 + 103, picH, cw - 36)
			Canvas.text(gs, ride.name, mid, cy0 + 167, ns, INK, nil, 0)
			Canvas.text(gs, ramps[i], mid, cy0 + 195, ps, "4a3a2e", nil, 0)
			local by, bw = cy0 + 215, cw - 36
			local bc = by + btnH / 2 + 1
			Canvas.capped(
				gs,
				"sf-btn-"
					.. (
						if p.ownedRides[ride.id]
							then "owned"
							elseif p.coins >= ride.price then "buy"
							else "locked"
					),
				cx0 + 18,
				by,
				bw,
				btnH
			)
			if p.ownedRides[ride.id] then
				Canvas.pill(
					gs,
					"sf-ic-check",
					38 * Canvas.aspect("sf-ic-check"),
					38,
					"Owned",
					bs,
					"1f4d10",
					mid,
					bc,
					12
				)
			else
				local afford = p.coins >= ride.price
				local icon, ih =
					if afford then "sf-ic-coin" else "sf-ic-lock", if afford then 46 else 44
				Canvas.pill(
					gs,
					icon,
					ih * Canvas.aspect(icon),
					ih,
					prices[i],
					bs,
					if afford then "1f4d10" else "3a3a3a",
					mid,
					bc,
					12
				)
				Canvas.button(gs, cx0 + 18, by, bw, btnH, function()
					Actions.send(Remotes.Buy, "ride", ride.id)
				end)
			end
		end
	end

	-- toolbar: tabs (active teal, inactive wood) and the coin balance plank, one row 186..248
	local ty, th = 186, 62
	Canvas.capped(s, "sf-tab-teal", 193, ty, 250, th)
	Canvas.pill(
		s,
		"sf-ic-board",
		54 * Canvas.aspect("sf-ic-board"),
		54,
		"Rides",
		36,
		"0b4a52",
		318,
		ty + th / 2 + 1,
		10
	)
	Canvas.capped(s, "sf-tab-wood", 455, ty, 240, th)
	Canvas.pill(s, "sf-ic-ring", 52, 52, "Skins", 36, BROWN, 575, ty + th / 2 + 1, 10)
	Canvas.capped(s, "sf-coin-plank", 1172, ty, 300, th)
	local coinW = 46 * Canvas.aspect("sf-ic-coin")
	local walletText, walletCoin =
		Canvas.pill(s, "sf-ic-coin", coinW, 46, "0", 36, BROWN, 1322, ty + th / 2 + 1, 12)

	-- hint plank on the panel's bottom frame: star + text centred as one unit
	local hy, hint, hs =
		842, "Buy rides here, equip them from your Bag. A fish tows you on your ride.", 24
	local siw = 34 * Canvas.aspect("sf-ic-star")
	local blk = siw + 12 + Canvas.textW(hint, hs)
	local hw = blk + 2 * (44 + 14)
	Canvas.capped(s, "sf-hint", 832.5 - hw / 2, hy, hw, 46)
	local bx0 = 832.5 - blk / 2
	Canvas.fit(s, "sf-ic-star", bx0 + siw / 2, hy + 23, siw, 34)
	Canvas.text(s, hint, bx0 + siw + 12, hy + 23, hs, BROWN, nil, 0, "left")

	return {
		render = function(p: Profile)
			profile = p
			Shop.setPill(walletText, walletCoin, coinW, 36, Format.short(p.coins), 1322, 12)
			fill()
		end,
	}
end

return Screen
