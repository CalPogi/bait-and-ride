--!strict
-- Robux store (board 4.11): Packs | Passes | Boosts | Coins | Pearls. Fish and rarities are never for sale.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-store.ps1 (Packs is newer), in board px.
-- Passes opens on the VIP hero card with the other passes in a 3 × 2 grid beside it; the other tabs
-- are one centred row of cards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local StoreData = require(ReplicatedStorage.Shared.Data.Store)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Store"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "3e2e26"
local SOFT = "4a3a32"
local PILL_INK = "22400f"
local TAG_INK = "7a1414"
local HERO_ID = "vip"
local SW_COL: { [string]: string } = {
	Common = "9a9a9a",
	Uncommon = "6ebe3c",
	Rare = "3c96dc",
	Epic = "b45ad2",
	Legendary = "f0b428",
	Mythic = "e66eaa",
}
-- name, icon layer
local TABS = {
	{ "Packs", "pack-starter" },
	{ "Passes", "bw-ico-ticket" },
	{ "Boosts", "bw-ico-boost" },
	{ "Coins", "bw-ico-coins" },
	{ "Pearls", "pearl" },
}

local function owns(p: Profile, item: StoreData.StoreItem): boolean
	return item.kind == "pass" and p.passes[item.id] == true
end

-- Price pill, or the Owned pill, on (x, y, w, h); clicking a price pill buys the item.
-- ts = price text size, mw = its max width
local function priceButton(
	s: Surface,
	p: Profile,
	item: StoreData.StoreItem,
	x: number,
	y: number,
	w: number,
	h: number,
	ts: number,
	mw: number
)
	local cx, ty = x + w / 2, y + h / 2
	if owns(p, item) then
		Canvas.opaque(s, "pill-owned", x, y, w, h)
		Canvas.pill(s, "check", h * 0.8, h * 0.74, "Owned", ts * 0.88, PILL_INK, cx, ty)
		return
	end
	local why = StoreData.blocked(p, item, os.time())
	if why or item.robloxId == 0 then
		local label = if not why
			then "Soon"
			elseif p.bought[item.id] then "Owned"
			else "Not available"
		Canvas.opaque(s, "pill-owned", x, y, w, h)
		Canvas.text(s, label, cx, ty, ts * 0.88, WHITE, PILL_INK, mw)
		return
	end
	Canvas.opaque(s, "pill-green-rivet", x, y, w, h)
	Canvas.text(s, `R$ {item.robux}`, cx, ty, ts, WHITE, PILL_INK, mw)
	Canvas.button(s, x, y, w, h, function()
		Actions.send(Remotes.BuyStore, item.id)
	end)
end

-- "Best seller" → "BEST", "SELLER" (first space splits into two lines; one word stays one line).
local function tagLines(tag: string): { string }
	return string.split(string.upper(tag), " ")
end

-- VIP hero card; x 214-571, y 235-815, content offsets measured from the board's hero (centre x 383.5)
local function hero(s: Surface, p: Profile, item: StoreData.StoreItem)
	local hx, hy, hw, hh = 214, 235, 357, 580
	local hc = hx + hw / 2
	Canvas.opaque(s, "vip-card", hx, hy, hw, hh)
	Canvas.fit(s, item.icon, hc, 372, 250, 180)
	Canvas.opaque(s, "gamepass-plank", hc - 117, 458, 235, 42)
	Canvas.text(s, "GAME PASS", hc, 479, 26, WHITE, "3e2818", 200)
	Canvas.opaque(s, "vip-banner", hc - 163, 505, 326, 98)
	Canvas.text(s, item.name, hc, 548, 66, "ffd84a", "6e1a34", 200)
	local meta = string.split((string.gsub(item.meta, ", ", ",\n", 1)), "\n")
	for i, line in meta do
		Canvas.text(s, line, hc, 633 + (i - 1) * 34, 30, INK)
	end
	priceButton(s, p, item, hc - 138, 728, 276, 64, 44, 200)
	if item.tag then
		local t = tagLines(item.tag)
		Canvas.opaque(s, "pin-best", hx - 15, hy - 10, 155, 109)
		Canvas.textRot(s, t[1], hx + 58, hy + 22, 26, WHITE, TAG_INK, -14)
		Canvas.textRot(s, t[2] or "", hx + 66, hy + 50, 26, WHITE, TAG_INK, -14)
	end
end

-- One 282×286 card at (x, y): tier ribbon, swatch, icon, name, two description lines, price, corner tag
local function card(s: Surface, p: Profile, item: StoreData.StoreItem, x: number, y: number)
	local cw, ch = 282, 286
	local mx = x + cw / 2
	local tier = item.rarity
	Canvas.opaque(s, if tier == "Mythic" then "card-mythic" else "card-paper", x, y, cw, ch)
	Canvas.tinted(s, "bw-swatch", x + 40, y + 52, cw - 80, 84, SW_COL[tier], 0.33)
	local rib = "rib-" .. string.lower(tier)
	if tier == "Mythic" then
		Canvas.opaque(s, rib, x, y, cw, 37)
	else
		Canvas.capped(s, rib, x, y, cw, 37)
	end
	Canvas.text(s, tier, mx, y + 18, 25, WHITE, "3c3434", cw - 80)
	Canvas.fit(s, item.icon, mx, y + 90, 175, 112)
	Canvas.text(s, item.name, mx, y + 153, 30, INK, nil, 250)
	local lines = Canvas.wrap(item.meta, 19, 250)
	for j = 1, math.min(2, #lines) do
		Canvas.text(s, lines[j], mx, y + 180 + 20 * (j - 1), 19, SOFT)
	end
	priceButton(s, p, item, mx - 104.5, y + 218, 209, 46, 33, 160)
	if item.tag then
		local tl = tagLines(item.tag)
		Canvas.opaque(s, "pin-one", x + 211, y + 17, 85, 60)
		if #tl == 2 then
			Canvas.textRot(s, tl[1], x + 254, y + 36, 20, WHITE, TAG_INK, 12)
			Canvas.textRot(s, tl[2], x + 252, y + 57, 20, WHITE, TAG_INK, 12)
		else
			local ps = 17
			while Canvas.textW(tl[1], ps) > 58 do
				ps -= 0.5
			end
			Canvas.textRot(s, tl[1], x + 253, y + 46, ps, WHITE, TAG_INK, 12)
		end
	end
end

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local tab = if ctx.args and ctx.args.tab then ctx.args.tab else "Packs"
	local profile: Profile? = nil

	-- panel and close button: same placement as the Shop
	Canvas.img(s, "shop-panel", 131, 80, 1399, 844)
	Canvas.fit(s, "close-button", 1480, 120, 128, 128)
	Canvas.button(s, 1416, 56, 128, 128, ctx.close)
	Canvas.titleSign(s, "hud-store", "Store", 830)

	-- the tabs, 60 high like the Surf Shack, 14 px apart, centred on x 830 between the title sign and the cards;
	-- the selected one is teal
	local tabW, tabH, tabY = 212, 60, 171
	local tx0 = 830 - (#TABS * tabW + (#TABS - 1) * 14) / 2
	local woods: { [string]: Frame } = {}
	local teals: { [string]: Frame } = {}
	local host: Frame
	local hs: Surface
	local function fill(p: Profile)
		host:ClearAllChildren()
		local items: { StoreData.StoreItem } = {}
		local heroItem: StoreData.StoreItem? = nil
		for _, item in StoreData.items do
			if item.tab == tab then
				if tab == "Passes" and item.id == HERO_ID then
					heroItem = item
				else
					table.insert(items, item)
				end
			end
		end
		if heroItem then
			hero(hs, p, heroItem)
		end
		-- Passes: 3×2 beside the hero. Other tabs: one row, centred on the panel (x 830) and y 382.
		-- ponytail: no paging; the data has at most 6 cards a tab. Page or scroll if a tab outgrows its slots.
		local n = #items
		local x0 = 830 - (n * 282 + (n - 1) * 16) / 2
		for i, item in items do
			if tab == "Passes" then
				card(hs, p, item, 587 + (i - 1) % 3 * 298, 235 + (i - 1) // 3 * 294)
			else
				card(hs, p, item, x0 + (i - 1) * 298, 382)
			end
		end
	end
	local function pick(name: string)
		tab = name
		for _, t in TABS do
			teals[t[1]].Visible = t[1] == name
			woods[t[1]].Visible = t[1] ~= name
		end
		if profile then
			fill(profile)
		end
	end
	for ti, t in TABS do
		local tx = tx0 + (ti - 1) * (tabW + 14)
		local name = t[1]
		for _, sel in { false, true } do
			local g, f = Canvas.group(s, tx, tabY, tabW, tabH)
			Canvas.capped(g, if sel then "sf-tab-teal" else "sf-tab-wood", tx, tabY, tabW, tabH)
			Canvas.pill(
				g,
				t[2],
				54,
				50,
				name,
				36,
				if sel then "04262c" else "3e3430",
				tx + tabW / 2,
				tabY + tabH / 2
			)
			if sel then
				teals[name] = f
			else
				woods[name] = f
			end
		end
		Canvas.button(s, tx, tabY, tabW, tabH, function()
			pick(name)
		end)
	end

	-- the cards, redrawn on every tab change and profile update
	hs, host = Canvas.group(s, 0, 0, 1672, 941)

	-- tip plank (board: x 340-1330, y about 832-893)
	Canvas.opaque(s, "tip-plank", 338, 834, 994, 58)
	Canvas.fit(s, "bw-starfish", 440, 863, 52, 52)
	Canvas.text(s, "Tip:", 472, 862, 28, WHITE, "3e2a1e", 80, "left")
	Canvas.text(
		s,
		"Passes are forever. Fish and rarities are never for sale.",
		472 + Canvas.textW("Tip:", 28) + 12,
		863,
		25,
		"3e2a1e",
		nil,
		760,
		"left"
	)

	pick(tab)
	return {
		render = function(p: Profile)
			profile = p
			fill(p)
		end,
	}
end

return Screen
