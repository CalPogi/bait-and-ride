--!strict
-- Rod & Bait shop (board 4.8 / 4.9). Buy only; tabs Rods | Bait | Rides; wallet top-right.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-shop.ps1 (approved 2026-12-15), in board px.
-- The mock shows the Rods tab; Bait and Rides cards reuse its card numbers. args.tab picks the tab.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type Item = {
	tier: string,
	icon: string,
	name: string,
	meta: string,
	pill: string,
	text: string,
	buy: (() -> ())?,
}

local Screen = {}
Screen.title = "Rod & Bait"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "3e2e26"
local SOFT = "5a4a42"

local TABS = { { "Rods", "bw-ico-rod" }, { "Bait", "bait-shrimp" }, { "Rides", "bw-ico-surf" } }
local TIERS9 =
	{ "Common", "Common", "Uncommon", "Uncommon", "Rare", "Rare", "Epic", "Epic", "Legendary" }
local TIERS10 = {
	"Common",
	"Common",
	"Uncommon",
	"Uncommon",
	"Rare",
	"Rare",
	"Epic",
	"Epic",
	"Epic",
	"Legendary",
}
local TIERS8 =
	{ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Legendary", "Mythic", "Mythic" }
local SWATCH = {
	Common = "9a9a9a",
	Uncommon = "6ebe3c",
	Rare = "3c96dc",
	Epic = "b45ad2",
	Legendary = "f0b428",
	Mythic = "e66eaa",
}

-- Card grid: 5 columns 252.3 apart from x 333, cards 244×276, rows at y 254 and 254 + 276 + 8.3.
local PITCH, CARD_W, CH = 252.3, 244, 276
local ROW_Y = { 254, 254 + CH + (PITCH - CARD_W) }
local RIB_W, PILL_W = 240, 201

local function decode(v: unknown): { [string]: number }
	local out = {}
	if typeof(v) == "string" then
		for id, n in string.gmatch(v, "([%w%-]+):(%d+)") do
			out[id] = tonumber(n) :: number
		end
	end
	return out
end

-- Re-centres an icon + text pill (Canvas.pill) on cx after its text changed.
function Screen.setPill(
	label: TextLabel,
	icon: ImageLabel,
	iw: number,
	size: number,
	t: string,
	cx: number,
	gap: number
)
	local x0 = cx - (iw + gap + Canvas.textW(t, size)) / 2
	icon.Position = UDim2.fromOffset(x0 + iw / 2 - icon.Size.X.Offset / 2, icon.Position.Y.Offset)
	label:SetAttribute("cx", x0 + iw + gap)
	Canvas.setText(label, t)
end

-- The shop's cards for one tab, in grid order, from the player's profile.
local function items(kind: string, p: Profile): ({ Item }, boolean)
	local out: { Item } = {}
	local function priced(price: number, afford: boolean, text: string?): (string, string)
		return if afford then "pill-green" else "pill-grey", text or Format.short(price)
	end
	if kind == "Rods" then
		for i, rod in Gear.rods do
			local it: Item = {
				tier = TIERS9[i],
				icon = rod.id,
				name = rod.name,
				meta = `{Format.distance(rod.reachKm * 1000)} reach   |   `
					.. (if rod.luck > 0 then `+{math.floor(rod.luck * 100)}% luck` else "starter"),
				pill = "pill-owned",
				text = "Owned",
			}
			if not p.ownedRods[rod.id] then
				it.pill, it.text = priced(rod.price, p.coins >= rod.price)
				it.buy = function()
					Actions.send(Remotes.Buy, "rod", rod.id)
				end
			end
			table.insert(out, it)
		end
		return out, true
	elseif kind == "Bait" then
		local stock = decode(ReplicatedStorage:GetAttribute("BaitStock"))
		local bought = decode((Players.LocalPlayer :: Player):GetAttribute("BaitBought"))
		for i, bait in Gear.baits do
			local have = if bait.infinite then "∞" else tostring(p.bait[bait.id] or 0)
			local it: Item = {
				tier = TIERS10[i],
				icon = bait.id,
				name = bait.name,
				meta = (if bait.luck > 0
					then `+{math.floor(bait.luck * 100)}% luck`
					else "No bonus") .. `   |   you have {have}`,
				pill = "pill-owned",
				text = "Free",
			}
			if not bait.infinite then
				local packs = math.max(0, (stock[bait.id] or 0) - (bought[bait.id] or 0))
				local price = bait.price * Gear.BAIT_PACK
				it.pill, it.text = priced(
					price,
					packs > 0 and p.coins >= price,
					if packs > 0 then `{Format.short(price)} x10` else "Restocking"
				)
				it.buy = function()
					Actions.send(Remotes.Buy, "bait", bait.id, 1)
				end
			end
			table.insert(out, it)
		end
	else
		for i, ride in Gear.rides do
			local it: Item = {
				tier = TIERS8[i],
				icon = ride.id,
				name = ride.name,
				meta = if i == 1
					then "Starter   |   ramp coins x1"
					else `Ramp coins x{ride.rampMult}`,
				pill = "pill-owned",
				text = "Owned",
			}
			if not p.ownedRides[ride.id] then
				it.pill, it.text = priced(ride.price, p.coins >= ride.price)
				it.buy = function()
					Actions.send(Remotes.Buy, "ride", ride.id)
				end
			end
			table.insert(out, it)
		end
	end
	return out, false
end

-- One card at grid slot k (0-based), the mock's loop body.
local function drawCard(gs: Canvas.Surface, k: number, it: Item)
	local mx = 333 + (k % 5) * PITCH
	local x, y = mx - CARD_W / 2, ROW_Y[k // 5 + 1]
	Canvas.opaque(gs, "card-paper", x, y, CARD_W, CH)
	Canvas.tinted(gs, "bw-swatch", x + 34, y + 62, CARD_W - 68, 92, SWATCH[it.tier], 0.33)
	Canvas.opaque(gs, "rib-" .. string.lower(it.tier), mx - RIB_W / 2, y, RIB_W, 47)
	Canvas.text(gs, it.tier, mx, y + 24, 28, WHITE, "3c3434", RIB_W - 74)
	Canvas.fit(gs, it.icon, mx, y + 100, 180, 108)
	Canvas.text(gs, it.name, mx, y + 164, 27, INK, nil, 222)
	Canvas.text(gs, it.meta, mx, y + 196, 17, SOFT, nil, 222)
	local bx, by = mx - PILL_W / 2, y + 218
	Canvas.opaque(gs, it.pill, bx, by, PILL_W, 45)
	-- pill content: icon, 12 px gap, text, centred on the pill as one unit
	if it.pill == "pill-owned" then
		Canvas.pill(gs, "check", 38, 34, it.text, 29, "22400f", mx, by + 23)
	elseif it.pill == "pill-green" then
		local size = Canvas.rowSize({ it.text }, 32, PILL_W - 24 - 12 - 40)
		Canvas.pill(gs, "bw-ico-coin", 40, 40, it.text, size, "22400f", mx, by + 23)
	else
		local size = Canvas.rowSize({ it.text }, 32, PILL_W - 24 - 12 - 36)
		Canvas.pill(gs, "bw-ico-lock", 36, 38, it.text, size, "3e3430", mx, by + 22)
	end
	local buy = it.buy
	if buy then
		Canvas.button(gs, bx, by, PILL_W, 45, buy)
	end
end

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local kind = "Rods"
	for _, t in TABS do
		if ctx.args and ctx.args.tab == t[1] then
			kind = t[1]
		end
	end
	local profile: Profile? = nil

	-- panel, title sign (icon + title centred as one unit, wave under the title), close button
	Canvas.img(s, "shop-panel", 131, 80, 1399, 844)
	Canvas.img(s, "title-sign", 575, 3, 509, 170)
	Canvas.pill(s, "bw-ico-shop", 88, 88, "Rod & Bait", 60, "3e2818", 830, 96, 12)
	Canvas.img(s, "title-wave", 880 - 105, 124, 210, 28)
	Canvas.fit(s, "close-button", 1480, 120, 128, 128)
	Canvas.button(s, 1416, 56, 128, 128, ctx.close)

	-- cards: filled from the profile (render) into one group, cleared on every refill
	local _, grid = Canvas.group(s, 200, 250, 1275, 575)
	local gs = Canvas.on(grid, 200, 250)
	local function fill()
		grid:ClearAllChildren()
		local p = profile
		if not p then
			return
		end
		local list, soon = items(kind, p)
		for k, it in list do
			drawCard(gs, k - 1, it)
		end
		if soon then
			-- "more rods" card: same cell and size as every card, next slot
			local k = #list
			local ex, ey = 333 + (k % 5) * PITCH, ROW_Y[k // 5 + 1]
			Canvas.opaque(gs, "card-empty", ex - CARD_W / 2, ey, CARD_W, CH)
			Canvas.fit(gs, "card-empty-glyph", ex + 3, ey + 74, 117, 67)
			for _, ln in { { "More rods arrive", 136 }, { "with each", 165 }, { "update.", 194 } } do
				Canvas.text(
					gs,
					ln[1] :: string,
					ex + 2,
					ey + (ln[2] :: number),
					25,
					"5a483c",
					nil,
					186
				)
			end
		end
	end

	-- tabs: 246×80 at y 166, 14 apart; an active (teal) and an inactive (wood) copy, one shown
	local on: { Frame } = {}
	local off: { Frame } = {}
	local function pick(name: string)
		kind = name
		for i, t in TABS do
			on[i].Visible = t[1] == name
			off[i].Visible = t[1] ~= name
		end
		fill()
	end
	for i, t in TABS do
		local x = 234 + (i - 1) * 260
		local ts, tf = Canvas.group(s, x, 166, 246, 80)
		Canvas.opaque(ts, "tab-teal", x, 166, 246, 80)
		Canvas.pill(ts, t[2], 66, 62, t[1], 40, "04262c", x + 123, 206)
		on[i] = tf
		local ws, wf = Canvas.group(s, x, 166, 246, 80)
		Canvas.opaque(ws, "tab-wood", x, 166, 246, 80)
		Canvas.pill(ws, t[2], 66, 62, t[1], 40, "3e3430", x + 123, 206)
		off[i] = wf
		Canvas.button(s, x, 166, 246, 80, function()
			pick(t[1])
		end)
	end

	-- wallet plank: coin + 12 px gap + amount centred as one unit
	Canvas.img(s, "wallet-plank", 1097, 152, 328, 83)
	local walletText, walletCoin =
		Canvas.pill(s, "bw-ico-coin", 62, 62, "0", 46, "2e1e16", 1262, 193, 12)

	-- tip plank
	Canvas.drawW(s, "tip-plank", 283, 829, 1104)
	Canvas.fit(s, "bw-starfish", 360, 858, 56, 56)
	Canvas.text(s, "Tip:", 394, 857, 28, WHITE, "3e2a1e", 80, "left")
	Canvas.text(
		s,
		"Buy here, equip from your Bag. Longer reach catches rarer fish!",
		456,
		858,
		25,
		"3e2a1e",
		nil,
		880,
		"left"
	)

	pick(kind)

	local function render(p: Profile)
		profile = p
		Screen.setPill(walletText, walletCoin, 62, 46, Format.short(p.coins), 1262, 12)
		fill()
	end
	local lastStock = nil
	local function tick()
		local st = ReplicatedStorage:GetAttribute("BaitStock")
		if kind == "Bait" and st ~= lastStock and profile then
			lastStock = st
			fill()
		end
	end
	return { render = render, tick = tick }
end

return Screen
