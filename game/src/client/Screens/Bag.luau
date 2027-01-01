--!strict
-- Bag (design board 15.27): Fish | Rods | Bait | Boards | Pets. A grid of what the player has, and a card with
-- the chosen one: place, carry or sell a fish, use a rod, bait or board. "Sell many" swaps that card for a
-- filter. Everything is put on here; the shops only sell. Pieces: Ui/Glossy, in picture px.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Styles = require(ReplicatedStorage.Shared.Data.Styles)
local Sizes = require(ReplicatedStorage.Shared.Data.Sizes)
local CarryCode = require(ReplicatedStorage.Shared.CarryCode)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Bag"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
-- the name other pages open a tab by, its picture, its word
local TABS = {
	{ "Fish", "tab-fish", "Fish" },
	{ "Rods", "bw-ico-rod", "Rods" },
	{ "Bait", "v3-worm", "Bait" },
	{ "Rides", "bw-ico-surf", "Boards" },
	{ "Spirits", "bw-ico-draws", "Pets" },
}
local KIND = { Rods = "rod", Bait = "bait", Rides = "ride" }
local EPIC_PLUS = { "Epic", "Legendary", "Mythic", "Divine", "Secret" }
-- Shop order to rarity, the same steps as in the Shop
local TIERS = {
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
		"Legendary",
	},
	Rides = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Legendary", "Mythic", "Mythic" },
}
-- what a look is shown by until it has a picture of its own
local LOOK = {
	["rodskin-clownfish"] = "clownfish",
	["rodskin-kraken"] = "kraken",
	["trail-ink"] = "kraken",
}

local X, Y, W, H = 396, 234, 612, 490 -- the grid
local ACROSS, GAP = 4, 12
local TW, TH = (W - GAP * (ACROSS - 1)) / ACROSS, 152
local DX, DW = 1064, 340 -- the card at the right
local DC = DX + DW / 2

-- One thing in the grid, and what its card says.
type Entry = {
	id: string,
	icon: string,
	name: string,
	tier: string,
	foot: string, -- on its tile
	line: string, -- what it does
	kind: string, -- what Remotes.Equip calls it
	on: boolean, -- in use
}

local function isBest(p: Profile, item: FishItem): boolean
	local entry = p.index[item.speciesId]
	return entry ~= nil and entry.count > 1 and item.weightKg >= entry.bestKg
end

local function newestFirst(p: Profile): { FishItem }
	local list = table.clone(p.bag)
	table.sort(list, function(a, b)
		return (tonumber(a.uid) or 0) > (tonumber(b.uid) or 0)
	end)
	return list
end

local function luck(n: number): string
	return `+{math.floor(n * 100 + 0.5)}% luck`
end

-- Everything of one tab the player owns; the first one is the best for its job.
local function owned(tab: string, p: Profile): ({ Entry }, Entry?)
	local out: { Entry } = {}
	local best: Entry?, top = nil, -math.huge
	local function add(i: number, item: any, foot: string, line: string, on: boolean, score: number)
		local entry: Entry = {
			id = item.id,
			icon = item.id,
			name = item.name,
			tier = item.rarity or (TIERS[tab] or TIERS.Rods)[i] or "Common",
			foot = foot,
			line = line,
			kind = KIND[tab],
			on = on,
		}
		table.insert(out, entry)
		if score > top then
			best, top = entry, score
		end
	end
	if tab == "Rods" then
		for _, list in { Gear.rods, Gear.limitedRods } do
			for i, rod in list do
				if p.ownedRods[rod.id] then
					local reach = Format.distance(rod.reachKm * 1000)
					local line = reach .. (if rod.luck > 0 then `, {luck(rod.luck)}` else "")
					add(i, rod, reach, line, p.rodId == rod.id, rod.reachKm * 10 + rod.luck)
				end
			end
		end
	elseif tab == "Bait" then
		for i, bait in Gear.baits do
			local count = p.bait[bait.id] or 0
			if bait.infinite or count > 0 then
				local foot = if bait.infinite then "No limit" else `x{count}`
				local line = if bait.luck > 0 then luck(bait.luck) else "No bonus"
				add(i, bait, foot, line, p.baitId == bait.id, bait.luck)
			end
		end
	else
		for _, list in { Gear.rides, Gear.limitedRides } do
			for i, ride in list do
				if p.ownedRides[ride.id] then
					local line = if ride.style
						then "Just for looks"
						elseif ride.rampMult > 1 then `Jumps pay x{ride.rampMult}`
						else "Your first board"
					local foot = if ride.style then "Look" else `x{ride.rampMult}`
					add(i, ride, foot, line, p.rideId == ride.id, ride.rampMult)
				end
			end
		end
	end
	-- rod skins stand with the rods, trails with the boards
	local slot = if tab == "Rods" then "rod" elseif tab == "Rides" then "trail" else ""
	for _, style in Styles.styles do
		if style.slot == slot and p.styles[style.id] then
			table.insert(out, {
				id = style.id,
				icon = LOOK[style.id] or style.id,
				name = style.name,
				tier = "Mythic",
				foot = if slot == "rod" then "Skin" else "Trail",
				line = "Just for looks",
				kind = "style",
				on = p.wears[slot] == style.id,
			})
		end
	end
	return out, best
end

local function ring(s: Surface, x: number, y: number, color: string)
	local _, f = Canvas.group(s, x, y, TW, TH)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 20)
	corner.Parent = f
	local line = Instance.new("UIStroke")
	line.Color = Color3.fromHex(color)
	line.Thickness = 7
	line.Parent = f
end

local function tile(s: Surface, x: number, y: number, tier: string, icon: string, foot: string)
	local look = Glossy.rarity[tier] or Glossy.rarity.Other
	Glossy.tile(s, "bag-" .. look.paint, x, y, TW, TH, Glossy.paint[look.paint])
	Canvas.fit(s, icon, x + TW / 2, y + 62, TW - 12, 100)
	Canvas.text(s, foot, x + TW / 2, y + TH - 23, 32, WHITE, INK, TW - 12)
end

-- The card's top half: name, picture, rarity.
local function shown(s: Surface, tier: string, icon: string, name: string)
	local look = Glossy.rarity[tier] or Glossy.rarity.Other
	local card = Glossy.card(s, "bag-card", DX, Y, DW, 566, look.paint, 0.5, 0.3)
	Canvas.text(s, name, DC, Y + 38, 44, WHITE, INK, DW - 24)
	Canvas.fit(card, icon, DC, Y + 166, DW - 40, 190)
	Glossy.chip(s, DC - Canvas.textW(tier, 26) / 2 - 18, Y + 284, 36, look.chip, tier)
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local tab: string = if ctx.args and ctx.args.tab then ctx.args.tab else "Fish"
	local bulk = ctx.args ~= nil and ctx.args.bulk == true
	local selected: string? = nil -- a fish's uid or the id of a thing
	local profile: Profile? = nil
	local rarities: { [string]: boolean } = { Common = true, Uncommon = true }
	local sizes: { [string]: boolean } = { Small = true, Normal = true, Big = true }
	local keepBest = true
	local render: (Profile) -> ()

	Glossy.window(s, Glossy.paint.orange, "bw-ico-bag", "Bag", ctx.close)
	Glossy.slab(s, "wallet", 960, 138, 288, 62, Glossy.paint.night, 30, 4)
	local space = Canvas.text(s, "", 1104, 166, 40, WHITE, INK, 264)
	local _, tabHost = Canvas.group(s, 0, 0, 1600, 900)
	local _, gridHost = Canvas.group(s, 0, 0, 1600, 900)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)

	-- the grid is kept while its height stays the same, so that choosing something does not scroll it
	local list: Surface? = nil
	local lines = -1
	local function grid(count: number): Surface
		local need = math.ceil(count / ACROSS)
		local kept = list
		if kept and need == lines then
			kept.root:ClearAllChildren()
			kept.z = 0
			return kept
		end
		gridHost:ClearAllChildren()
		lines = need
		local new = Glossy.column(Canvas.on(gridHost), X, Y, W, H, need * (TH + GAP) - GAP)
		list = new
		return new
	end
	local function at(i: number): (number, number)
		return X + (i - 1) % ACROSS * (TW + GAP), Y + (i - 1) // ACROSS * (TH + GAP)
	end
	local function empty(words: string, label: string?, go: (() -> ())?)
		grid(0)
		local hs = Canvas.on(host)
		Canvas.text(hs, words, 900, 470, 52, WHITE, INK, 960)
		if label then
			Glossy.button(hs, 740, 540, 320, 92, "green", label, go)
		end
	end

	-- ---- fish ----
	local function sells(p: Profile, item: FishItem): boolean
		local rarity = Fish.byId[item.speciesId].rarity
		local wanted = rarities[rarity]
			or (rarities.EpicPlus == true and table.find(EPIC_PLUS, rarity) ~= nil)
		return wanted == true and sizes[item.sizeId] == true and not (keepBest and isBest(p, item))
	end

	local function fishCard(hs: Surface, p: Profile, item: FishItem)
		local species = Fish.byId[item.speciesId]
		shown(hs, species.rarity, item.speciesId, species.name)
		Canvas.text(hs, Format.weight(item.weightKg), DC, Y + 330, 46, WHITE, INK, DW - 24)
		local tags = {}
		if item.sizeId ~= "Normal" then
			table.insert(tags, item.sizeId)
		end
		if item.mutation then
			table.insert(tags, item.mutation)
		end
		if isBest(p, item) then
			table.insert(tags, "Your best")
		end
		local earns = `+{Format.short(Economy.tankIncome(p, item))}/s in the tank`
		if #tags > 0 then
			Canvas.text(hs, table.concat(tags, ", "), DC, Y + 367, 28, GOLD, INK, DW - 24)
			Canvas.text(hs, earns, DC, Y + 398, 28, WHITE, INK, DW - 24)
		else
			Canvas.text(hs, earns, DC, Y + 378, 30, WHITE, INK, DW - 24)
		end
		local _, carried =
			CarryCode.read((Players.LocalPlayer :: Player):GetAttribute(CarryCode.ATTRIBUTE))
		local held = carried == item.uid
		local half = (DW - 44) / 2
		Glossy.button(
			hs,
			DX + 16,
			Y + 420,
			half,
			62,
			if held then "grey" else "blue",
			if held then "Put away" else "Carry",
			function()
				Actions.send(Remotes.Carry, item.uid)
				ctx.close() -- to see it in your hands
			end
		)
		Glossy.button(hs, DX + 28 + half, Y + 420, half, 62, "orange", "To tank", function()
			selected = nil
			Actions.send(Remotes.PlaceFish, item.uid)
		end)
		local price = `Sell {Format.short(Economy.sellValue(p, item))}`
		Glossy.button(hs, DX + 16, Y + 490, DW - 32, 66, "green", price, function()
			selected = nil
			Actions.send(Remotes.SellFish, { item.uid })
		end, "bw-ico-coin")
	end

	local function filterCard(hs: Surface, p: Profile)
		Glossy.card(hs, "bag-filter", DX, Y, DW, 566, "deep", 0.5, 0.2)
		local half = (DW - 44) / 2
		local function switch(i: number, y: number, label: string, on: boolean, flip: () -> ())
			Glossy.button(
				hs,
				DX + 16 + (i - 1) % 2 * (half + 12),
				y + (i - 1) // 2 * 62,
				half,
				54,
				if on then "green" else "steel",
				label,
				function()
					flip()
					render(p)
				end
			)
		end
		Canvas.text(hs, "Sell these", DC, Y + 32, 40, WHITE, INK, DW - 24)
		for i, key in { "Common", "Uncommon", "Rare", "EpicPlus" } do
			local label = if key == "EpicPlus" then "Epic up" else key
			switch(i, Y + 62, label, rarities[key] == true, function()
				rarities[key] = not rarities[key]
			end)
		end
		Canvas.text(hs, "In these sizes", DC, Y + 212, 36, WHITE, INK, DW - 24)
		for i, size in Sizes.list do
			switch(i, Y + 240, size.id, sizes[size.id] == true, function()
				sizes[size.id] = not sizes[size.id]
			end)
		end
		switch(#Sizes.list + 1, Y + 240, "Keep best", keepBest, function()
			keepBest = not keepBest
		end)
		local count, total = 0, 0
		for _, item in p.bag do
			if sells(p, item) then
				count += 1
				total += Economy.sellValue(p, item)
			end
		end
		local y, h = Y + 440, 112
		local kind = if count > 0 then "green" else "grey"
		Glossy.slab(hs, "button-" .. kind, DX + 16, y, DW - 32, h, Glossy.paint[kind], 24, 9)
		if count == 0 then
			Canvas.text(hs, "Nothing to sell", DC, y + 50, 38, WHITE, INK, DW - 60)
			return
		end
		Canvas.text(hs, `Sell {count} fish`, DC, y + 32, 40, WHITE, INK, DW - 60)
		Canvas.pill(hs, "bw-ico-coin", 44, 44, Format.short(total), 38, INK, DC, y + 75, 8)
		Canvas.button(hs, DX + 16, y, DW - 32, h, function()
			local wanted, sized = {}, {}
			for key, on in rarities do
				if on and key == "EpicPlus" then
					table.move(EPIC_PLUS, 1, #EPIC_PLUS, #wanted + 1, wanted)
				elseif on then
					table.insert(wanted, key)
				end
			end
			for id, on in sizes do
				if on then
					table.insert(sized, id)
				end
			end
			Actions.send(
				Remotes.SellFilter,
				{ rarities = wanted, sizes = sized, keepBest = keepBest }
			)
		end)
	end

	local function fishPage(p: Profile)
		if #p.bag == 0 then
			empty("No fish yet. Go and catch some!")
			return
		end
		local all = newestFirst(p)
		local picked = all[1]
		for _, item in all do
			if item.uid == selected then
				picked = item
			end
		end
		local gs = grid(#all)
		for i, item in all do
			local x, y = at(i)
			local rarity = Fish.byId[item.speciesId].rarity
			tile(gs, x, y, rarity, item.speciesId, Format.weight(item.weightKg))
			if bulk then
				if sells(p, item) then
					Canvas.fit(gs, "bw-ico-coin", x + TW - 20, y + 20, 48, 48)
				else
					-- what stays is dark
					local _, shade = Canvas.group(gs, x, y, TW, TH, {
						BackgroundTransparency = 0.45,
						BackgroundColor3 = Color3.fromHex("0a1c40"),
					})
					local corner = Instance.new("UICorner")
					corner.CornerRadius = UDim.new(0, 20)
					corner.Parent = shade
				end
			else
				if item == picked then
					ring(gs, x, y, WHITE)
				end
				Canvas.button(gs, x, y, TW, TH, function()
					selected = item.uid
					render(p)
				end)
			end
		end
		local hs = Canvas.on(host)
		if bulk then
			filterCard(hs, p)
		else
			fishCard(hs, p, picked)
		end
		Glossy.button(
			hs,
			X + 136,
			738,
			340,
			66,
			if bulk then "blue" else "orange",
			if bulk then "Back" else "Sell many",
			function()
				bulk = not bulk
				render(p)
			end
		)
	end

	-- ---- rods, bait, boards ----
	local function thingCard(hs: Surface, e: Entry, line: string, label: string?, press: () -> ())
		shown(hs, e.tier, e.icon, e.name)
		for i, words in Canvas.wrap(line, 34, DW - 30) do
			Canvas.text(hs, words, DC, Y + 344 + (i - 1) * 38, 34, GOLD, INK, DW - 24)
		end
		if label then
			Glossy.button(hs, DX + 16, Y + 456, DW - 32, 92, "green", label, press)
		else
			Glossy.button(hs, DX + 16, Y + 456, DW - 32, 92, "grey", "In use")
		end
	end

	local function things(p: Profile, all: { Entry }): Entry
		local picked = all[1]
		for _, e in all do
			if e.on then
				picked = e
				break
			end
		end
		for _, e in all do
			if e.id == selected then
				picked = e
			end
		end
		local gs = grid(#all)
		for i, e in all do
			local x, y = at(i)
			tile(gs, x, y, e.tier, e.icon, e.foot)
			if e.on then
				Canvas.fit(gs, "check", x + TW - 18, y + 18, 46, 46)
			end
			if e == picked then
				ring(gs, x, y, WHITE)
			end
			Canvas.button(gs, x, y, TW, TH, function()
				selected = e.id
				render(p)
			end)
		end
		return picked
	end

	local function gearPage(p: Profile)
		local all, best = owned(tab, p)
		local e = things(p, all)
		local hs = Canvas.on(host)
		-- a skin or a trail can be taken off again; there is always a rod, a bait and a board
		local label = if not e.on then "Use" elseif e.kind == "style" then "Take off" else nil
		thingCard(hs, e, e.line, label, function()
			Actions.send(Remotes.Equip, e.kind, e.id)
		end)
		if best and not best.on then
			Glossy.button(hs, X + 136, 738, 340, 66, "orange", "Use my best", function()
				selected = best.id
				Actions.send(Remotes.Equip, best.kind, best.id)
			end)
		end
	end

	-- ---- pets ----
	-- profile.pets and profile.petId come with the eggs (Screens/Hatch); until then these are the old roster
	local function petPage(p: Profile)
		local new = (p :: any).pets :: { [string]: boolean }?
		local all: { Entry } = {}
		local function add(pet: any, icon: string, line: string, with: boolean)
			table.insert(all, {
				id = pet.id,
				icon = icon,
				name = pet.name,
				tier = pet.rarity,
				foot = if with then "With you" else pet.rarity,
				line = line,
				kind = "",
				on = with,
			})
		end
		local slots, on = Spirits.slots(p.rebirths), p.spiritsEquipped or {}
		if new then
			for _, egg in Pets.eggs do
				for _, pet in egg.pets do
					if new[pet.id] then
						add(pet, "pet-" .. pet.id, pet.perk, (p :: any).petId == pet.id)
					end
				end
			end
		else
			for _, pet in Spirits.list do
				if p.spirits[pet.id] then
					add(pet, pet.id, pet.text, table.find(on, pet.id) ~= nil)
				end
			end
		end
		local function more()
			ctx.open("Draws", { tab = "Spirits" })
		end
		if #all == 0 then
			empty("No pets yet. Hatch one!", "Get a pet", more)
			return
		end
		local e = things(p, all)
		local hs = Canvas.on(host)
		local label = if e.on
			then "Leave home"
			elseif not new and #on >= slots and slots > 1 then "Swap in"
			else "Take along"
		thingCard(hs, e, e.line, label, function()
			Actions.send(Remotes.EquipSpirit, e.id)
		end)
		Glossy.button(hs, X + 136, 738, 340, 66, "orange", "Get more", more)
	end

	local function drawTabs()
		tabHost:ClearAllChildren()
		local ts = Canvas.on(tabHost)
		for i, t in TABS do
			local y = Y + (i - 1) * 114
			Glossy.tab(ts, 204, y, 174, 104, t[2], t[3], t[1] == tab)
			Canvas.button(ts, 204, y, 174, 104, function()
				tab, selected, bulk, lines = t[1], nil, false, -1
				drawTabs()
				if profile then
					render(profile)
				end
			end)
		end
	end
	drawTabs()

	render = function(p: Profile)
		profile = p
		Canvas.setText(space, `{#p.bag} / {Economy.bagSize(p)} fish`)
		host:ClearAllChildren()
		if tab == "Fish" then
			fishPage(p)
		elseif tab == "Spirits" then
			petPage(p)
		else
			gearPage(p)
		end
	end

	return { render = render }
end

return Screen
