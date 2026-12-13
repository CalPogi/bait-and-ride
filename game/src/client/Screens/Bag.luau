--!strict
-- Bag (board 4.2 fish, 4.3 bulk sell, 4.4 gear). Tabs: Fish | Rods | Bait | Rides | Spirits.
-- Fish: badge grid + detail card (Place / Sell). Bulk sell: filter panel, tiles show what goes.
-- Gear tabs: owned gear (limited Draws gear included), detail card with Equip, and Equip best.
-- Spirits: owned spirits, slot strip, Equip / Unequip. All equipping happens here; shops only sell.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Sizes = require(ReplicatedStorage.Shared.Data.Sizes)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem

local T, S = Theme.T, Theme.S
local DETAIL_W = 300
local GAP = 16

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
		tiers = { "Common", "Common", "Uncommon", "Uncommon", "Rare", "Rare", "Epic", "Legendary" }
	end
	return tiers[i] or "Common"
end

local function isBest(p: Profile, item: FishItem): boolean
	local entry = p.index[item.speciesId]
	return entry ~= nil and entry.count > 1 and item.weightKg >= entry.bestKg
end

local Screen = {}
Screen.title = "Bag"
Screen.padTop = 62 -- tab row on the left starts right under the top beam (board 4.8)

function Screen.build(ctx)
	local body = ctx.body
	local tab = if ctx.args and ctx.args.tab then ctx.args.tab else "Fish"
	local bulk = ctx.args ~= nil and ctx.args.bulk == true
	local selected: string? = nil -- fish uid or gear id
	local profile: Profile? = nil
	local filter = {
		rarities = { Common = true, Uncommon = true } :: { [string]: boolean },
		sizes = { Small = true, Normal = true, Big = true } :: { [string]: boolean },
		keepBest = true,
	}

	-- Top bar -------------------------------------------------------------------------
	local bar = Kit.make(
		"Frame",
		{ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, W.TAB_H), Parent = body }
	)
	local render: (Profile) -> ()
	-- Five tabs plus Space and the action button: compact tabs so the row fits the panel.
	local tabsRow, selectTab = W.tabs({ "Fish", "Rods", "Bait", "Rides", "Spirits" }, function(name)
		tab, selected, bulk = name, nil, false
		if profile then
			render(profile)
		end
	end, { compact = true })
	tabsRow.Parent = bar
	selectTab(tab)
	local right = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(0, W.TAB_H),
		Parent = bar,
	}, { Kit.list(Enum.FillDirection.Horizontal, 14) })
	-- Divider, then "Space / 5 / 40" on two lines (board 4.2).
	Kit.make("Frame", {
		BackgroundColor3 = Color3.fromHex("a8794c"),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(3, 48),
		LayoutOrder = 0,
		Parent = right,
	}, { Kit.round() })
	local spaceText =
		Kit.title("", T.body, nil, { LineHeight = 0.95, LayoutOrder = 1, Parent = right })
	local actionBtn = W.button("Bulk sell", "teal", 164, Theme.S.btnHero)
	actionBtn.LayoutOrder = 2
	actionBtn.Parent = right

	-- Body: grid (left) + detail / filter (right) ----------------------------------------
	local main = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, W.TAB_H + 12),
		Size = UDim2.new(1, 0, 1, -(W.TAB_H + 12)),
		Parent = body,
	})
	-- Recessed tray the cards sit in (board 4.2).
	local tray = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromHex("ecd6ad"),
		Size = UDim2.new(1, -(DETAIL_W + GAP), 1, 0),
		Parent = main,
	}, { Kit.corner(S.radiusSm + 2), Kit.stroke(S.stroke, Color3.fromHex("b98c5e")) })
	local gridHost = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		Parent = tray,
	})
	local side = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, DETAIL_W, 1, 0),
		Parent = main,
	})

	local function clear(f: Instance)
		for _, c in f:GetChildren() do
			c:Destroy()
		end
	end

	local function emptyNote(text: string)
		Kit.text(text, T.body, {
			TextColor3 = Theme.INK2,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Parent = gridHost,
		})
	end

	-- Detail panel (board 4.2): rivet board, rarity pill across the top, framed art, one cream info
	-- tag, big buttons along the foot.
	local INFO_H = 40
	local BTN_H = 70
	local function detailCard(
		pillText: string,
		tier: string,
		icon: string,
		water: boolean
	): (Frame, Frame, Frame)
		local card = W.woodCard({ Size = UDim2.fromScale(1, 1), Parent = side })
		local colors = W.tierColors(tier)
		local pill = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12),
			Size = UDim2.new(1, -48, 0, 38),
			ZIndex = 3,
			Parent = card,
		}, {
			Kit.round(),
			Kit.stroke(S.stroke),
			Kit.make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(colors[1], colors[1]:Lerp(colors[2], 0.6)),
			}),
		})
		Kit.title(pillText, T.body, nil, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 4,
			Parent = pill,
		})
		-- Art takes whatever height the info tag and buttons leave, so there's no dead gap.
		local top = 60
		local art = Kit.make("Frame", {
			Position = UDim2.fromOffset(12, top),
			Size = UDim2.new(1, -24, 1, -(top + 10 + INFO_H + 12 + BTN_H + 14)),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ClipsDescendants = true,
			ZIndex = 2,
			Parent = card,
		}, {
			Kit.corner(S.radiusSm),
			Kit.stroke(S.stroke),
			Kit.make("UIGradient", {
				Rotation = if water then 90 else 110,
				Color = if water
					then ColorSequence.new(Color3.fromHex("63cbe0"), Color3.fromHex("1f8fb0"))
					else ColorSequence.new(colors[1], colors[2]),
			}),
		})
		if water then
			for k = 0, 3 do
				Kit.make("Frame", {
					BackgroundColor3 = if k % 2 == 1
						then Color3.fromHex("e58fb8")
						else Color3.fromHex("6cc28a"),
					BackgroundTransparency = 0.25,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(1, -18 - k * 11, 1, 8),
					Size = UDim2.fromOffset(9, 46 - k * 7),
					Rotation = 12 - k * 8,
					ZIndex = 2,
					Parent = art,
				}, { Kit.round() })
			end
		end
		local pic = Kit.icon(icon, 184, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.48),
			Size = UDim2.fromScale(0.84, 0.84),
			ZIndex = 3,
			Parent = art,
		})
		Kit.make("UIAspectRatioConstraint", { Parent = pic })
		local info = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 12, 1, -(14 + BTN_H + 12)),
			Size = UDim2.new(1, -24, 0, INFO_H),
			ZIndex = 2,
			Parent = card,
		})
		local buttons = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 12, 1, -14),
			Size = UDim2.new(1, -24, 0, BTN_H),
			ZIndex = 2,
			Parent = card,
		}, {
			Kit.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 10),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		return art, info, buttons
	end

	-- The one cream info tag under the art ("Earns +1K/s in your tank").
	local function infoTag(info: Frame, text: string)
		local tag = W.tag(text, INFO_H, { Size = UDim2.fromScale(1, 1), Parent = info })
		local l = tag:FindFirstChild("Label") :: TextLabel
		l.RichText = true
		l.TextSize = T.label
	end

	-- Fish -------------------------------------------------------------------------------------
	local function sortedBag(p: Profile): { FishItem }
		local list = table.clone(p.bag)
		table.sort(list, function(a, b)
			return (tonumber(a.uid) or 0) > (tonumber(b.uid) or 0)
		end)
		return list
	end

	local function sells(p: Profile, item: FishItem): boolean
		local rarity = Fish.byId[item.speciesId].rarity
		local rarityOn = filter.rarities[rarity]
			or (table.find(EPIC_PLUS, rarity) ~= nil and filter.rarities.EpicPlus == true)
		return rarityOn == true
			and filter.sizes[item.sizeId] == true
			and not (filter.keepBest and isBest(p, item))
	end

	local function renderFishSide(p: Profile)
		clear(side)
		local item: FishItem? = nil
		for _, f in p.bag do
			if f.uid == selected then
				item = f
			end
		end
		if not item then
			if p.bag[1] then
				item = sortedBag(p)[1]
				selected = item.uid
			else
				return
			end
		end
		local it = item :: FishItem
		local species = Fish.byId[it.speciesId]
		local art, info, buttons = detailCard(
			`{string.upper(species.rarity)} · {species.zone}`,
			species.rarity,
			it.speciesId,
			true
		)
		W.pill(Format.weight(it.weightKg), Color3.fromRGB(28, 40, 52), Theme.PAPER, {
			Font = Theme.DISPLAY,
			TextSize = T.title - 2,
			Size = UDim2.fromOffset(0, 36),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -8),
			ZIndex = 4,
			Parent = art,
		})
		local tags = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(1, -16, 0, 24),
			ZIndex = 4,
			Parent = art,
		}, { Kit.list(Enum.FillDirection.Horizontal, 6) })
		if it.sizeId ~= "Normal" then
			W.pill(
				string.upper(it.sizeId),
				Theme.GOLD,
				Color3.fromHex("4a3200"),
				{ LayoutOrder = 1, ZIndex = 4, Parent = tags }
			)
		end
		if it.mutation then
			W.pill(
				string.upper(it.mutation),
				Color3.fromHex("6c47bd"),
				Theme.PAPER,
				{ LayoutOrder = 2, ZIndex = 4, Parent = tags }
			)
		end
		if isBest(p, it) then
			W.pill(
				"★ BEST",
				Theme.PAPER,
				Color3.fromHex("b77a00"),
				{ LayoutOrder = 3, ZIndex = 4, Parent = tags }
			)
		end
		infoTag(
			info,
			`Earns <font color="#2a8a38">+{Format.short(Economy.tankIncome(p, it))}/s</font> in your tank`
		)
		local half = math.floor((DETAIL_W - 24 - 10) / 2)
		local place = W.button("Place", "orange", half, BTN_H)
		place.LayoutOrder = 1
		place.Parent = buttons
		local placeLabel = place:FindFirstChild("Label", true) :: TextLabel
		placeLabel.TextSize = T.title + 4
		Kit.pressable(place, function()
			Actions.send(Remotes.PlaceFish, it.uid)
			selected = nil
		end)
		-- Sell: "Sell" over coin + price, as on the board.
		local sell = W.button("", "green", half, BTN_H)
		sell.LayoutOrder = 2
		sell.Parent = buttons
		local sellContent = sell:FindFirstChildOfClass("Frame") :: Frame
		sellContent.Visible = false
		local stack = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
			Parent = sell,
		}, { Kit.list(Enum.FillDirection.Vertical, -2, Enum.HorizontalAlignment.Center) })
		local list = stack:FindFirstChildOfClass("UIListLayout") :: UIListLayout
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		Kit.title("Sell", T.title - 2, nil, { LayoutOrder = 1, ZIndex = 2, Parent = stack })
		local priceRow = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromOffset(0, 0),
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = stack,
		}, { Kit.list(Enum.FillDirection.Horizontal, 4) })
		Kit.icon("bw-ico-coin", 26, { LayoutOrder = 1, ZIndex = 2, Parent = priceRow })
		Kit.title(Format.short(Economy.sellValue(p, it)), T.title - 2, nil, {
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = priceRow,
		})
		Kit.pressable(sell, function()
			Actions.send(Remotes.SellFish, { it.uid })
			selected = nil
		end)
	end

	local function chip(
		parent: Instance,
		text: string,
		on: boolean,
		color: Color3?,
		onClick: () -> ()
	)
		local b = Kit.make("TextButton", {
			Text = text,
			Font = Theme.BODY_HEAVY,
			TextSize = T.caption,
			TextColor3 = if on then Theme.INK else Color3.fromHex("8a8170"),
			BackgroundColor3 = if on then Theme.PAPER else Color3.fromHex("f1eadb"),
			AutoButtonColor = false,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 28),
			Parent = parent,
		}, {
			Kit.corner(10),
			Kit.stroke(if on then 2.5 else 2, if on then Theme.LINE else Color3.fromHex("e0d6c1")),
			Kit.make("UIPadding", {
				PaddingLeft = UDim.new(0, if color then 24 else 12),
				PaddingRight = UDim.new(0, 12),
			}),
		})
		-- Rarity colour as a dot inside the padding (a bar on the edge collided with the border).
		if color then
			Kit.make("Frame", {
				BackgroundColor3 = color,
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.fromOffset(10, 10),
				Position = UDim2.new(0, -16, 0.5, 0),
				Parent = b,
			}, { Kit.round() })
		end
		b.Activated:Connect(onClick)
		return b
	end

	local function chipRow(parent: Instance, order: number): Frame
		return Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
			Parent = parent,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.fromOffset(108, 28),
				CellPadding = UDim2.fromOffset(8, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
	end

	local function renderFilter(p: Profile)
		clear(side)
		local card =
			Kit.card({ Size = UDim2.fromScale(1, 1), Radius = S.radius + 2, Parent = side })
		Kit.pad(S.pad).Parent = card
		local col = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, -56),
			Parent = card,
		}, { Kit.list(Enum.FillDirection.Vertical, 8) })
		Kit.text(
			"SELL THESE RARITIES",
			T.caption - 2,
			{ Font = Theme.BODY_HEAVY, TextColor3 = Theme.INK2, LayoutOrder = 2, Parent = col }
		)
		local rRow = chipRow(col, 3)
		for i, key in { "Common", "Uncommon", "Rare", "EpicPlus" } do
			local label = if key == "EpicPlus" then "Epic+" else key
			local c = chip(
				rRow,
				label,
				filter.rarities[key] == true,
				W.tierColors(if key == "EpicPlus" then "Epic" else key)[1],
				function()
					filter.rarities[key] = not filter.rarities[key]
					render(p)
				end
			)
			c.LayoutOrder = i
		end
		Kit.text(
			"SELL THESE SIZES",
			T.caption - 2,
			{ Font = Theme.BODY_HEAVY, TextColor3 = Theme.INK2, LayoutOrder = 4, Parent = col }
		)
		local sRow = chipRow(col, 5)
		for i, size in Sizes.list do
			local c = chip(sRow, size.id, filter.sizes[size.id] == true, nil, function()
				filter.sizes[size.id] = not filter.sizes[size.id]
				render(p)
			end)
			c.LayoutOrder = i
		end
		local keepRow = chipRow(col, 6)
		local k = chip(keepRow, "Keep bests", filter.keepBest, nil, function()
			filter.keepBest = not filter.keepBest
			render(p)
		end)
		k.Size = UDim2.fromOffset(140, 28)
		local count, total = 0, 0
		for _, item in p.bag do
			if sells(p, item) then
				count += 1
				total += Economy.sellValue(p, item)
			end
		end
		local buttons = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 48),
			Parent = card,
		}, {
			Kit.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local cancel = W.button("Cancel", "grey", 92, Theme.S.btn)
		cancel.Parent = buttons
		Kit.pressable(cancel, function()
			bulk = false
			render(p)
		end)
		local go = W.button(
			if count > 0 then `Sell {count} · {Format.short(total)}` else "Nothing to sell",
			if count > 0 then "green" else "locked",
			136,
			Theme.S.btn
		)
		go.LayoutOrder = 2
		go.Parent = buttons
		Kit.pressable(go, function()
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

	local function renderFish(p: Profile)
		clear(gridHost)
		if #p.bag == 0 then
			clear(side)
			emptyNote("Your Bag is empty. Cast to catch some fish!")
			return
		end
		-- Default to the newest fish so the gold ring and the detail card always agree.
		local stillThere = false
		for _, f in p.bag do
			if f.uid == selected then
				stillThere = true
			end
		end
		if not stillThere then
			selected = sortedBag(p)[1].uid
		end
		local grid = W.grid(Vector2.new(132, 206), 12)
		grid.Parent = gridHost
		for i, item in sortedBag(p) do
			local species = Fish.byId[item.speciesId]
			local tile = W.badge({
				tier = species.rarity,
				icon = item.speciesId,
				name = species.name,
				corner = Format.weight(item.weightKg),
				zone = species.zone,
				size = if item.sizeId == "Big"
						or item.sizeId == "Huge"
						or item.sizeId == "Colossal"
					then item.sizeId
					else nil,
			})
			tile.LayoutOrder = i
			tile.Parent = grid
			if bulk then
				local going = sells(p, item)
				local ring = tile:FindFirstChild("Ring") :: UIStroke
				ring.Color = if going then Color3.fromHex("ff9a2e") else Theme.LINE
				ring.Thickness = if going then 5 else S.stroke
				if not going then
					W.pill(if isBest(p, item) then "BEST" else "KEEP", Theme.PAPER, Theme.INK2, {
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.new(1, -4, 1, -34),
						ZIndex = 4,
						Parent = tile,
					})
				end
			else
				W.setSelected(tile, item.uid == selected)
				tile.Activated:Connect(function()
					selected = item.uid
					render(p)
				end)
			end
		end
		if bulk then
			renderFilter(p)
		else
			renderFishSide(p)
		end
	end

	-- Gear -------------------------------------------------------------------------------------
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
					if item.luck > 0
						then ` · +{math.floor(item.luck * 100)}% luck`
						else " · no bonus"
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

	local function renderGear(p: Profile, kind: string)
		clear(gridHost)
		clear(side)
		-- What's equipped right now (board 4.3): rod, bait and ride side by side.
		local STRIP_H = 72
		local strip = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -12, 0, STRIP_H),
			Position = UDim2.fromOffset(8, 6),
			Parent = gridHost,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.new(1 / 3, -8, 1, 0),
				CellPadding = UDim2.fromOffset(12, 0),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for i, k in { "Rods", "Bait", "Rides" } do
			local id = equippedId(p, k)
			local item: any = nil
			for _, g in gearList(k) do
				if g.id == id then
					item = g
				end
			end
			local on = k == kind
			local c = Kit.card({ LayoutOrder = i, Parent = strip, Radius = S.radius })
			c.BackgroundColor3 = if on then Color3.fromHex("eafaff") else Theme.PAPER
			if on then
				(c:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Theme.TEAL2
			end
			Kit.icon(id, 52, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				Parent = c,
			})
			Kit.text(
				if k == "Rods" then "ROD" elseif k == "Bait" then "BAIT" else "RIDE",
				T.caption - 4,
				{
					Font = Theme.BODY_HEAVY,
					TextColor3 = Theme.INK2,
					Position = UDim2.fromOffset(70, 10),
					Parent = c,
				}
			)
			Kit.text(if item then item.name else "—", T.label, {
				Font = Theme.DISPLAY,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(70, 24),
				Parent = c,
			})
			if item then
				Kit.text(statLine(k, item, p), T.caption - 4, {
					TextColor3 = Theme.INK2,
					Position = UDim2.fromOffset(70, 46),
					Parent = c,
				})
			end
		end
		local grid = W.grid(Vector2.new(132, 206), 12)
		grid.Position = UDim2.fromOffset(0, STRIP_H + 12)
		grid.Size = UDim2.new(1, 0, 1, -(STRIP_H + 12))
		grid.Parent = gridHost
		local list = gearList(kind)
		local current = equippedId(p, kind)
		if not selected then
			selected = current
		end
		for i, item in list do
			if owns(p, kind, item) then
				local tile = W.badge({
					tier = gearTier(kind, i, item),
					icon = item.id,
					name = item.name,
					gear = true,
					corner = if kind == "Rods"
						then Format.distance(item.reachKm * 1000)
						elseif kind == "Bait" then (if item.infinite
							then "∞"
							else "×" .. tostring(p.bait[item.id] or 0))
						else "×" .. item.rampMult,
				})
				tile.LayoutOrder = i
				tile.Parent = grid
				W.setSelected(tile, item.id == selected)
				if item.id == current then
					W.pill("EQUIPPED", Theme.GOLD, Color3.fromHex("4a3200"), {
						TextSize = T.caption - 4,
						Size = UDim2.fromOffset(0, 18),
						Position = UDim2.fromOffset(10, 38),
						ZIndex = 4,
						Parent = tile,
					})
				end
				tile.Activated:Connect(function()
					selected = item.id
					render(p)
				end)
			end
		end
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
		local art, info, buttons = detailCard(sel.item.name, sel.tier, sel.item.id, false)
		W.pill(`{string.upper(sel.tier)} · {kindWord}`, Color3.fromRGB(28, 40, 52), Theme.PAPER, {
			Font = Theme.DISPLAY,
			TextSize = T.label,
			Size = UDim2.fromOffset(0, 30),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -8),
			ZIndex = 4,
			Parent = art,
		})
		infoTag(info, statLine(kind, sel.item, p))
		local full = DETAIL_W - 24
		if sel.item.id == current then
			local o = W.owned("Equipped", full, BTN_H - 10)
			o.Parent = buttons
		else
			local eq = W.button("Equip", "teal", full, BTN_H - 6)
			eq.Parent = buttons
			local eqLabel = eq:FindFirstChild("Label", true) :: TextLabel
			eqLabel.TextSize = T.title + 2
			local kindKey = if kind == "Rods"
				then "rod"
				elseif kind == "Bait" then "bait"
				else "ride"
			Kit.pressable(eq, function()
				Actions.send(Remotes.Equip, kindKey, sel.item.id)
			end)
		end
	end

	-- Spirits ------------------------------------------------------------------------------------
	-- Bought on the Spirits page or won in Draws; equipped here. Slots: 1, or 2 from Rebirth 3.
	local function renderSpirits(p: Profile)
		clear(gridHost)
		clear(side)
		local slots = Spirits.slots(p.rebirths)
		local equipped = p.spiritsEquipped or {}
		-- Slot strip: what's equipped in each slot, the locked 2nd slot says how to open it.
		local STRIP_H = 72
		local strip = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -12, 0, STRIP_H),
			Position = UDim2.fromOffset(8, 6),
			Parent = gridHost,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.new(0.5, -6, 1, 0),
				CellPadding = UDim2.fromOffset(12, 0),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for slot = 1, 2 do
			local id = equipped[slot]
			local spirit = id and Spirits.byId[id]
			local open = slot <= slots
			local c = Kit.card({ LayoutOrder = slot, Parent = strip, Radius = S.radius })
			c.BackgroundColor3 = if open then Theme.PAPER else Color3.fromHex("ece4d4")
			Kit.icon(
				if spirit then spirit.id elseif open then "spirit-bubble-wisp" else "bw-ico-lock",
				52,
				{
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 10, 0.5, 0),
					ImageTransparency = if spirit or not open then 0 else 0.7,
					Parent = c,
				}
			)
			Kit.text(`SPIRIT SLOT {slot}`, T.caption - 4, {
				Font = Theme.BODY_HEAVY,
				TextColor3 = Theme.INK2,
				Position = UDim2.fromOffset(70, 10),
				Parent = c,
			})
			Kit.text(if spirit then spirit.name elseif open then "Empty" else "Locked", T.label, {
				Font = Theme.DISPLAY,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(70, 24),
				Parent = c,
			})
			Kit.text(
				if spirit
					then spirit.text
					elseif open then "Pick a spirit below"
					else `Opens at Rebirth {Spirits.SECOND_SLOT_REBIRTH}`,
				T.caption - 4,
				{ TextColor3 = Theme.INK2, Position = UDim2.fromOffset(70, 46), Parent = c }
			)
		end
		local owned = {}
		for _, s in Spirits.list do
			if p.spirits[s.id] then
				table.insert(owned, s)
			end
		end
		if #owned == 0 then
			Kit.text("No spirits yet. Win them in Draws\nor buy them with Pearls.", T.body, {
				TextColor3 = Theme.INK2,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.55),
				Parent = gridHost,
			})
			return
		end
		local grid = W.grid(Vector2.new(132, 206), 12)
		grid.Position = UDim2.fromOffset(0, STRIP_H + 12)
		grid.Size = UDim2.new(1, 0, 1, -(STRIP_H + 12))
		grid.Parent = gridHost
		if not selected or not p.spirits[selected] then
			selected = equipped[1] or owned[1].id
		end
		for i, s in owned do
			local tile = W.badge({
				tier = s.rarity,
				icon = s.id,
				name = s.name,
				gear = true,
			})
			tile.LayoutOrder = i
			tile.Parent = grid
			W.setSelected(tile, s.id == selected)
			if table.find(equipped, s.id) then
				W.pill("EQUIPPED", Theme.GOLD, Color3.fromHex("4a3200"), {
					TextSize = T.caption - 4,
					Size = UDim2.fromOffset(0, 18),
					Position = UDim2.fromOffset(10, 38),
					ZIndex = 4,
					Parent = tile,
				})
			end
			tile.Activated:Connect(function()
				selected = s.id
				render(p)
			end)
		end
		local sel = Spirits.byId[selected :: string]
		if not sel then
			return
		end
		local art, info, buttons = detailCard(sel.name, sel.rarity, sel.id, false)
		W.pill(`{string.upper(sel.rarity)} · SPIRIT`, Color3.fromRGB(28, 40, 52), Theme.PAPER, {
			Font = Theme.DISPLAY,
			TextSize = T.label,
			Size = UDim2.fromOffset(0, 30),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -8),
			ZIndex = 4,
			Parent = art,
		})
		infoTag(info, sel.text)
		local full = DETAIL_W - 24
		local isOn = table.find(equipped, sel.id) ~= nil
		local word = if isOn then "Unequip" elseif #equipped >= slots then "Swap in" else "Equip"
		local b = W.button(word, if isOn then "grey" else "teal", full, BTN_H - 6)
		b.Parent = buttons
		local label = b:FindFirstChild("Label", true) :: TextLabel
		label.TextSize = T.title + 2
		Kit.pressable(b, function()
			Actions.send(Remotes.EquipSpirit, sel.id)
		end)
	end

	-- Render ---------------------------------------------------------------------------------------
	local actionConn: RBXScriptConnection? = nil
	render = function(p: Profile)
		profile = p
		spaceText.Text = "Space\n" .. `{#p.bag} / {Economy.bagSize(p)}`
		if actionConn then
			actionConn:Disconnect()
		end
		if tab == "Fish" then
			W.setButton(
				actionBtn,
				if bulk then "Done" else "Bulk sell",
				if bulk then "orange" else "teal"
			)
			actionConn = actionBtn.Activated:Connect(function()
				bulk = not bulk
				render(p)
			end)
			renderFish(p)
		elseif tab == "Spirits" then
			W.setButton(actionBtn, "Get more", "orange")
			actionConn = actionBtn.Activated:Connect(function()
				ctx.open("Draws", { tab = "Spirits" })
			end)
			renderSpirits(p)
		else
			W.setButton(actionBtn, "★ Equip best", "orange")
			actionConn = actionBtn.Activated:Connect(function()
				local best = bestOf(p, tab)
				if best and best.id ~= equippedId(p, tab) then
					local kindKey = if tab == "Rods"
						then "rod"
						elseif tab == "Bait" then "bait"
						else "ride"
					Actions.send(Remotes.Equip, kindKey, best.id)
					selected = best.id
				end
			end)
			renderGear(p, tab)
		end
	end

	return { render = render }
end

return Screen
