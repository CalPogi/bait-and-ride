--!strict
-- Draws (Brain/Design/Draws.md): three Pearl banners, Spirits, Limited Rods and Limited Boards.
-- Every banner shows the odds of each prize, the Legendary pity, and that duplicates turn into
-- pearls. Where paid random items are restricted, the buttons are replaced by a note and a way to
-- buy spirits directly. Buy-only like every shop: owned prizes show "Owned" and open the Bag,
-- where spirits and gear are equipped.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Draws = require(ReplicatedStorage.Shared.Data.Draws)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Catalog = require(script.Parent.Parent.Ui.Catalog)
local DrawReveal = require(script.Parent.Parent.Ui.DrawReveal)
local Actions = require(script.Parent.Parent.Actions)
local State = require(script.Parent.Parent.State)

type Profile = Types.PlayerProfile
type Banner = Draws.Banner
type Prize = Draws.Prize

local T, S = Theme.T, Theme.S

local TABS = { "Spirits", "Rods", "Boards" }
local TAB_BANNER = { Spirits = "spirits", Rods = "rods", Boards = "boards" }

local BAR_H = W.TAB_H
local TIP_H = Catalog.TIP_SPACE
local SIDE_W = 372
local GAP = 16
local ROW_H = 31

local Screen = {}
Screen.title = "Draws"
Screen.padTop = 62 -- tab row on the left starts right under the top beam (board 4.8)

local function pct(banner: Banner, prize: Prize): string
	local v = Draws.percent(banner, prize)
	return if v >= 10 then string.format("%.0f%%", v) else string.format("%.1f%%", v)
end

-- Prizes worth showing big: everything on the spirit banner, the Epic+ gear on the others.
local function featured(banner: Banner): { Prize }
	local out = {}
	for _, p in banner.prizes do
		if p.kind == "spirit" or p.kind == "rod" or p.kind == "ride" then
			table.insert(out, p)
		end
	end
	return out
end

local function chip(text: string, height: number): Frame
	local t = W.tag(text, height)
	local label = t:FindFirstChild("Label") :: TextLabel
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextSize = T.body
	return t
end

function Screen.build(ctx)
	local body = ctx.body
	local player = Players.LocalPlayer :: Player
	local bannerId = "spirits"
	local profile: Profile? = nil

	local root = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = body,
	})

	-- Top bar: banner tabs and the pearl wallet.
	local bar = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, BAR_H),
		Parent = root,
	})
	-- Right side of the bar: "Buy directly" (Spirits banner only), then the pearl wallet.
	local right = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0, 500, 1, 0),
		Parent = bar,
	}, { Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Right) })
	local wallet, amount = W.wallet("pearl")
	wallet.LayoutOrder = 2
	wallet.Parent = right

	local main = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, BAR_H + 14),
		Size = UDim2.new(1, 0, 1, -(BAR_H + 14) - TIP_H),
		Parent = root,
	})

	local tipBar = Catalog.tip(
		"Every chance is shown. <b>Duplicates turn into pearls.</b> Limited gear is never sold and stays on Rebirth."
	)
	tipBar.AnchorPoint = Vector2.new(0.5, 1)
	tipBar.Position = UDim2.new(0.5, 0, 1, Catalog.TIP_DROP)
	tipBar.Parent = root

	-- Left: the showcase card. Right: odds, pity and the draw buttons.
	local show = W.woodCard({
		Size = UDim2.new(1, -(SIDE_W + GAP), 1, 0),
		Parent = main,
	})
	local side = W.woodCard({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, SIDE_W, 1, 0),
		Parent = main,
	})

	-- The banner name is already on the tab, so the cards take the whole showcase (the old title
	-- row is kept hidden for the name/tagline text other code sets).
	local head = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Visible = false,
		Position = UDim2.fromOffset(22, 6),
		Size = UDim2.new(1, -220, 0, 44),
		Parent = show,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local showTitle = Kit.title("", T.display, nil, { LayoutOrder = 1, Parent = head })
	local showSub = Kit.text("", T.label, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK2,
		LayoutOrder = 2,
		Parent = head,
	})
	-- Spirits banner only: buy a spirit directly (the non-random way in).
	local buyDirect = W.button("Buy directly", "grey", nil, W.TAB_H - 12, "spirit-bubble-wisp")
	buyDirect.LayoutOrder = 1
	buyDirect.Parent = right
	Kit.pressable(buyDirect, function()
		ctx.open("Spirits")
	end)
	local tiles = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 1, -14),
		Parent = show,
	})

	-- Side panel contents.
	local oddsBand = W.band("Odds", "teal", 44)
	oddsBand.Position = UDim2.fromOffset(12, 12)
	oddsBand.Size = UDim2.new(1, -24, 0, 44)
	oddsBand.Parent = side
	local odds = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(22, 64),
		Size = UDim2.new(1, -44, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = side,
	}, { Kit.list(Enum.FillDirection.Vertical, 0) })

	local foot = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.new(1, -32, 0, 150),
		Parent = side,
	})
	local pityText = Kit.text("", T.label, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		Parent = foot,
	})
	local pityTrack, pityFill = W.meter(nil, 16)
	pityTrack.Position = UDim2.fromOffset(0, 30)
	pityTrack.Parent = foot

	local buttons = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 92),
		Parent = foot,
	})
	local function drawButton(count: number, x: number, style: string): (TextButton, TextLabel)
		local col = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(x, if x == 0 then 0 else 6, 0, 0),
			Size = UDim2.new(0.5, -6, 1, 0),
			Parent = buttons,
		})
		Kit.text(`Draw ×{count}`, T.label, {
			Font = Theme.DISPLAY,
			TextColor3 = Theme.INK,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Parent = col,
		})
		local b = W.button("0", style, nil, S.btnHero, "pearl")
		b.AutomaticSize = Enum.AutomaticSize.None
		b.AnchorPoint = Vector2.new(0, 1)
		b.Position = UDim2.fromScale(0, 1)
		b.Size = UDim2.new(1, 0, 0, S.btnHero)
		b.Parent = col
		Kit.pressable(b, function()
			Actions.send(Remotes.Draw, bannerId, count)
		end)
		return b, col:FindFirstChildOfClass("TextLabel") :: TextLabel
	end
	local draw1 = drawButton(1, 0, "teal")
	local draw10 = drawButton(10, 0.5, "orange")

	local blocked = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 92),
		Visible = false,
		Parent = foot,
	})
	Kit.text(
		"Draws aren't available where you are.\nSpirits can still be bought directly.",
		T.label,
		{
			Font = Theme.DISPLAY,
			TextColor3 = Theme.INK,
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, 0, 0, 50),
			Parent = blocked,
		}
	)

	local function isBlocked(): boolean
		-- Unknown (attribute not set yet) counts as blocked, like on the server.
		return player:GetAttribute("DrawsRestricted") ~= false
	end

	local function renderTiles(banner: Banner, p: Profile)
		for _, c in tiles:GetChildren() do
			c:Destroy()
		end
		local list = featured(banner)
		local spirits = banner.id == "spirits"
		-- The cards fill the showcase: 7 spirits in a 4 × 2 grid, the 3 limited items in one tall row.
		local cols = if spirits then 4 else math.max(#list, 1)
		local rows = math.ceil(#list / cols)
		local gap = if spirits then 12 else GAP + 4
		local host = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -28, 1, -14),
			Parent = tiles,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.new(
					1 / cols,
					-gap * (cols - 1) / cols,
					1 / rows,
					-gap * (rows - 1) / rows
				),
				CellPadding = UDim2.fromOffset(gap, gap),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for i, prize in list do
			local owned = Draws.owned(p, prize)
			local card, slot = W.card({
				tier = prize.rarity,
				icon = prize.icon,
				name = prize.name,
				meta = prize.label,
				big = not spirits,
			})
			card.LayoutOrder = i
			card.Parent = host
			if owned then
				-- Equipping lives in the Bag; the card takes you there.
				W.fill(W.owned("Owned", nil, S.btnSm + 4), slot)
				local bagTab = if prize.kind == "spirit"
					then "Spirits"
					elseif prize.kind == "rod" then "Rods"
					else "Rides"
				card.Activated:Connect(function()
					ctx.open("Bag", { tab = bagTab })
				end)
			else
				W.fill(
					chip(`{pct(banner, prize)} chance`, if spirits then S.btnSm + 4 else S.btn),
					slot
				)
			end
		end
	end

	local function renderOdds(banner: Banner)
		for _, c in odds:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, prize in banner.prizes do
			local row = Kit.make("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, ROW_H),
				LayoutOrder = i,
				Parent = odds,
			})
			local colors = W.tierColors(prize.rarity)
			Kit.make("Frame", {
				BackgroundColor3 = colors[1],
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(18, 18),
				Parent = row,
			}, { Kit.corner(5), Kit.stroke(2) })
			Kit.text(prize.name, T.label, {
				Font = Theme.DISPLAY,
				TextColor3 = Theme.INK,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				AutomaticSize = Enum.AutomaticSize.None,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 28, 0.5, 0),
				Size = UDim2.new(1, -110, 1, 0),
				Parent = row,
			})
			Kit.text(pct(banner, prize), T.label, {
				Font = Theme.DISPLAY,
				TextColor3 = colors[2],
				TextXAlignment = Enum.TextXAlignment.Right,
				AutomaticSize = Enum.AutomaticSize.None,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.new(0, 80, 1, 0),
				Parent = row,
			})
		end
	end

	local function render(p: Profile)
		profile = p
		local banner = Draws.byId[bannerId]
		amount.Text = Format.short(p.pearls)
		showTitle.Text = banner.name
		showSub.Text = banner.tagline
		buyDirect.Visible = banner.id == "spirits"
		renderTiles(banner, p)
		renderOdds(banner)
		if banner.pity then
			local done = (p.drawPity or {})[banner.id] or 0
			pityText.Text = `Legendary or better within {banner.pity - done} draws`
			W.setMeter(pityFill, done / banner.pity)
			pityText.Visible, pityTrack.Visible = true, true
		else
			pityText.Text = "Duplicates refund pearls"
			pityTrack.Visible = false
		end
		local restricted = isBlocked()
		buttons.Visible = not restricted
		blocked.Visible = restricted
		W.setButton(
			draw1,
			tostring(banner.cost1),
			if p.pearls >= banner.cost1 then "teal" else "locked"
		)
		W.setButton(
			draw10,
			tostring(banner.cost10),
			if p.pearls >= banner.cost10 then "orange" else "locked"
		)
	end

	local tabRow, selectTab = W.tabs(TABS, function(name: string)
		bannerId = TAB_BANNER[name]
		if profile then
			render(profile)
		end
	end)
	tabRow.AnchorPoint = Vector2.new(0, 0.5)
	tabRow.Position = UDim2.fromScale(0, 0.5)
	tabRow.Parent = bar
	-- ctx.args.tab opens a banner directly (e.g. { tab = "Rods" } from a shop link or a test).
	local startTab = if ctx.args and TAB_BANNER[ctx.args.tab] then ctx.args.tab else "Spirits"
	bannerId = TAB_BANNER[startTab]
	selectTab(startTab)

	-- Results play full screen over everything (DrawReveal): shooting star, one-by-one reveals,
	-- then the row of cards. Again draws the same count on the same banner.
	local function showResults(id: string, results: { any })
		local banner = Draws.byId[id]
		if not banner or not root.Parent then
			return
		end
		local items: { DrawReveal.Item } = {}
		for _, r in results do
			local prize = banner.prizes[r.index]
			if prize then
				table.insert(items, {
					name = prize.name,
					icon = prize.icon,
					rarity = prize.rarity,
					label = prize.label,
					new = r.new == true,
					refund = r.refund or 0,
				})
			end
		end
		local count = #results
		local cost = if count == 1 then banner.cost1 else banner.cost10
		DrawReveal.play(items, `Again ×{count} · {cost}`, function()
			Actions.send(Remotes.Draw, banner.id, count)
		end)
	end

	local conn: RBXScriptConnection
	conn = State.DrawResult:Connect(function(id: string, results: { any })
		if not root.Parent then
			conn:Disconnect()
			return
		end
		showResults(id, results)
	end)
	player:GetAttributeChangedSignal("DrawsRestricted"):Once(function()
		if profile and root.Parent then
			render(profile)
		end
	end)

	return { render = render }
end

return Screen
