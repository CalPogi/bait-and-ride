--!strict
-- Robux store: Packs | Passes | Boosts | Pearls | Coins. Fish and rarities are never for sale.
-- The look is the design board's 15.14 (passes) and 15.21 (packs), in the px of those pictures
-- (assets/art/ui/generated); the pieces are in Ui/Glossy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local StoreData = require(ReplicatedStorage.Shared.Data.Store)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)
local Prices = require(script.Parent.Parent.Prices)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface
type Item = StoreData.StoreItem

local Screen = {}
Screen.title = "Store"
Screen.canvas = true

local WHITE, INK = "ffffff", Glossy.INK
local GOLD, GOLD_INK = "ffd83a", "7a3d00"
local ROBUX = utf8.char(0xE002) -- Roblox draws its own Robux sign for this character
-- name, icon layer
local TABS = {
	{ "Packs", "pack-starter" },
	{ "Passes", "bw-ico-ticket" },
	{ "Boosts", "bw-ico-boost" },
	{ "Pearls", "pearl" },
	{ "Coins", "coins-pouch" },
}
-- The colour of a card. Packs and passes have their own, the rest follows the tab.
local COLORS: { [string]: string } = {
	["starter-pack"] = "blue",
	["kraken-pack"] = "violet",
	["lucky-pack"] = "leaf",
	vip = "yellow",
	["2x-coins"] = "orange",
	["lucky-charm"] = "leaf",
	["auto-collect"] = "teal",
	["bigger-bag"] = "purple",
	["fast-reel"] = "blue",
	["boost-luck"] = "leaf",
	["boost-weight"] = "purple",
	["golden-lures"] = "orange",
}
local TAB_COLORS: { [string]: string } = { Pearls = "pink", Coins = "orange" }

-- The list beside the tabs, in the pictures' px.
local X, Y, W, H = 396, 232, 972, 564
local GAP = 14

local function color(item: Item): string
	return COLORS[item.id] or TAB_COLORS[item.tab] or "blue"
end

local function owns(p: Profile, item: Item): boolean
	return if item.kind == "pass" then p.passes[item.id] == true else p.bought[item.id] == true
end

-- The green price button, or what is there instead of it.
local function buy(s: Surface, p: Profile, item: Item, x: number, y: number, w: number, h: number)
	if owns(p, item) then
		Glossy.button(s, x, y, w, h, "grey", "Owned")
	elseif StoreData.blocked(p, item, os.time()) then
		Glossy.button(s, x, y, w, h, "grey", "Gone")
	elseif item.robloxId == 0 then
		Glossy.button(s, x, y, w, h, "grey", "Soon")
	else
		Glossy.button(s, x, y, w, h, "green", `{ROBUX} {Prices.of(item)}`, function()
			Actions.send(Remotes.BuyStore, item.id)
		end)
	end
end

-- "6d 12h", or "5h 20m" on the last day.
local function left(seconds: number): string
	local m = math.max(0, math.floor(seconds / 60))
	if m >= 1440 then
		return `{m // 1440}d {m % 1440 // 60}h`
	end
	return `{m // 60}h {m % 60}m`
end

-- The wide pack on top: its picture at the left, what is inside in a row, the price at the right.
local function hero(s: Surface, p: Profile, item: Item, y: number)
	local h = 250
	local inside = Glossy.card(s, "card-" .. item.id, X, y, W, h, color(item), 0.18, 0.55)
	Canvas.fit(inside, item.icon, X + 176, y + 138, 290, 210)
	Canvas.text(s, item.name, X + 612, y + 62, 84, GOLD, GOLD_INK, 620)
	for i, r in item.grants or {} do
		Glossy.bubble(s, X + 388 + (i - 1) * 106, y + 156, 46, r.icon, r.label)
	end
	buy(s, p, item, X + W - 196, y + 138, 180, 88)
	if item.tag then
		Glossy.ribbon(s, X, y + 14, item.tag)
	end
end

-- Half as wide: name on top, picture, what is inside in small bubbles, price.
local function pack(s: Surface, p: Profile, item: Item, x: number, y: number, w: number)
	local h = 300
	local inside = Glossy.card(s, "card-" .. item.id, x, y, w, h, color(item), 0.3, 0.6)
	Canvas.fit(inside, item.icon, x + 118, y + 178, 200, 190)
	local burst = item.tag and string.sub(item.tag, 1, 1) == "-"
	Canvas.text(
		s,
		item.name,
		x + w / 2 + (if burst then -8 else 62),
		y + 42,
		52,
		WHITE,
		INK,
		w - 150
	)
	for i, r in item.grants or {} do
		Glossy.bubble(s, x + w - 228 + (i - 1) * 90, y + 132, 37, r.icon, r.label)
	end
	buy(s, p, item, x + w - 236, y + h - 92, 218, 74)
	if item.endsAt then
		Canvas.pill(
			s,
			"hud-clock",
			30,
			30,
			left(item.endsAt - os.time()),
			30,
			INK,
			x + 118,
			y + h - 34
		)
	elseif item.tag and burst then
		Glossy.burst(s, x + w - 48, y + 44, 48, item.tag)
	elseif item.tag then
		Glossy.ribbon(s, x, y + 14, item.tag)
	end
end

-- One of three in a row.
local function card(s: Surface, p: Profile, item: Item, x: number, y: number, w: number, h: number)
	local inside = Glossy.card(s, "card-" .. color(item), x, y, w, h, color(item), 0.5, 0.35)
	local low = if h < 300 then 0.1 else 0 -- flat cards: the words move up to make room for the button
	Canvas.fit(inside, item.icon, x + w / 2, y + h * (0.29 - low * 0.4), w * 0.66, h * 0.42)
	Canvas.text(s, item.name, x + w / 2, y + h * (0.58 - low * 0.6), 44, WHITE, INK, w - 20)
	Canvas.text(s, item.meta, x + w / 2, y + h * (0.69 - low * 0.35), 28, WHITE, INK, w - 24)
	buy(s, p, item, x + 34, y + h - 74, w - 68, 62)
	if item.tag then
		Glossy.ribbon(s, x, y + 14, item.tag)
	end
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local tab = if ctx.args and ctx.args.tab then ctx.args.tab else "Packs"
	local profile: Profile? = nil
	local alive = true

	Glossy.window(s, Glossy.paint.purple, "hud-store", "Store", ctx.close)

	local _, host = Canvas.group(s, 0, 0, 1600, 900)
	local fill: (Profile) -> ()
	local tabs = Glossy.tabs(s, 204, 232, function(i)
		tab = TABS[i][1]
		if profile then
			fill(profile)
		end
	end)
	fill = function(p: Profile)
		host:ClearAllChildren()
		local hs = Canvas.on(host)
		local column = {}
		for _, t in TABS do
			table.insert(column, { icon = t[2], label = t[1], open = t[1] == tab })
		end
		tabs(column)

		local items: { Item } = {}
		for _, item in StoreData.items do
			-- a pack this player can never buy (any more) is not shown, unless they have it
			local gone = item.tab == "Packs"
				and not owns(p, item)
				and StoreData.blocked(p, item, os.time()) ~= nil
			if item.tab == tab and not gone then
				table.insert(items, item)
			end
		end

		if tab == "Packs" then
			-- a pack with more than three things inside gets the whole width
			local wide, half = {}, {}
			for _, item in items do
				table.insert(if item.grants and #item.grants > 3 then wide else half, item)
			end
			local rows = math.ceil(#half / 2)
			local cs = Glossy.column(hs, X, Y, W, H, #wide * (250 + GAP) + rows * (300 + GAP) - GAP)
			for i, item in wide do
				hero(cs, p, item, Y + (i - 1) * (250 + GAP))
			end
			local w = (W - GAP) / 2
			for i, item in half do
				local y = Y + #wide * (250 + GAP) + (i - 1) // 2 * (300 + GAP)
				pack(cs, p, item, X + (i - 1) % 2 * (w + GAP), y, w)
			end
		else
			-- three in a row; the third row and on are reached by scrolling
			local across = if #items == 2 or #items == 4 then 2 else 3
			local w = (W - (across - 1) * GAP) / across
			local rows = math.ceil(#items / across)
			local h = if rows == 1 then 460 else (H - GAP) / 2
			if rows > 1 and across == 3 then
				h = 340 -- the next row looks out from below, so it is clear that there is more
			end
			local cs = Glossy.column(hs, X, Y, W, H, rows * (h + GAP) - GAP)
			for i, item in items do
				card(
					cs,
					p,
					item,
					X + (i - 1) % across * (w + GAP),
					Y + (i - 1) // across * (h + GAP),
					w,
					h
				)
			end
		end
	end

	host.Destroying:Once(function()
		alive = false
	end)
	Prices.load(StoreData.items, function()
		if alive and profile then
			fill(profile)
		end
	end)

	return {
		render = function(p: Profile)
			profile = p
			fill(p)
		end,
	}
end

return Screen
