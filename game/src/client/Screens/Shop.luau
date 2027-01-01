--!strict
-- The coin shop: Rods | Bait | Boards, one column that scrolls (design board 15.11). Buy here, equip from the
-- Bag. Bait comes and goes with the restock; args.tab picks the tab. Pieces: Ui/Glossy, in picture px.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface
type Row = {
	icon: string,
	name: string,
	tier: string,
	meta: string,
	kind: string, -- colour of the button
	label: string,
	coin: boolean, -- a coin in front of the label
	buy: (() -> ())?,
}

local Screen = {}
Screen.title = "Shop"
Screen.canvas = true

local WHITE, INK = "ffffff", Glossy.INK
local TABS = { { "Rods", "bw-ico-rod" }, { "Bait", "bait-shrimp" }, { "Boards", "bw-ico-surf" } }
-- Shop order → rarity. Gear has none of its own.
local TIERS: { [string]: { string } } = {
	Rods = {
		"Common",
		"Common",
		"Uncommon",
		"Uncommon",
		"Rare",
		"Rare",
		"Epic",
		"Epic",
		"Legendary",
	},
	Bait = {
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
	},
	Boards = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Legendary", "Mythic", "Mythic" },
}
local CHIP: { [string]: string } = {
	Common = "4f78a8",
	Uncommon = "3fb52a",
	Rare = "2b7fe0",
	Epic = "9a3fd0",
	Legendary = "ef8a12",
	Mythic = "e0408c",
}
local TILE: { [string]: string } = {
	Common = "sky",
	Uncommon = "leaf",
	Rare = "blue",
	Epic = "purple",
	Legendary = "yellow",
	Mythic = "pink",
}
local X, Y, W, H = 396, 232, 972, 556
local ROW, GAP = 146, 12

local function decode(v: unknown): { [string]: number }
	local out = {}
	if typeof(v) == "string" then
		for id, n in string.gmatch(v, "([%w%-]+):(%d+)") do
			out[id] = tonumber(n) :: number
		end
	end
	return out
end

local function priced(row: Row, price: number, coins: number, buy: () -> ())
	row.label, row.coin, row.buy = Format.short(price), true, buy
	row.kind = if coins >= price then "green" else "grey"
end

local function percent(luck: number): string
	return `+{math.floor(luck * 100 + 0.5)}% luck`
end

local function rows(tab: string, p: Profile): { Row }
	local out: { Row } = {}
	local function new(i: number, id: string, name: string, meta: string, label: string): Row
		local row: Row = {
			icon = id,
			name = name,
			tier = TIERS[tab][i] or "Common",
			meta = meta,
			kind = "grey",
			label = label,
			coin = false,
		}
		table.insert(out, row)
		return row
	end
	if tab == "Rods" then
		for i, rod in Gear.rods do
			local meta = Format.distance(rod.reachKm * 1000)
				.. (if rod.luck > 0 then `, {percent(rod.luck)}` else "")
			local row = new(i, rod.id, rod.name, meta, "Owned")
			if not p.ownedRods[rod.id] then
				priced(row, rod.price, p.coins, function()
					Actions.send(Remotes.Buy, "rod", rod.id)
				end)
			end
		end
	elseif tab == "Bait" then
		local stock = decode(ReplicatedStorage:GetAttribute("BaitStock"))
		local bought = decode((Players.LocalPlayer :: Player):GetAttribute("BaitBought"))
		-- what can be bought now comes first
		for _, offered in { true, false } do
			for i, bait in Gear.baits do
				if bait.infinite or (stock[bait.id] ~= nil) ~= offered then
					continue
				end
				local packs = math.max(0, (stock[bait.id] or 0) - (bought[bait.id] or 0))
				local name = `{bait.name} x{Gear.BAIT_PACK}`
				local have = p.bait[bait.id] or 0
				local meta = percent(bait.luck) .. (if have > 0 then `, you have {have}` else "")
				local row = new(i, bait.id, name, meta, "Sold out")
				if packs > 0 then
					local price = bait.price * Gear.BAIT_PACK
					priced(row, price, p.coins, function()
						Actions.send(Remotes.Buy, "bait", bait.id, 1)
					end)
				end
			end
		end
	else
		for i, ride in Gear.rides do
			local meta = if ride.rampMult > 1
				then `Jumps pay x{ride.rampMult}`
				else "Your first board"
			local row = new(i, ride.id, ride.name, meta, "Owned")
			if not p.ownedRides[ride.id] then
				priced(row, ride.price, p.coins, function()
					Actions.send(Remotes.Buy, "ride", ride.id)
				end)
			end
		end
	end
	return out
end

local function drawRow(s: Surface, y: number, row: Row)
	Glossy.slab(s, "row", X, y, W, ROW, Glossy.paint.blue, 22, 5)
	local tile = TILE[row.tier]
	Glossy.slab(s, "tile-" .. tile, X + 10, y + 10, 190, ROW - 24, Glossy.paint[tile], 18, 4)
	Canvas.fit(s, row.icon, X + 105, y + 66, 170, 112)
	Canvas.text(s, row.name, X + 222, y + 46, 50, WHITE, INK, 410, "left")
	Glossy.chip(s, X + 224, y + 102, 36, CHIP[row.tier], row.tier)
	Canvas.text(
		s,
		row.meta,
		X + 224 + Canvas.textW(row.tier, 26) + 50,
		y + 102,
		28,
		WHITE,
		INK,
		260,
		"left"
	)
	Glossy.button(
		s,
		X + W - 284,
		y + 24,
		266,
		92,
		row.kind,
		row.label,
		row.buy,
		if row.coin then "bw-ico-coin" else nil
	)
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local tab = "Rods"
	local asked = ctx.args and ctx.args.tab
	for _, t in TABS do
		if asked == t[1] then
			tab = t[1]
		end
	end
	local profile: Profile? = nil

	Glossy.window(s, Glossy.paint.green, "bw-ico-shop", "Shop", ctx.close)
	local timerText, timer = Glossy.timer(s, "leaf", "New bait in 0:00")

	local _, host = Canvas.group(s, 0, 0, 1600, 900)
	local list: Surface? = nil -- kept until the tab changes, so buying does not scroll back to the top
	local function fill()
		local p = profile
		if not p then
			return
		end
		local all = rows(tab, p)
		if not list then
			host:ClearAllChildren()
			local hs = Canvas.on(host)
			for i, t in TABS do
				local y = Y + (i - 1) * 160
				Glossy.tab(hs, 204, y, 174, 148, t[2], t[1], t[1] == tab)
				Canvas.button(hs, 204, y, 174, 148, function()
					tab, list = t[1], nil
					fill()
				end)
			end
			timer.Visible = tab == "Bait"
			list = Glossy.column(hs, X, Y, W, H, #all * (ROW + GAP) - GAP)
		end
		local s2 = list :: Surface
		s2.root:ClearAllChildren()
		s2.z = 0
		for i, row in all do
			drawRow(s2, Y + (i - 1) * (ROW + GAP), row)
		end
	end

	local lastStock, lastText = nil :: any, ""
	return {
		render = function(p: Profile)
			profile = p
			fill()
		end,
		tick = function()
			if tab ~= "Bait" then
				return
			end
			local at = ReplicatedStorage:GetAttribute("BaitRestockAt")
			local left = if type(at) == "number"
				then math.max(0, math.ceil(at - workspace:GetServerTimeNow()))
				else 0
			local text = string.format("New bait in %d:%02d", left // 60, left % 60)
			if text ~= lastText then
				lastText = text
				Canvas.setText(timerText, text)
			end
			local stock = ReplicatedStorage:GetAttribute("BaitStock")
			if stock ~= lastStock then
				lastStock = stock
				fill()
			end
		end,
	}
end

return Screen
