--!strict
-- Bag (board 4.2 fish, 4.3 bulk sell, 4.4 gear). Tabs: Fish | Rods | Bait | Rides | Spirits.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-bag.ps1, in board px.
-- Fish: card grid + detail column (Place / Sell). Bulk sell: filter column, cards show what goes.
-- Gear tabs: owned gear (limited Draws gear included), detail column with Equip, and Equip best.
-- Spirits: owned spirits, Equip / Unequip. All equipping happens here; shops only sell.
-- The frame, tabs and header are drawn once; the card grid (a scrolling area) and the detail
-- column are redrawn from the profile on every render.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Sizes = require(ReplicatedStorage.Shared.Data.Sizes)
local CarryCode = require(ReplicatedStorage.Shared.CarryCode)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Layers = require(script.Parent.Parent.Ui.Layers)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem
type Surface = Canvas.Surface

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local OUTL = "3c3434"
local TEAL_INK = "04262c"
local WOOD_INK = "3e3430"
local GREEN_INK = "22400f"
local TABS = {
	{ "Fish", "tab-fish" },
	{ "Rods", "tab-rods" },
	{ "Bait", "tab-bait" },
	{ "Rides", "tab-rides" },
	{ "Spirits", "tab-spirits" },
}
-- Detail column: x 1091-1524 (board px).
local DX, DW = 1091, 433
local DC = DX + DW / 2
-- Card grid: a scrolling area (x 125-1089, y 300-836) holding 5-across cards at the mock's pitch.
local GRID_X, GRID_Y, GRID_W, GRID_H = 125, 300, 964, 536

local EPIC_PLUS = { "Epic", "Legendary", "Mythic", "Divine", "Secret" }

-- Shop gear first, then the limited gear that only comes from Draws.
local function joined(a: { any }, b: { any }): { any }
	local out = table.clone(a)
	table.move(b, 1, #b, #out + 1, out)
	return out
end
local ALL_RODS = joined(Gear.rods, Gear.limitedRods)
local ALL_RIDES = joined(Gear.rides, Gear.limitedRides)

local function gearList(kind: string): { any }
	return if kind == "Rods" then ALL_RODS elseif kind == "Bait" then Gear.baits else ALL_RIDES
end

local function gearTier(kind: string, i: number, item: any?): string
	if item and item.rarity then
		return item.rarity -- limited gear carries its own rarity
	end
	-- Shop order → rarity colour, same steps as the shop cards.
	local tiers = {
		"Common",
		"Common",
		"Uncommon",
		"Uncommon",
		"Rare",
		"Rare",
		"Epic",
		"Epic",
		"Legendary",
		"Legendary",
	}
	if kind == "Rides" then
		tiers =
			{ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Legendary", "Mythic", "Mythic" }
	end
	return tiers[i] or "Common"
end

local function kindKey(kind: string): string
	return if kind == "Rods" then "rod" elseif kind == "Bait" then "bait" else "ride"
end

local function isBest(p: Profile, item: FishItem): boolean
	local entry = p.index[item.speciesId]
	return entry ~= nil and entry.count > 1 and item.weightKg >= entry.bestKg
end

local function sortedBag(p: Profile): { FishItem }
	local list = table.clone(p.bag)
	table.sort(list, function(a, b)
		return (tonumber(a.uid) or 0) > (tonumber(b.uid) or 0)
	end)
	return list
end

local function equippedId(p: Profile, kind: string): string
	return if kind == "Rods" then p.rodId elseif kind == "Bait" then p.baitId else p.rideId
end

local function owns(p: Profile, kind: string, item: any): boolean
	if kind == "Rods" then
		return p.ownedRods[item.id] == true
	elseif kind == "Rides" then
		return p.ownedRides[item.id] == true
	end
	return item.infinite == true or (p.bait[item.id] or 0) > 0
end

local function statLine(kind: string, item: any, p: Profile): string
	if kind == "Rods" then
		return `Reach {Format.distance(item.reachKm * 1000)}`
			.. (if item.luck > 0 then ` · +{math.floor(item.luck * 100)}% luck` else "")
	elseif kind == "Bait" then
		local count = if item.infinite then "∞" else tostring(p.bait[item.id] or 0)
		return `{count} left`
			.. (
				if item.luck > 0 then ` · +{math.floor(item.luck * 100)}% luck` else " · no bonus"
			)
	end
	return `Ramps pay ×{item.rampMult} coins`
end

local function bestOf(p: Profile, kind: string): any?
	local best: any = nil
	for _, item in gearList(kind) do
		if owns(p, kind, item) then
			local score = if kind == "Rods"
				then item.reachKm * 10 + item.luck
				elseif kind == "Bait" then item.luck
				else item.rampMult
			if not best or score > best.score then
				best = { item = item, score = score }
			end
		end
	end
	return best and best.item
end

-- Mid-bar colours of the painted rarity bars (assets/art/ui/layers/bar-<rarity>.png), the same hues as the
-- Shop's swatches. Only bar-common and bar-uncommon are uploaded so far; for the others the grey art is
-- multiplied by the tint that lands on this hue (as bright as a multiply can go). Once Layers.luau lists
-- bar-rare / -epic / -legendary / -mythic / -divine / -secret, barLayer picks them and nothing is tinted.
-- ponytail: tint is a dim stand-in (Legendary reads brownish); upload the bars to drop it.
local BAR_RGB: { [string]: { number } } = {
	Uncommon = { 100, 194, 37 },
	Rare = { 65, 152, 224 },
	Epic = { 178, 97, 223 },
	Legendary = { 246, 184, 34 },
	Mythic = { 243, 106, 163 },
	Divine = { 71, 218, 248 },
	Secret = { 88, 57, 126 },
}
local BAR_BASE = { 159, 149, 136 } -- bar-common
local PLATE_BASE = { 153, 152, 150 } -- plate-grey

local function tierTint(tier: string, base: { number }): Color3?
	local c = BAR_RGB[tier]
	if not c then
		return nil
	end
	local r, g, b = c[1] / base[1], c[2] / base[2], c[3] / base[3]
	local m = math.max(r, g, b)
	return Color3.new(r / m, g / m, b / m)
end

-- The card's rarity bar: its own painted layer when uploaded, else bar-common tinted.
local function drawBar(s: Surface, tier: string, x: number, y: number)
	local own = "bar-" .. string.lower(tier)
	if tier == "Common" or Layers[own] then
		return Canvas.opaque(s, own, x, y, 164, 43)
	end
	local bar = Canvas.opaque(s, "bar-common", x, y, 164, 43)
	local tint = tierTint(tier, BAR_BASE)
	if tint then
		bar.ImageColor3 = tint
	end
	return bar
end

type Card = {
	tier: string,
	icon: string,
	name: string,
	zone: string?, -- fish: the white zone chip
	equipped: boolean?, -- gear: green chip in the zone chip's place
	corner: string?, -- the dark chip at the foot (weight, reach, count)
}

-- One 170×244 card at (x, y): the mock's per-card draw calls.
local function drawCard(s: Surface, x: number, y: number, c: Card)
	local mx = x + 85
	Canvas.opaque(s, "fish-card", x, y, 170, 244)
	drawBar(s, c.tier, x + 3, y + 5)
	Canvas.text(s, string.upper(c.tier), mx, y + 27, 22, WHITE, OUTL, 150)
	Canvas.fitOpaque(s, c.icon, mx, y + 119, 160, 84)
	if c.zone then
		local w = math.max(60, Canvas.textW(c.zone, 18) + 24)
		local chip = if w > 60 then Canvas.capped else Canvas.opaque
		chip(s, "chip-white", mx - w / 2, y + 51, w, 26)
		Canvas.text(s, c.zone, mx, y + 64, 18, INK)
	elseif c.equipped then
		Canvas.capped(s, "chip-claimed", mx - 48, y + 50, 96, 24)
		Canvas.text(s, "EQUIPPED", mx, y + 62, 15, WHITE, GREEN_INK, 86)
	end
	if c.corner then
		Canvas.opaque(s, "chip-weight", x + 6, y + 165, 90, 32)
		Canvas.text(s, c.corner, x + 51, y + 181, 20, WHITE, nil, 80)
	end
	Canvas.text(s, c.name, mx, y + 218, 22, INK, nil, 158)
end

-- Detail column, top to bottom: name plate, water picture with the item, a dark chip, the info plank.
local function drawDetail(
	s: Surface,
	plate: string,
	tier: string,
	icon: string,
	chipText: string,
	info: string
)
	local pl = Canvas.opaque(s, "plate-grey", DC - 150, 315, 300, 50)
	pl.ImageColor3 = tierTint(tier, PLATE_BASE) or WHITE
	Canvas.text(s, plate, DC, 340, 30, WHITE, OUTL, 260)
	Canvas.opaque(s, "picture-water", DX, 377, DW, 260)
	Canvas.fitOpaque(s, icon, DC, 500, 330, 175)
	local w = math.max(142, Canvas.textW(chipText, 30) + 36)
	local chip = if w > 142 then Canvas.capped else Canvas.opaque
	chip(s, "chip-weight", DX + 13, 579, w, 46)
	Canvas.text(s, chipText, DX + 13 + w / 2, 602, 30, WHITE, nil, w - 17)
	Canvas.opaque(s, "stat-plank", DX, 649, DW, 52)
	Canvas.text(s, info, DC, 675, 27, INK, nil, 340)
end

-- A full-width button along the foot of the detail column (same row as the Place / Sell pair).
local function wideButton(
	s: Surface,
	layer: string,
	label: string,
	stroke: string,
	onClick: (() -> ())?
)
	Canvas.capped(s, layer, DX, 713, DW, 106)
	Canvas.text(s, label, DC, 766, 44, WHITE, stroke, 380)
	if onClick then
		Canvas.button(s, DX, 713, DW, 106, onClick)
	end
end

local Screen = {}
Screen.title = "Bag"
Screen.canvas = true

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local tab = if ctx.args and ctx.args.tab then ctx.args.tab else "Fish"
	local bulk = ctx.args ~= nil and ctx.args.bulk == true
	local selected: string? = nil -- fish uid or gear id
	local profile: Profile? = nil
	local filter = {
		rarities = { Common = true, Uncommon = true } :: { [string]: boolean },
		sizes = { Small = true, Normal = true, Big = true } :: { [string]: boolean },
		keepBest = true,
	}
	local render: (Profile) -> ()
	local lastScroll = 0 -- card grid scroll, kept across re-renders so picking a card doesn't jump

	-- panel, title sign, close button ------------------------------------------------------
	Canvas.opaque(s, "shop-panel", 62, 99, 1545, 812)
	Canvas.img(s, "title-sign", 833 - 254.5, 3, 509, 170)
	Canvas.pill(s, "bw-ico-bag", 84, 84, "Bag", 62, "3e2818", 833, 96, 12)
	local tcx = 833 + (84 + 12) / 2 -- centre of the title text beside the 84 px icon
	Canvas.img(s, "title-wave", tcx - 80, 126, 160, 24)
	Canvas.fit(s, "close-button", 1553, 137, 128, 128)
	Canvas.button(s, 1489, 73, 128, 128, ctx.close)

	-- five tabs (board's tab span x 145-1121, 14 px apart); the teal one is shown on the open tab
	local tabTeal: { [string]: ImageLabel } = {}
	local tabLabel: { [string]: TextLabel } = {}
	for i, t in TABS do
		local name, icon = t[1], t[2]
		local tx = 145 + (i - 1) * 198
		Canvas.capped(s, "tab-wood", tx, 189, 184, 80)
		tabTeal[name] = Canvas.capped(s, "tab-teal", tx, 189, 184, 80)
		tabLabel[name] = Canvas.pill(s, icon, 50, 50, name, 32, WOOD_INK, tx + 92, 229, 8)
		Canvas.button(s, tx, 189, 184, 80, function()
			tab, selected, bulk, lastScroll = name, nil, false, 0
			if profile then
				render(profile)
			end
		end)
	end

	-- divider, Space counter, action button (Bulk sell / Done / Get more / Equip best)
	local divider = Instance.new("Frame")
	divider.BackgroundColor3 = Color3.fromHex("7a5a3c")
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromOffset(1149, 196)
	divider.Size = UDim2.fromOffset(4, 68)
	divider.ZIndex = 2
	divider.Parent = ctx.body
	Canvas.text(s, "Space", 1236, 207, 30, WHITE, OUTL)
	local spaceVal = Canvas.text(s, "0 / 0", 1236, 244, 32, WHITE, OUTL)
	local actTeal = Canvas.opaque(s, "btn-teal", 1318, 192, 206, 72)
	local actOrange = Canvas.opaque(s, "rv-btn-orange", 1318, 192, 206, 72)
	local actLabel = Canvas.text(s, "Bulk sell", 1421, 228, 32, WHITE, TEAL_INK, 170)
	local actStroke = actLabel:FindFirstChildOfClass("UIStroke") :: UIStroke
	local actionFn: (() -> ())? = nil
	Canvas.button(s, 1318, 192, 206, 72, function()
		if actionFn then
			actionFn()
		end
	end)

	-- Card grid: a ScrollingFrame (long bags scroll) -----------------------------------------
	local dyn: Frame? = nil
	local scrollFrame: ScrollingFrame? = nil

	type Entry = { id: string, card: Card, ring: Color3?, mark: string? }
	local function drawCards(d: Surface, entries: { Entry }, onPick: ((string) -> ())?)
		local _, host = Canvas.group(d, GRID_X, GRID_Y, GRID_W, GRID_H, { ClipsDescendants = true })
		local sf = Instance.new("ScrollingFrame")
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.Size = UDim2.fromScale(1, 1)
		sf.ScrollBarThickness = 0 -- the painted track and thumb below stand in for it
		sf.ScrollingDirection = Enum.ScrollingDirection.Y
		-- last row's bottom (card + ring) plus a little air; two rows exactly fill the area
		sf.CanvasSize = UDim2.fromOffset(0, math.ceil(#entries / 5) * 260 + 16)
		sf.CanvasPosition = Vector2.new(0, lastScroll)
		sf.Parent = host
		scrollFrame = sf
		-- painted scroll-track / scroll-thumb (as the Index) in the gap between grid and detail column
		local canvasH = math.ceil(#entries / 5) * 260 + 16
		if canvasH > GRID_H then
			local trackY, trackH = 315, 520
			Canvas.opaque(d, "scroll-track", 1072, trackY, 18, trackH)
			local thumbH = math.max(60, trackH * GRID_H / canvasH)
			local thumb = Canvas.opaque(d, "scroll-thumb", 1075, trackY + 4, 12, thumbH)
			local function place()
				local range = math.max(canvasH - GRID_H, 1)
				local f = math.clamp(sf.CanvasPosition.Y / range, 0, 1)
				thumb.Position =
					UDim2.fromOffset(1075, trackY + 4 + f * (trackH - 8 - thumbH) - d.oy)
			end
			sf:GetPropertyChangedSignal("CanvasPosition"):Connect(place)
			place()
		end
		local sc = Canvas.on(sf, GRID_X, GRID_Y)
		for i, e in entries do
			local x = 145 + ((i - 1) % 5) * 186
			local y = 315 + ((i - 1) // 5) * 260
			drawCard(sc, x, y, e.card)
			if e.ring then
				Canvas.opaque(sc, "select-ring", x - 14, y - 9, 199, 262).ImageColor3 = e.ring
			end
			if e.mark then
				Canvas.opaque(sc, "chip-white", x + 104, y + 167, 60, 26)
				Canvas.text(sc, e.mark, x + 134, y + 180, 16, INK)
			end
			if onPick then
				Canvas.button(sc, x, y, 170, 244, function()
					onPick(e.id)
				end)
			end
		end
	end

	-- Fish -------------------------------------------------------------------------------------
	local function sells(p: Profile, item: FishItem): boolean
		local rarity = Fish.byId[item.speciesId].rarity
		local rarityOn = filter.rarities[rarity]
			or (table.find(EPIC_PLUS, rarity) ~= nil and filter.rarities.EpicPlus == true)
		return rarityOn == true
			and filter.sizes[item.sizeId] == true
			and not (filter.keepBest and isBest(p, item))
	end

	local function renderFishSide(p: Profile, d: Surface, it: FishItem)
		local species = Fish.byId[it.speciesId]
		drawDetail(
			d,
			`{string.upper(species.rarity)}  ·  {species.zone}`,
			species.rarity,
			it.speciesId,
			Format.weight(it.weightKg),
			`Earns +{Format.short(Economy.tankIncome(p, it))}/s in your tank`
		)
		-- size / mutation / best tags along the top of the picture
		local tags: { { any } } = {}
		if it.sizeId ~= "Normal" then
			table.insert(tags, { string.upper(it.sizeId), Color3.fromHex("ffd23a") })
		end
		if it.mutation then
			table.insert(tags, { string.upper(it.mutation), Color3.fromHex("c8a8ff") })
		end
		if isBest(p, it) then
			table.insert(tags, { "BEST", WHITE })
		end
		local tx = DX + 13
		for _, t in tags do
			local w = Canvas.textW(t[1], 20) + 30
			Canvas.capped(d, "chip-white", tx, 389, w, 30).ImageColor3 = t[2]
			Canvas.text(d, t[1], tx + w / 2, 404, 20, INK, nil, w - 10)
			tx += w + 8
		end
		-- Carry it around, or put it away again; on the picture, across from the weight
		local _, carried =
			CarryCode.read((Players.LocalPlayer :: Player):GetAttribute(CarryCode.ATTRIBUTE))
		local held = carried == it.uid
		local cx = DX + DW - 13 - 170
		Canvas.capped(d, if held then "btn-pill-grey" else "btn-pill-teal", cx, 579, 170, 46)
		Canvas.text(
			d,
			if held then "Put away" else "Carry",
			cx + 85,
			602,
			28,
			WHITE,
			if held then WOOD_INK else TEAL_INK,
			145
		)
		Canvas.button(d, cx, 575, 170, 54, function()
			Actions.send(Remotes.Carry, it.uid)
			ctx.close() -- to see it in your hands
		end)
		Canvas.opaque(d, "btn-orange", DX, 713, 210, 106)
		Canvas.text(d, "Place", DX + 105, 766, 44, WHITE, "5a2a08", 170)
		Canvas.button(d, DX, 713, 210, 106, function()
			Actions.send(Remotes.PlaceFish, it.uid)
			selected = nil
		end)
		Canvas.opaque(d, "btn-green", DX + 223, 713, 210, 106)
		Canvas.text(d, "Sell", DX + 328, 744, 36, WHITE, GREEN_INK, 170)
		Canvas.pill(
			d,
			"bw-ico-coin",
			40,
			40,
			Format.short(Economy.sellValue(p, it)),
			36,
			GREEN_INK,
			DX + 328,
			788,
			6
		)
		Canvas.button(d, DX + 223, 713, 210, 106, function()
			Actions.send(Remotes.SellFish, { it.uid })
			selected = nil
		end)
	end

	-- Bulk sell: filter column in the detail column's place (chips two across, on the Place / Sell grid).
	local function renderFilter(p: Profile, d: Surface)
		local function heading(text: string, y: number)
			Canvas.opaque(d, "plate-grey", DC - 150, y, 300, 46)
			Canvas.text(d, text, DC, y + 25, 30, WHITE, OUTL, 260)
		end
		local function chip(text: string, on: boolean, i: number, y: number, onClick: () -> ())
			local x = DX + (i % 2) * 223
			local cy = y + (i // 2) * 54
			Canvas.capped(d, if on then "btn-pill-teal" else "btn-pill-grey", x, cy, 210, 46)
			Canvas.text(
				d,
				text,
				x + 105,
				cy + 23,
				26,
				WHITE,
				if on then TEAL_INK else WOOD_INK,
				180
			)
			Canvas.button(d, x, cy, 210, 46, onClick)
		end
		heading("SELL THESE RARITIES", 315)
		for i, key in { "Common", "Uncommon", "Rare", "EpicPlus" } do
			chip(
				if key == "EpicPlus" then "Epic+" else key,
				filter.rarities[key] == true,
				i - 1,
				369,
				function()
					filter.rarities[key] = not filter.rarities[key]
					render(p)
				end
			)
		end
		heading("SELL THESE SIZES", 483)
		for i, size in Sizes.list do
			chip(size.id, filter.sizes[size.id] == true, i - 1, 539, function()
				filter.sizes[size.id] = not filter.sizes[size.id]
				render(p)
			end)
		end
		chip("Keep bests", filter.keepBest, #Sizes.list, 539, function()
			filter.keepBest = not filter.keepBest
			render(p)
		end)
		local count, total = 0, 0
		for _, item in p.bag do
			if sells(p, item) then
				count += 1
				total += Economy.sellValue(p, item)
			end
		end
		-- btn-grey is flat art (4.4:1): drawn 84 tall so its rivets stay round in the 210 wide slot
		Canvas.capped(d, "btn-grey", DX, 724, 210, 84)
		Canvas.text(d, "Cancel", DX + 105, 766, 40, WHITE, WOOD_INK, 170)
		Canvas.button(d, DX, 713, 210, 106, function()
			bulk = false
			render(p)
		end)
		if count > 0 then
			Canvas.opaque(d, "btn-green", DX + 223, 713, 210, 106)
			Canvas.text(d, `Sell {count}`, DX + 328, 744, 36, WHITE, GREEN_INK, 170)
			Canvas.pill(
				d,
				"bw-ico-coin",
				40,
				40,
				Format.short(total),
				36,
				GREEN_INK,
				DX + 328,
				788,
				6
			)
		else
			Canvas.capped(d, "btn-grey", DX + 223, 724, 210, 84)
			Canvas.text(d, "Nothing to sell", DX + 328, 766, 30, WHITE, WOOD_INK, 170)
		end
		Canvas.button(d, DX + 223, 713, 210, 106, function()
			if count == 0 then
				return
			end
			local rarities = {}
			for key, on in filter.rarities do
				if on then
					if key == "EpicPlus" then
						for _, r in EPIC_PLUS do
							table.insert(rarities, r)
						end
					else
						table.insert(rarities, key)
					end
				end
			end
			local sizes = {}
			for id, on in filter.sizes do
				if on then
					table.insert(sizes, id)
				end
			end
			Actions.send(
				Remotes.SellFilter,
				{ rarities = rarities, sizes = sizes, keepBest = filter.keepBest }
			)
		end)
	end

	local function renderFish(p: Profile, d: Surface)
		if #p.bag == 0 then
			Canvas.text(
				d,
				"Your Bag is empty. Cast to catch some fish!",
				600,
				560,
				36,
				"4a2110",
				nil,
				880
			)
			return
		end
		local list = sortedBag(p)
		-- Default to the newest fish so the gold ring and the detail column always agree.
		local picked: FishItem? = nil
		for _, f in list do
			if f.uid == selected then
				picked = f
			end
		end
		local it = picked or list[1]
		selected = it.uid
		local entries: { Entry } = {}
		for _, item in list do
			local species = Fish.byId[item.speciesId]
			local e: Entry = {
				id = item.uid,
				card = {
					tier = species.rarity,
					icon = item.speciesId,
					name = species.name,
					zone = species.zone,
					corner = Format.weight(item.weightKg),
				},
			}
			if bulk then
				if sells(p, item) then
					e.ring = Color3.fromHex("ff9a2e")
				else
					e.mark = if isBest(p, item) then "BEST" else "KEEP"
				end
			elseif item.uid == selected then
				e.ring = WHITE
			end
			table.insert(entries, e)
		end
		drawCards(
			d,
			entries,
			if bulk
				then nil
				else function(id: string)
					selected = id
					render(p)
				end
		)
		if bulk then
			renderFilter(p, d)
		else
			renderFishSide(p, d, it)
		end
	end

	-- Gear -------------------------------------------------------------------------------------
	local function renderGear(p: Profile, d: Surface, kind: string)
		local list = gearList(kind)
		local current = equippedId(p, kind)
		if not selected then
			selected = current
		end
		local entries: { Entry } = {}
		for i, item in list do
			if owns(p, kind, item) then
				table.insert(entries, {
					id = item.id,
					ring = if item.id == selected then WHITE else nil,
					card = {
						tier = gearTier(kind, i, item),
						icon = item.id,
						name = item.name,
						equipped = item.id == current,
						corner = if kind == "Rods"
							then Format.distance(item.reachKm * 1000)
							elseif kind == "Bait" then (if item.infinite
								then "∞"
								else "×" .. tostring(p.bait[item.id] or 0))
							else "×" .. item.rampMult,
					},
				})
			end
		end
		drawCards(d, entries, function(id: string)
			selected = id
			render(p)
		end)
		local sel: any = nil
		for i, item in list do
			if item.id == selected then
				sel = { item = item, tier = gearTier(kind, i, item) }
			end
		end
		if not sel then
			return
		end
		local kindWord = if kind == "Rods" then "ROD" elseif kind == "Bait" then "BAIT" else "RIDE"
		drawDetail(
			d,
			sel.item.name,
			sel.tier,
			sel.item.id,
			`{string.upper(sel.tier)} · {kindWord}`,
			statLine(kind, sel.item, p)
		)
		if sel.item.id == current then
			wideButton(d, "pill-owned", "Equipped", GREEN_INK, nil)
		else
			wideButton(d, "btn-teal", "Equip", TEAL_INK, function()
				Actions.send(Remotes.Equip, kindKey(kind), sel.item.id)
			end)
		end
	end

	-- Spirits ------------------------------------------------------------------------------------
	-- Bought on the Spirits page or won in Draws; equipped here. Slots: 1, or 2 from Rebirth 3.
	local function renderSpirits(p: Profile, d: Surface)
		local slots = Spirits.slots(p.rebirths)
		local equipped = p.spiritsEquipped or {}
		local owned = {}
		for _, sp in Spirits.list do
			if p.spirits[sp.id] then
				table.insert(owned, sp)
			end
		end
		if #owned == 0 then
			Canvas.text(d, "No spirits yet. Win them in Draws", 600, 530, 36, "4a2110", nil, 880)
			Canvas.text(d, "or buy them with Pearls.", 600, 580, 36, "4a2110", nil, 880)
			return
		end
		if not selected or not p.spirits[selected] then
			selected = equipped[1] or owned[1].id
		end
		local entries: { Entry } = {}
		for _, sp in owned do
			table.insert(entries, {
				id = sp.id,
				ring = if sp.id == selected then WHITE else nil,
				card = {
					tier = sp.rarity,
					icon = sp.id,
					name = sp.name,
					equipped = table.find(equipped, sp.id) ~= nil,
				},
			})
		end
		drawCards(d, entries, function(id: string)
			selected = id
			render(p)
		end)
		local sel = Spirits.byId[selected :: string]
		if not sel then
			return
		end
		drawDetail(
			d,
			sel.name,
			sel.rarity,
			sel.id,
			`{string.upper(sel.rarity)} · SPIRIT`,
			sel.text
		)
		if slots < 2 then
			-- on the wood under the card grid, not on the picture
			Canvas.text(
				d,
				`2nd slot opens at Rebirth {Spirits.SECOND_SLOT_REBIRTH}`,
				617,
				849,
				22,
				"4a2110",
				nil,
				900
			)
		end
		local isOn = table.find(equipped, sel.id) ~= nil
		local word = if isOn then "Unequip" elseif #equipped >= slots then "Swap in" else "Equip"
		wideButton(
			d,
			if isOn then "btn-grey" else "btn-teal",
			word,
			if isOn then WOOD_INK else TEAL_INK,
			function()
				Actions.send(Remotes.EquipSpirit, sel.id)
			end
		)
	end

	-- Render ---------------------------------------------------------------------------------------
	render = function(p: Profile)
		profile = p
		Canvas.setText(spaceVal, `{#p.bag} / {Economy.bagSize(p)}`)
		for name, teal in tabTeal do
			local on = name == tab
			teal.Visible = on
			local st = tabLabel[name]:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Color = Color3.fromHex(if on then TEAL_INK else WOOD_INK)
		end

		local word, orange = "Equip best", true
		if tab == "Fish" then
			word, orange = if bulk then "Done" else "Bulk sell", bulk
			actionFn = function()
				bulk = not bulk
				render(p)
			end
		elseif tab == "Spirits" then
			word = "Get more"
			actionFn = function()
				ctx.open("Draws", { tab = "Spirits" })
			end
		else
			actionFn = function()
				local best = bestOf(p, tab)
				if best and best.id ~= equippedId(p, tab) then
					Actions.send(Remotes.Equip, kindKey(tab), best.id)
					selected = best.id
				end
			end
		end
		Canvas.setText(actLabel, word)
		actTeal.Visible = not orange
		actOrange.Visible = orange
		actStroke.Color = Color3.fromHex(if orange then "5a2a08" else TEAL_INK)

		if scrollFrame then
			lastScroll = scrollFrame.CanvasPosition.Y
			scrollFrame = nil
		end
		if dyn then
			dyn:Destroy()
		end
		local d, frame = Canvas.group(s, 0, 290, 1672, 651)
		dyn = frame
		if tab == "Fish" then
			renderFish(p, d)
		elseif tab == "Spirits" then
			renderSpirits(p, d)
		else
			renderGear(p, d, tab)
		end
	end

	return { render = render }
end

return Screen
