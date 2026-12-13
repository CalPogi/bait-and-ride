--!strict
-- Robux store (board 4.11): Passes | Boosts | Coins. Passes opens on the VIP hero card with the other
-- passes (and the one-time Starter Pack) in a 3 Ã— 2 grid beside it. Fish and rarities are never for sale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local StoreData = require(ReplicatedStorage.Shared.Data.Store)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Catalog = require(script.Parent.Parent.Ui.Catalog)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local T, S = Theme.T, Theme.S
local HERO_ID = "vip"
local HERO_W = 320
local CARD_H = 208 -- minimum; the grid stretches two rows to fill the height

local Screen = {}
Screen.title = "Store"
Screen.padTop = 62 -- tab row on the left starts right under the top beam (board 4.8)

local function owns(p: Profile, item: StoreData.StoreItem): boolean
	return item.kind == "pass" and p.passes[item.id] == true
end

local function action(slot: Frame, p: Profile, item: StoreData.StoreItem)
	if owns(p, item) then
		W.fill(W.owned("Owned", nil, S.btn), slot)
		return
	end
	local b = W.button(`R$ {item.robux}`, "green", nil, S.btn)
	W.fill(b, slot)
	local l = b:FindFirstChild("Label", true) :: TextLabel
	l.TextSize = T.title - 2
	Kit.pressable(b, function()
		Actions.send(Remotes.BuyStore, item.id)
	end)
end

-- Tall VIP card (board 4.11): pink card in a gold frame, "BEST SELLER" ribbon, the crown, a wooden
-- "GAME PASS" tag, the name on a pink banner, perks centred, big price button.
local function hero(parent: Instance, p: Profile, item: StoreData.StoreItem)
	local card = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(0, HERO_W, 1, 0),
		Parent = parent,
	}, {
		Kit.corner(S.radiusSm + 2),
		Kit.stroke(5, Color3.fromHex("e8b33a")),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("ffe3ee"), Color3.fromHex("ffb3d1")),
		}),
	})
	Kit.make("UIStroke", {
		Thickness = 2,
		Color = Theme.LINE,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-4, -4),
			Size = UDim2.new(1, 8, 1, 8),
			Parent = card,
		}, { Kit.corner(S.radiusSm + 6) }),
	})
	W.pins(card, 8, 10)
	-- Sunburst rays behind the crown (board 4.11).
	local rays = Kit.icon("bw-sunburst", 300, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.22),
		ImageColor3 = Color3.fromHex("fff4f8"),
		ImageTransparency = 0.15,
		Parent = card,
	})
	rays.Size = UDim2.fromOffset(HERO_W - 10, HERO_W - 10)
	local icon = Kit.icon(item.icon, 170, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.22),
		ZIndex = 2,
		Parent = card,
	})
	icon.Size = UDim2.fromOffset(170, 170)
	if item.tag then
		-- Red ribbon tag across the top-left corner, two lines ("BEST / SELLER").
		local rib = W.ribbonTag(string.upper((string.gsub(item.tag, " ", "\n", 1))), 150, -18)
		rib.Position = UDim2.fromOffset(-22, -12)
		rib.Parent = card
	end
	local kicker = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.43),
		Size = UDim2.fromOffset(176, 38),
		ZIndex = 3,
		Parent = card,
	})
	W.plank("grey", kicker, 38)
	Kit.title("GAME PASS", T.label + 1, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 4,
		Parent = kicker,
	})
	local banner = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.43, 48),
		Size = UDim2.fromOffset(196, 64),
		ZIndex = 3,
		Parent = card,
	}, {
		Kit.corner(18),
		Kit.stroke(3),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("ff5fa2"), Color3.fromHex("c72f7a")),
		}),
	})
	Kit.title(item.name, 58, Theme.GOLD, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 4,
		Parent = banner,
	})
	-- Gold laurels around the name banner.
	local laurels = Kit.icon("bw-laurels", 100, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
		Parent = card,
	}) :: ImageLabel
	laurels.ScaleType = Enum.ScaleType.Stretch -- Kit.icon sets Fit; the pair must span the banner
	-- Behind the banner: one branch curls out past each end (board 4.11), the stems stay hidden.
	laurels.AnchorPoint = Vector2.new(0.5, 0.5)
	laurels.Position = UDim2.new(0.5, 0, 0.43, 48 + 30)
	laurels.Size = UDim2.fromOffset(HERO_W - 10, 124)
	Kit.text(item.meta, T.title - 4, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.None,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.43, 136),
		Size = UDim2.new(1, -36, 0, 56),
		ZIndex = 3,
		Parent = card,
	})
	local slot = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(1, -40, 0, S.btnHero),
		ZIndex = 3,
		Parent = card,
	})
	if owns(p, item) then
		W.fill(W.owned("Owned", nil, S.btnHero), slot)
	else
		local b = W.button(`R$ {item.robux}`, "green", nil, S.btnHero)
		W.fill(b, slot)
		local l = b:FindFirstChild("Label", true) :: TextLabel
		l.TextSize = T.title + 2
		Kit.pressable(b, function()
			Actions.send(Remotes.BuyStore, item.id)
		end)
	end
end

function Screen.build(ctx)
	local body = ctx.body
	local tab = if ctx.args and ctx.args.tab then ctx.args.tab else "Passes"
	local profile: Profile? = nil
	local bar = Kit.make(
		"Frame",
		{ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, W.TAB_H), Parent = body }
	)
	local host = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, W.TAB_H + 8),
		Size = UDim2.new(1, 0, 1, -(W.TAB_H + 8) - Catalog.TIP_SPACE),
		Parent = body,
	})

	local function fill(p: Profile)
		host:ClearAllChildren()
		local heroItem: StoreData.StoreItem? = nil
		local rest = {}
		for _, item in StoreData.items do
			if item.tab == tab then
				if tab == "Passes" and item.id == HERO_ID then
					heroItem = item
				else
					table.insert(rest, item)
				end
			end
		end
		-- Hero sits inside the grid's padding so its top/bottom line up with the cards.
		local gridX = 0
		if heroItem then
			local holder = Kit.make("Frame", {
				BackgroundTransparency = 1,
				-- as tall as the two card rows (the padding matches the grid's)
				Size = UDim2.new(0, HERO_W + 8, 1, 0),
				Parent = host,
			}, {
				Kit.make("UIPadding", {
					PaddingLeft = UDim.new(0, 8),
					PaddingTop = UDim.new(0, 10),
					PaddingBottom = UDim.new(0, 10),
				}),
			})
			hero(holder, p, heroItem)
			gridX = HERO_W + 8
		end
		local grid = W.grid(if heroItem then Vector2.new(240, CARD_H) else Catalog.CELL_WIDE, 16, 2)
		grid.Position = UDim2.fromOffset(gridX, 0)
		grid.Size = UDim2.new(1, -gridX, 1, 0)
		grid.Parent = host
		if not heroItem then
			-- Short tabs (2-3 items) sit centred instead of hugging the left edge.
			(grid:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout).HorizontalAlignment =
				Enum.HorizontalAlignment.Center
		end
		for i, item in rest do
			local card, slot = W.card({
				tier = item.rarity,
				icon = item.icon,
				name = item.name,
				meta = item.meta,
				corner = if item.tag
					then string.upper((string.gsub(item.tag, " ", "\n", 1)))
					else nil,
				big = true,
			})
			card.LayoutOrder = i
			card.Parent = grid
			action(slot, p, item)
		end
	end

	local tabs, selectTab = W.tabs({ "Passes", "Boosts", "Coins", "Pearls" }, function(name)
		tab = name
		if profile then
			fill(profile)
		end
	end)
	tabs.Parent = bar
	selectTab(tab)
	-- Pearl balance top-right (pearls are what the Spirits screen spends).
	local wallet, pearlAmount = W.wallet("pearl")
	wallet.AnchorPoint = Vector2.new(1, 0)
	wallet.Position = UDim2.fromScale(1, 0)
	wallet.Parent = bar
	local tipBar = Catalog.tip("Passes are forever. Fish and rarities are never for sale.")
	tipBar.AnchorPoint = Vector2.new(0.5, 1)
	tipBar.Position = UDim2.new(0.5, 0, 1, Catalog.TIP_DROP)
	tipBar.Parent = body
	return {
		render = function(p: Profile)
			profile = p
			pearlAmount.Text = Format.short(p.pearls)
			fill(p)
		end,
	}
end

return Screen
