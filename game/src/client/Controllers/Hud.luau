--!strict
-- Main HUD: travel bar + hotbar (final board 3.1) and the cast / tow focus modes (3.2).
-- Every size comes from Theme.T (text) and Theme.S (controls): no one-off numbers, so elements
-- stay consistent with each other. One UIScale maps the design canvas to the screen:
--   desktop/tablet: 1600×1000 canvas
--   wide phones:    1200×560 canvas, plus a compact arrangement that keeps the thumbstick
--                   (bottom-left) and jump button (bottom-right) clear: 2×2 menu, 7-slot hotbar,
--                   stock + weather merged into one status card, Cast above the jump button.
-- The GUI ignores Roblox's top inset so the travel bar sits in the top row beside Roblox's buttons.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Types = require(ReplicatedStorage.Shared.Types)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Weather = require(ReplicatedStorage.Shared.Data.Weather)
local DailyData = require(ReplicatedStorage.Shared.Data.Daily)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Catch = require(ReplicatedStorage.Shared.Catch)
local CastZone = require(ReplicatedStorage.Shared.CastZone)

local State = require(script.Parent.Parent.State)
local Actions = require(script.Parent.Parent.Actions)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Icons = require(script.Parent.Parent.Ui.Icons)
local Router = require(script.Parent.Parent.Ui.Router)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem

local T, S = Theme.T, Theme.S
local H, V = Enum.FillDirection.Horizontal, Enum.FillDirection.Vertical
local CENTER = Enum.HorizontalAlignment.Center
local SOFT_LINE = Color3.fromRGB(207, 225, 234)
local WARN = Color3.fromRGB(192, 86, 58)
local WHITE = Color3.new(1, 1, 1)
local OUTLINE = "281c16" -- the HUD mock's text outline (tools/ui-match/mock-hud3.ps1)

-- Numbers of the HUD mock, in its 1672×941 px. The hotbar scales them by one factor (build).
-- Spacing is looser than the mock (Kiel, 2026-12-26): 10 between slots, the end slots clear of the tray's
-- bolts (they reach 36 px in) by the same 10, and the row centred in the tray.
local SLOT_W, SLOT_H, SLOT_PITCH, SLOT_Y = 88, 86, 98, 19.5
local TRAY_H, TRAY_PAD_L, TRAY_PAD_R, TRAY_CAP = 125, 46, 46, 70
local BAG_W, BAG_H, BAG_GAP = 132, 122, 10
local NUM_EM, LABEL_EM = 27.8, 19.6 -- slot number, weight / count
local ICON_W, ICON_H, ICON_CX, ICON_CY = 70, 50, 45, 38 -- item icon box inside a slot
local BADGE = 34
-- Menu buttons that can show an alert badge (Index, Draws and Store have nothing to collect).
local ALERTS: { [string]: boolean } = { Daily = true, Rewards = true, Rebirth = true }

local Hud = {}

local gui: ScreenGui
local canvas: Frame
local uiScale: UIScale
local phone = false
local scale = 1
local insetTop = 0 -- Roblox top bar height, in design px
local ui: { [string]: any } = {}
local shownCoins = Instance.new("NumberValue")
local newestUid: string? = nil
local toastToken = 0
local slotActions: { [number]: () -> () } = {}
-- Set once renderPhase exists: re-applies phase visibility (used by the weather readout toggle).
local renderPhaseHook: () -> () = function() end
-- At the throwing line (shared/CastZone): the Cast button replaces the hotbar there.
local atLine = false

-- Small builders ------------------------------------------------------------------

local function place(g: GuiObject, anchorX: number, anchorY: number, x: number, y: number)
	g.AnchorPoint = Vector2.new(anchorX, anchorY)
	g.Position = UDim2.new(anchorX, x, anchorY, y)
end

local function row(gap: number, props: { [string]: any }?): Frame
	local p: { [string]: any } = {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
	}
	for k, v in props or {} do
		p[k] = v
	end
	local f = Kit.make("Frame", p)
	Kit.list(H, gap).Parent = f
	return f
end

local function column(
	gap: number,
	props: { [string]: any }?,
	align: Enum.HorizontalAlignment?
): Frame
	local p: { [string]: any } = {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
	}
	for k, v in props or {} do
		p[k] = v
	end
	local f = Kit.make("Frame", p)
	Kit.list(V, gap, align).Parent = f
	return f
end

-- Rounded pill with caption text (counts, tags, NEW).
local function pill(color: Color3, textColor: Color3, props: { [string]: any }?): TextLabel
	local p: { [string]: any } = {
		Text = "",
		Font = Theme.BODY_HEAVY,
		TextSize = T.caption,
		TextColor3 = textColor,
		BackgroundColor3 = color,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, S.pill),
	}
	for k, v in props or {} do
		p[k] = v
	end
	return Kit.make("TextLabel", p, {
		Kit.round(),
		Kit.stroke(2),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
end

-- Card with standard padding and outline that grows to fit a vertical stack of children.
local function stackCard(width: number?): (Frame, Frame)
	local card = Kit.card({
		AutomaticSize = if width then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(width or 0, 0),
		Radius = S.radius,
	})
	Kit.pad(S.pad, S.pad - 2).Parent = card
	local body =
		column(S.gap, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y })
	body.Parent = card
	return card, body
end

-- The mock's At: the whole image at width w (height from its aspect), centred on (cx, cy).
local function at(s: Canvas.Surface, name: string, cx: number, cy: number, w: number): ImageLabel
	local h = w / Canvas.aspect(name)
	return Canvas.img(s, name, cx - w / 2, cy - h / 2, w, h)
end

-- Travel button: a wooden plank hanging from two ropes (hud-nav-sign, 1024×541 uploaded; the plank is
-- its lower 385/762, the ropes run up past the top of the screen). The button is the plank only; the
-- art reaches above it. Rope knots, rivets and plank ends keep their shape (caps up to source x 335 and
-- from 1112 of 1441), only the middle between the ropes shrinks.
local PLANK_H = 94
local SIGN_ART_H = PLANK_H * 762 / 385
local ROPE_H = SIGN_ART_H * 377 / 762
local SIGN_CAP_L, SIGN_CAP_R = 335 * 1024 / 1441, (1441 - 1112) * 1024 / 1441
local PLANK_TOP = 38 -- screen y of the plank's top edge
local function travelSign(text: string, iconLayer: string): TextButton
	local w = if phone then 196 else 226 -- 226:94 = the mock's 240×100 plank; phones have less room
	local b = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(w, PLANK_H),
	})
	Canvas.capped(Canvas.on(b), "hud-nav-sign", 0, -ROPE_H, w, SIGN_ART_H, SIGN_CAP_L, SIGN_CAP_R)
	-- Icon (mock box 84×70 in a 240×100 plank) + gap + word, centred together on the plank.
	local k = PLANK_H / 100
	local ih = math.min(84 * k / Canvas.aspect(iconLayer), 70 * k)
	local iw = ih * Canvas.aspect(iconLayer)
	local body = row(10 * k, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
		Parent = b,
	})
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(iw, ih),
		LayoutOrder = 1,
		Parent = body,
	})
	Canvas.img(Canvas.on(holder), iconLayer, 0, 0, iw, ih)
	Kit.title(text, T.title + 4, nil, { LayoutOrder = 2, Parent = body })
	return b
end

-- Menu button: a loose sticker icon with its name under it (no box), so the left edge stays light.
local function menuButton(text: string, iconId: string): TextButton
	local b = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(S.menu + 16, S.menu + T.label + 6),
	})
	if Icons[iconId] then
		Kit.icon(iconId, S.menu + 6, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Parent = b,
		})
	else -- uploaded layer art (hud-store), fitted like Kit.icon: S.menu + 6 square at the top centre
		Canvas.fit(
			Canvas.on(b),
			iconId,
			(S.menu + 16) / 2,
			(S.menu + 6) / 2,
			S.menu + 6,
			S.menu + 6
		)
	end
	Kit.title(text, T.label + 3, nil, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		ZIndex = 2,
		Parent = b,
	})
	return b
end

-- Alert badge at an icon's top-right (badge-red with a white outlined "!"), hidden until renderAlerts.
local function dot(parent: GuiObject): Frame
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(BADGE, BADGE),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 6),
		ZIndex = 5,
		Visible = false,
		Parent = parent,
	})
	local s = Canvas.on(f)
	Canvas.img(s, "badge-red", 0, 0, BADGE, BADGE)
	Canvas.text(s, "!", BADGE / 2, BADGE / 2, 22, WHITE, OUTLINE)
	return f
end

local function notice(text: string)
	toastToken += 1
	local token = toastToken
	local t = ui.toast
	t.Icon.Visible = false
	t.Title.Text = text
	t.Sub.Visible = false
	t.Frame.Visible = true
	Kit.pop(t.Frame)
	task.delay(3.5, function()
		if toastToken == token then
			t.Frame.Visible = false
		end
	end)
end

local function teleportTo(spot: string)
	local player = Players.LocalPlayer :: Player
	local places = CollectionService:GetTagged("Spot:" .. spot)
	local target = places[1]
	-- every plot has a tank: go to the player's own
	for _, p in places do
		if p:GetAttribute("Index") and p:GetAttribute("Index") == player:GetAttribute("Plot") then
			target = p
		end
	end
	local character = player.Character
	if not target or not target:IsA("BasePart") or not character then
		-- No world stall yet: open its screen directly.
		local screens = {
			Shop = { "Shop" },
			Tank = { "Tank" },
			Sell = { "Bag", { tab = "Fish", bulk = true } },
			Surf = { "Surf" },
		}
		local s = screens[spot]
		if s then
			Router.open(s[1], s[2])
		end
		return
	end
	character:PivotTo((target :: BasePart).CFrame + Vector3.new(0, 4, 0))
end

local function setIcon(
	holder: Frame,
	entry: { [string]: any },
	id: string,
	size: number,
	y: number?
)
	if entry.IconId == id then
		return
	end
	entry.IconId = id
	holder:ClearAllChildren()
	if id == "hud-weather" then -- uploaded layer art, not an Icons entry
		Canvas.fit(Canvas.on(holder), id, size / 2, size / 2, size, size)
	elseif id ~= "" then
		Kit.icon(id, size, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y or 0.5),
			Parent = holder,
		})
	end
end

-- One hotbar slot at its place on the tray: dark slot art, cream art when selected (the rod in hand,
-- the equipped bait), number top-left, weight / count bottom-right, item icon between them. k scales the
-- mock's px.
local function buildSlot(index: number, k: number): { [string]: any }
	local w, h = SLOT_W * k, SLOT_H * k
	local b = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset((TRAY_PAD_L + (index - 1) * SLOT_PITCH) * k, SLOT_Y * k),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 2,
	})
	local s = Canvas.on(b)
	local dark = Canvas.img(s, "hud-slot", 0, 0, w, h)
	local selected = Canvas.img(s, "hud-slot-selected", 0, 0, w, h)
	selected.Visible = false
	local _, holder = Canvas.group(s, 0, 0, w, h)
	Canvas.text(s, tostring(index), 16 * k, 15 * k, NUM_EM * k, WHITE, OUTLINE)
	local tag = Canvas.text(s, "", 80 * k, 71 * k, LABEL_EM * k, WHITE, OUTLINE, 72 * k)
	tag.AnchorPoint = Vector2.new(1, 0.5)
	tag.TextXAlignment = Enum.TextXAlignment.Right
	local new = pill(Theme.RED, Theme.PAPER, {
		Text = "NEW",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		ZIndex = 6,
		Visible = false,
		Parent = b,
	})
	return {
		Button = b,
		Dark = dark,
		Selected = selected,
		Icon = holder,
		Tag = tag,
		New = new,
		IconId = "",
	}
end

-- Item icon fitted into the box between the slot number and the label (70×50 at 45, 38).
local function setSlotIcon(slot: { [string]: any }, id: string)
	if slot.IconId == id then
		return
	end
	slot.IconId = id
	slot.Icon:ClearAllChildren()
	if id ~= "" then
		local k = ui.hotbarK
		Kit.icon(id, ICON_W * k, {
			Size = UDim2.fromOffset(ICON_W * k, ICON_H * k),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(ICON_CX * k, ICON_CY * k),
			Parent = slot.Icon,
		})
	end
end

-- Build --------------------------------------------------------------------------

local function buildWeatherRow(parent: Instance)
	local r = row(12, { LayoutOrder = 1, Parent = parent })
	ui.eventIconHolder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(S.controlIcon, S.controlIcon),
		LayoutOrder = 1,
		Parent = r,
	})
	ui.eventIconEntry = { IconId = "" }
	local texts = column(2, { LayoutOrder = 2, Parent = r })
	ui.eventTitle = Kit.text("", T.body, { Font = Theme.DISPLAY, LayoutOrder = 1, Parent = texts })
	ui.eventSub =
		Kit.text("", T.caption, { TextColor3 = Theme.INK2, LayoutOrder = 2, Parent = texts })
end

local function buildStockBlock(parent: Instance): Frame
	local block = column(8, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = parent,
	})
	local header = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, T.caption + 4),
		LayoutOrder = 1,
		Parent = block,
	})
	Kit.text(
		"BAIT STOCK",
		T.caption,
		{ Font = Theme.BODY_HEAVY, TextColor3 = Theme.INK2, Parent = header }
	)
	ui.restockText = Kit.text("", T.caption, {
		Font = Theme.BODY_HEAVY,
		TextColor3 = WARN,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Parent = header,
	})
	local tiles = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, S.tile + S.pill / 2),
		LayoutOrder = 2,
		Parent = block,
	}, { Kit.list(H, 8) })
	ui.stockTiles = {}
	for i = 1, 4 do
		local tile = Kit.make("Frame", {
			BackgroundColor3 = Color3.fromRGB(241, 248, 251),
			Size = UDim2.new(0.25, -6, 0, S.tile),
			LayoutOrder = i,
			Parent = tiles,
		}, { Kit.corner(S.radiusSm) })
		Kit.stroke(2, SOFT_LINE).Parent = tile
		local holder = Kit.make(
			"Frame",
			{ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = tile }
		)
		local count = pill(Theme.PAPER, Theme.INK, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 1),
			ZIndex = 3,
			Parent = tile,
		})
		ui.stockTiles[i] = { Tile = tile, Holder = holder, Count = count, IconId = "" }
	end
	return block
end

local function build()
	canvas:ClearAllChildren()
	uiScale = Kit.make("UIScale", { Parent = canvas })
	ui = {}
	table.clear(slotActions)

	-- Travel bar ------------------------------------------------------------------
	local travel = row(S.gap, { Parent = canvas })
	for i, s in
		{
			{ "Shop", "hud-ico-shop" },
			{ "Tank", "hud-ico-tank" },
			{ "Sell", "hud-ico-sell" },
		}
	do
		local b = travelSign(s[1], s[2])
		b.LayoutOrder = i
		b.Parent = travel
		Kit.pressable(b, function()
			teleportTo(s[1])
		end)
	end
	ui.travel = travel

	-- Menu (left): a column on desktop, rows of two on phones. Built as rows so an odd last
	-- button sits centred under the pair (UIGridLayout can't centre a partial row).
	local menu = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Parent = canvas,
	}, {
		Kit.list(Enum.FillDirection.Vertical, 2, Enum.HorizontalAlignment.Center),
	})
	local perRow = if phone then 2 else 1
	local cell = UDim2.fromOffset(S.menu + 16, S.menu + T.label + 6)
	local menuRow: Frame? = nil
	ui.menuDots = {}
	for i, m in
		{
			{ "Index", "bw-ico-index" },
			{ "Daily", "bw-ico-daily" },
			{ "Rewards", "bw-ico-rewards" },
			{ "Draws", if Icons["bw-ico-draws"] then "bw-ico-draws" else "pearl" },
			{ "Rebirth", "bw-ico-rebirth" },
			{ "Store", "hud-store" },
		}
	do
		if (i - 1) % perRow == 0 then
			menuRow = Kit.make("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromOffset(0, 0),
				LayoutOrder = i,
				Parent = menu,
			}, {
				Kit.list(Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Center),
			})
		end
		local b = menuButton(m[1], m[2])
		b.Size = cell
		b.LayoutOrder = i
		b.Parent = menuRow
		if ALERTS[m[1]] then
			ui.menuDots[m[1]] = dot(b)
		end
		Kit.pressable(b, function()
			Router.open(m[1])
		end)
	end
	ui.menu = menu

	-- Status (right): stock + weather. Separate cards on desktop, one card on phones --
	if phone then
		local card, body = stackCard(S.card)
		card.Parent = canvas
		buildWeatherRow(body)
		ui.stock = buildStockBlock(body)
		ui.event = card
		ui.statusCard = card
	else
		local stockCard, stockBody = stackCard(S.card)
		stockCard.Parent = canvas
		buildStockBlock(stockBody)
		ui.stock = stockCard
		local eventCard, eventBody = stackCard(S.card)
		eventCard.Parent = canvas
		buildWeatherRow(eventBody)
		ui.event = eventCard
	end
	ui.eventGrad = Kit.gradient(Color3.fromRGB(255, 244, 222), Theme.PAPER)
	ui.eventGrad.Rotation = 0
	ui.eventGrad.Parent = ui.event
	-- The detail cards stay folded away; the top-right shows only the weather + restock readout
	-- (board 4.1). Tapping it opens the cards.
	ui.showStatus = false
	local wx = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Parent = canvas,
	}, { Kit.list(H, 12) })
	ui.wxIconHolder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(S.controlIcon + 40, S.controlIcon + 40),
		LayoutOrder = 1,
		Parent = wx,
	})
	ui.wxIconEntry = { IconId = "" }
	local wxText = column(0, { LayoutOrder = 2, Parent = wx })
	Kit.title("Restock", T.title, nil, { LayoutOrder = 1, Parent = wxText })
	-- hud-clock left of the restock time
	local clockSize = T.title + 6
	local timeRow = row(6, { LayoutOrder = 2, Parent = wxText })
	local clockHolder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(clockSize, clockSize),
		LayoutOrder = 1,
		Parent = timeRow,
	})
	at(Canvas.on(clockHolder), "hud-clock", clockSize / 2, clockSize / 2, clockSize)
	ui.wxRestock = Kit.title("0:00", T.title, nil, { LayoutOrder = 2, Parent = timeRow })
	Kit.pressable(wx, function()
		ui.showStatus = not ui.showStatus
		renderPhaseHook()
	end)
	ui.wx = wx

	-- Cash (top-left, board 4.1): coin + big number, income under it, pearls under that.
	local cash = column(0, { Parent = canvas })
	local cashRow = row(S.gap, { LayoutOrder = 1, Parent = cash })
	Kit.icon(if Icons["bw-ico-coin"] then "bw-ico-coin" else "coins", S.controlIcon + 10, {
		LayoutOrder = 1,
		Parent = cashRow,
	})
	ui.cashText = Kit.title("0", T.hero, nil, { LayoutOrder = 2, Parent = cashRow })
	-- Income, then pearls (premium) on the same line so the menu can start high (board 4.1).
	local pearlRow = row(8, { LayoutOrder = 2, Parent = cash })
	ui.incomeText = Kit.title("", T.title, nil, { LayoutOrder = -1, Parent = pearlRow })
	Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(6, 1),
		LayoutOrder = 0,
		Parent = pearlRow,
	})
	Kit.icon("pearl", S.controlIcon - 14, { LayoutOrder = 1, Parent = pearlRow })
	ui.pearlText = Kit.title(
		"0",
		T.title - 2,
		Color3.fromRGB(255, 220, 238),
		{ LayoutOrder = 2, Parent = pearlRow }
	)
	ui.cash = cash

	-- Hotbar (bottom centre): hud-hotbar tray (capped ends) with the slots on it, and the bag on its own
	-- plank beside it, at the mock's numbers. Desktop scales them to S.slot; phones draw them 1:1, which
	-- keeps the 7-slot bar + bag as wide as before.
	local slotCount = if phone then 7 else 9
	local k = if phone then 1 else S.slot / SLOT_W
	local trayW = (TRAY_PAD_L + (slotCount - 1) * SLOT_PITCH + SLOT_W + TRAY_PAD_R) * k
	local hotbar = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(trayW + (BAG_GAP + BAG_W) * k, TRAY_H * k),
		Parent = canvas,
	})
	Canvas.capped(Canvas.on(hotbar), "hud-hotbar", 0, 0, trayW, TRAY_H * k, TRAY_CAP, TRAY_CAP)
	place(hotbar, 0.5, 1, 0, -S.edge)
	ui.hotbarK = k
	ui.slots = {}
	for i = 1, slotCount do
		local slot = buildSlot(i, k)
		slot.Button.Parent = hotbar
		ui.slots[i] = slot
		Kit.pressable(slot.Button, function()
			Hud.useSlot(i)
		end)
	end
	-- Bag: its own plank beside the tray with the backpack and "Bag"; the count rides on a small pill.
	local bag = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(trayW + BAG_GAP * k, 0),
		Size = UDim2.fromOffset(BAG_W * k, BAG_H * k),
		ZIndex = 2,
		Parent = hotbar,
	})
	local bagSurface = Canvas.on(bag)
	Canvas.img(bagSurface, "hud-bag-plank", 0, 0, BAG_W * k, BAG_H * k)
	at(bagSurface, "bw-ico-bag", 64 * k, 43 * k, 76 * k)
	Canvas.text(bagSurface, "Bag", 62.5 * k, 90 * k, 30.3 * k, WHITE, OUTLINE)
	ui.bagText = pill(Theme.LINE, Theme.PAPER, {
		Text = "0/40",
		TextSize = T.caption - 4,
		Size = UDim2.fromOffset(0, 18),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 4, 0, -6),
		ZIndex = 4,
		Parent = bag,
	})
	Kit.pressable(bag, function()
		Router.open("Bag")
	end)
	ui.hotbar = hotbar

	-- Toast (catches, notices) -----------------------------------------------------------
	local toast = Kit.card({
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Radius = S.radius,
		Visible = false,
		ZIndex = 10,
		Parent = canvas,
	})
	Kit.make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		Parent = toast,
	})
	Kit.list(H, 12).Parent = toast
	local toastIcon = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(52, 52),
		LayoutOrder = 1,
		Parent = toast,
	})
	local toastText = column(3, { LayoutOrder = 2, Parent = toast })
	local toastTitle =
		Kit.text("", T.body, { Font = Theme.DISPLAY, LayoutOrder = 1, Parent = toastText })
	local toastSub = Kit.text(
		"",
		T.caption,
		{ TextColor3 = Theme.INK2, RichText = true, LayoutOrder = 2, Parent = toastText }
	)
	ui.toast = { Frame = toast, Icon = toastIcon, Title = toastTitle, Sub = toastSub }

	-- Cast button ------------------------------------------------------------------------
	local castSize = if phone then S.castPhone else S.cast
	local ring = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(castSize + 24, castSize + 24),
		Visible = false,
		Parent = canvas,
	}, { Kit.round() })
	local ringStroke = Kit.stroke(8, Theme.GOLD)
	ringStroke.Parent = ring
	-- Icon-only cast button: hud-cast-face, the rope ring over it, then the hook, concentric, in the
	-- mock's proportions (ring 355 wide = castSize, face 263.2, hook 149.2 offset +2, -4). No "CAST" text
	-- (the user found it confusing); the label only appears mid-cast (Release / Reel / Hook!).
	local cast = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(castSize, castSize),
		Parent = canvas,
	})
	local castSurface, mid, unit = Canvas.on(cast), castSize / 2, castSize / 355
	at(castSurface, "hud-cast-face", mid, mid, 263.2 * unit)
	at(castSurface, "hud-cast-ring", mid, mid, castSize)
	at(castSurface, "hud-hook", mid + 2 * unit, mid - 4 * unit, 149.2 * unit)
	ui.castLabel = Kit.title("", T.display, nil, {
		AnchorPoint = Vector2.new(0.5, 1), -- on the button's lower rim: below it is off the screen
		Position = UDim2.fromScale(0.5, 1),
		ZIndex = 4,
		Parent = cast,
	})
	-- MouseButton1Down fires for mouse and touch even when the press lands on the art inside.
	-- The release is caught anywhere on screen (FishingInput), so sliding off still casts.
	cast.MouseButton1Down:Connect(function()
		if State.phase == "Waiting" then
			Actions.reel()
		else
			Actions.press()
		end
	end)
	cast.MouseButton1Up:Connect(Actions.release)
	ui.cast, ui.ring, ui.ringStroke, ui.castSize = cast, ring, ringStroke, castSize

	-- Focus: power / waiting panel (bottom centre) ---------------------------------------
	local power = Kit.card({
		Size = UDim2.fromOffset(if phone then 700 else 760, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Radius = S.radius + 4,
		Visible = false,
		Parent = canvas,
	})
	Kit.pad(S.pad + 4, S.pad).Parent = power
	local powerBody = column(
		S.gap,
		{ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = power }
	)
	local top = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 44),
		LayoutOrder = 1,
		Parent = powerBody,
	})
	ui.powerTitle = Kit.text("Power", T.title, {
		Font = Theme.DISPLAY,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Parent = top,
	})
	local chips = row(
		S.gap,
		{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Parent = top }
	)
	local function chip(order: number): { [string]: any }
		local c = Kit.make("Frame", {
			BackgroundColor3 = Theme.PAPER2,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 44),
			LayoutOrder = order,
			Parent = chips,
		}, {
			Kit.round(),
			Kit.list(H, 8),
			Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 14) }),
		})
		Kit.stroke(2, SOFT_LINE).Parent = c
		local holder = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(36, 36),
			LayoutOrder = 1,
			Parent = c,
		})
		local label = Kit.text("", T.body, { Font = Theme.DISPLAY, LayoutOrder = 2, Parent = c })
		return { Holder = holder, Label = label, IconId = "" }
	end
	ui.rodChip, ui.baitChip = chip(1), chip(2)
	local track = Kit.make("Frame", {
		BackgroundColor3 = Theme.NIGHT,
		Size = UDim2.new(1, 0, 0, 52),
		ClipsDescendants = true,
		LayoutOrder = 2,
		Parent = powerBody,
	}, { Kit.corner(S.radius), Kit.stroke(S.stroke) })
	ui.fill = Kit.make(
		"Frame",
		{ BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = track },
		{
			Kit.corner(S.radiusSm + 2),
			Kit.make("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(95, 211, 107)),
					ColorSequenceKeypoint.new(0.45, Color3.fromRGB(200, 232, 74)),
					ColorSequenceKeypoint.new(0.75, Theme.GOLD),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 154, 46)),
				}),
			}),
		}
	)
	local perfect = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 190, 30),
		BorderSizePixel = 0,
		Position = UDim2.fromScale(Catch.PERFECT_MIN, 0),
		Size = UDim2.fromScale(Catch.PERFECT_MAX - Catch.PERFECT_MIN, 1),
		Parent = track,
	}, { Kit.stroke(S.stroke) })
	Kit.title("×1.5", T.caption, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = perfect,
	})
	ui.marker = Kit.make("Frame", {
		BackgroundColor3 = Theme.PAPER,
		Size = UDim2.new(0, 12, 1, -8),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		ZIndex = 3,
		Parent = track,
	}, { Kit.corner(6), Kit.stroke(S.stroke) })
	ui.track = track
	ui.wait = Kit.make("TextLabel", {
		Text = "Waiting for a bite…",
		Font = Theme.DISPLAY,
		TextSize = T.title,
		TextColor3 = Theme.INK,
		BackgroundColor3 = Theme.PAPER2,
		Size = UDim2.new(1, 0, 0, 52),
		Visible = false,
		LayoutOrder = 3,
		Parent = powerBody,
	}, { Kit.corner(S.radius) })
	ui.powerHint = Kit.text(
		"",
		T.caption,
		{ TextColor3 = Theme.INK2, RichText = true, LayoutOrder = 4, Parent = powerBody }
	)
	ui.power = power

	-- Focus: landed distance --------------------------------------------------------------
	local dist = column(S.gap, { Visible = false, Parent = canvas }, CENTER)
	ui.distText = Kit.title(
		"",
		if phone then T.huge - 20 else T.huge,
		nil,
		{ LayoutOrder = 1, Parent = dist }
	)
	local distRow = row(S.gap, { LayoutOrder = 2, Parent = dist })
	local function bigPill(order: number): TextLabel
		return pill(Theme.PAPER, Theme.PAPER, {
			TextSize = T.label,
			Size = UDim2.fromOffset(0, 36),
			LayoutOrder = order,
			Parent = distRow,
		})
	end
	ui.bandPill, ui.perfectPill, ui.bestPill = bigPill(1), bigPill(2), bigPill(3)
	ui.perfectPill.BackgroundColor3 = Color3.fromRGB(242, 165, 22)
	ui.perfectPill.Text = "PERFECT ×1.5"
	ui.bestPill.TextColor3 = Theme.INK
	ui.bestPill.Font = Theme.BODY
	ui.dist = dist

	-- Focus: tow fight card, steering, ride bar ---------------------------------------------
	local fight = Kit.card({
		Size = UDim2.fromOffset(if phone then 640 else 700, 112),
		Radius = S.radius + 4,
		Visible = false,
		Parent = canvas,
	})
	Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(22, 32, 43),
		Size = UDim2.fromOffset(88, 88),
		Position = UDim2.fromOffset(12, 12),
		Parent = fight,
	}, {
		Kit.corner(S.radius),
		Kit.title(
			"???",
			T.title,
			Theme.GOLD,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
		),
	})
	local fightText = column(6, {
		Position = UDim2.fromOffset(116, 12),
		Size = UDim2.new(1, -132, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = fight,
	})
	local fightTop = row(10, { LayoutOrder = 1, Parent = fightText })
	Kit.text(
		"Something big!",
		T.title,
		{ Font = Theme.DISPLAY, LayoutOrder = 1, Parent = fightTop }
	)
	Kit.text(
		"Steer into ramps to tire it out",
		T.caption,
		{ TextColor3 = Theme.INK2, LayoutOrder = 2, Parent = fightTop }
	)
	local fightMid = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, T.caption + 2),
		LayoutOrder = 2,
		Parent = fightText,
	})
	ui.staminaText = Kit.text("", T.caption, { TextColor3 = Theme.INK2, Parent = fightMid })
	ui.snapText = Kit.text("", T.caption, {
		Font = Theme.BODY_HEAVY,
		TextColor3 = WARN,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Parent = fightMid,
	})
	local stamina = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(230, 220, 196),
		Size = UDim2.new(1, 0, 0, 22),
		ClipsDescendants = true,
		LayoutOrder = 3,
		Parent = fightText,
	}, { Kit.corner(11) })
	ui.staminaFill = Kit.make(
		"Frame",
		{ Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Parent = stamina },
		{
			Kit.corner(11),
			Kit.gradient(Color3.fromRGB(255, 179, 107), Color3.fromRGB(226, 85, 15)),
		}
	)
	ui.fight = fight

	local function steer(side: number): TextButton
		local b = Kit.make("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(170, 140),
			Visible = false,
			Parent = canvas,
		}, {
			Kit.corner(S.radius + 10),
			Kit.stroke(4),
			Kit.gradient(Theme.TEAL1, Theme.TEAL2),
		})
		Kit.title(if side < 0 then "<" else ">", 72, nil, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Parent = b,
		})
		Kit.title(
			"Steer",
			T.body,
			nil,
			{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Parent = b }
		)
		place(b, if side < 0 then 0 else 1, 1, if side < 0 then S.edge else -S.edge, -S.edge)
		-- TEMPORARY: until tow physics exist, a steer press counts as hitting a ramp.
		Kit.pressable(b, Actions.ramp)
		return b
	end
	ui.steerL, ui.steerR = steer(-1), steer(1)

	local ride = Kit.card({
		Size = UDim2.fromOffset(if phone then 560 else 620, 78),
		Radius = S.radius,
		Visible = false,
		Parent = canvas,
	})
	place(ride, 0.5, 1, 0, -S.edge)
	ui.rideIconHolder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(54, 54),
		Position = UDim2.fromOffset(12, 12),
		Parent = ride,
	})
	ui.rideIconEntry = { IconId = "" }
	local rideText = column(2, { Position = UDim2.fromOffset(78, 14), Parent = ride })
	ui.rideName = Kit.text("", T.body, { Font = Theme.DISPLAY, LayoutOrder = 1, Parent = rideText })
	ui.rideSub =
		Kit.text("", T.caption, { TextColor3 = Theme.INK2, LayoutOrder = 2, Parent = rideText })
	local streak = row(
		8,
		{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Parent = ride }
	)
	Kit.text("Ramps", T.caption, { TextColor3 = Theme.INK2, LayoutOrder = 0, Parent = streak })
	ui.pips = {}
	for i = 1, 5 do
		ui.pips[i] = Kit.make("Frame", {
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = Color3.fromRGB(238, 242, 244),
			LayoutOrder = i,
			Parent = streak,
		}, {
			Kit.corner(8),
			Kit.stroke(2, Color3.fromRGB(212, 221, 226)),
		})
	end
	ui.comboText =
		Kit.title("", T.title, Color3.fromRGB(242, 165, 22), { LayoutOrder = 6, Parent = streak })
	ui.ride = ride

	ui.rampPop = Kit.title(
		"",
		T.hero,
		Theme.CASH,
		{ Visible = false, Rotation = -6, ZIndex = 8, Parent = canvas }
	)
	place(ui.rampPop, 0.5, 0.5, 320, -140)
end

-- Positions ----------------------------------------------------------------------------
-- Everything anchored to screen edges; vertical offsets derive from the top bar and hotbar.

local function position()
	local phase = State.phase
	local idle = phase == "Idle"
	local tow = phase == "Towing"
	local castMode = not idle and not tow
	local below = insetTop + 12 -- first row under Roblox's top bar

	-- Travel signs hang from the top of the screen: the row is the planks, their ropes (with the knots
	-- showing) run up past the top edge.
	place(ui.travel, 0.5, 0, 0, PLANK_TOP)
	-- Board 4.1: coins top-left under Roblox's buttons, the menu column under the coins.
	place(ui.cash, 0, 0, S.edge, below)
	local cashBottom = below + ui.cash.AbsoluteSize.Y / scale
	place(ui.menu, 0, 0, S.edge - 8, cashBottom + 14)

	-- Weather + restock readout top-right; the detail cards (when opened) hang under it.
	place(ui.wx, 1, 0, -S.edge, 10)
	local rightTop = 10 + ui.wx.AbsoluteSize.Y / scale + S.gap
	if phone then
		place(ui.statusCard, 1, 0, -S.edge, rightTop)
	else
		place(ui.stock, 1, 0, -S.edge, rightTop)
		local stockBottom = rightTop + ui.stock.AbsoluteSize.Y / scale + S.gap
		place(ui.event, 1, 0, -S.edge, stockBottom)
	end

	-- Cast: in the hotbar's place (it only shows at the throwing line, where the hotbar hides); the
	-- power meter sits above it.
	place(ui.cast, 0.5, 1, 0, -S.edge)
	place(ui.ring, 0.5, 1, 0, -S.edge + 12)

	place(ui.power, 0.5, 1, 0, -(S.edge + ui.castSize + 24))
	place(ui.dist, 0.5, 0, 0, below + (if phone then 0 else 40))
	place(ui.fight, 0.5, 0, 0, below)

	if phone then
		place(ui.toast.Frame, 0.5, 0, 0, below + 4)
	else
		place(ui.toast.Frame, 1, 1, -S.edge, -S.edge)
	end
	local _ = castMode
end

-- Rendering --------------------------------------------------------------------------------

local function renderWeather()
	local id = ReplicatedStorage:GetAttribute("Weather")
	local w = if typeof(id) == "string" then Weather.byId[id] else nil
	if not w then
		return
	end
	local endsAt = ReplicatedStorage:GetAttribute("WeatherEndsAt")
	local left = if typeof(endsAt) == "number" then endsAt - workspace:GetServerTimeNow() else 0
	setIcon(ui.eventIconHolder, ui.eventIconEntry, "wx-" .. w.id, S.controlIcon)
	-- the top-right readout draws the sunny weather from its uploaded layer
	local readoutIcon = if w.id == "sunny" then "hud-weather" else "wx-" .. w.id
	setIcon(ui.wxIconHolder, ui.wxIconEntry, readoutIcon, S.controlIcon + 40)
	ui.eventTitle.Text = `{w.name} · {Format.clock(left)}`
	ui.eventSub.Text = w.effect .. (if w.mutation then `, {w.mutation} mutation` else "")
	ui.eventGrad.Color = if w.event
		then ColorSequence.new(Color3.fromRGB(255, 241, 196), Color3.fromRGB(255, 214, 138))
		else ColorSequence.new(Color3.fromRGB(223, 243, 255), Theme.PAPER)
end

-- "bait-fly:3,bait-jig:1" → { {id, n}, ... }
local function decodeStock(v: unknown): { { id: string, n: number } }
	local out = {}
	if typeof(v) ~= "string" then
		return out
	end
	for id, n in string.gmatch(v, "([%w%-]+):(%d+)") do
		table.insert(out, { id = id, n = tonumber(n) :: number })
	end
	return out
end

local function renderStock()
	local offered = decodeStock(ReplicatedStorage:GetAttribute("BaitStock"))
	local bought: { [string]: number } = {}
	for _, b in decodeStock((Players.LocalPlayer :: Player):GetAttribute("BaitBought")) do
		bought[b.id] = b.n
	end
	ui.stock.Visible = #offered > 0 and State.phase == "Idle" and ui.showStatus == true
	local restockAt = ReplicatedStorage:GetAttribute("BaitRestockAt")
	ui.restockText.Text = "RESTOCK "
		.. Format.clock(
			if typeof(restockAt) == "number" then restockAt - workspace:GetServerTimeNow() else 0
		)
	ui.wxRestock.Text = Format.clock(
		if typeof(restockAt) == "number" then restockAt - workspace:GetServerTimeNow() else 0
	)
	for i, t in ui.stockTiles do
		local entry = offered[i]
		t.Tile.Visible = entry ~= nil
		if entry then
			setIcon(t.Holder, t, entry.id, S.tileIcon, 0.45)
			local left = math.max(0, entry.n - (bought[entry.id] or 0))
			t.Count.Text = if left > 0 then `×{left}` else "Sold"
			t.Count.TextColor3 = if left > 0 then Theme.INK else WARN
			for _, d in t.Holder:GetDescendants() do
				if d:IsA("ImageLabel") then
					d.ImageTransparency = if left > 0 then 0 else 0.55
				end
			end
		end
	end
end

local function setChipIcon(c: { [string]: any }, id: string)
	setIcon(c.Holder, c, id, 36)
end

-- Baits for the hotbar: the equipped one always, then owned baits in shop order.
local function hotbarBaits(p: Profile, count: number): { Types.Bait }
	local out: { Types.Bait } = {}
	local equipped = Gear.baitById[p.baitId]
	if equipped then
		table.insert(out, equipped)
	end
	for _, bait in Gear.baits do
		if #out >= count then
			break
		end
		if bait ~= equipped and (bait.infinite or (p.bait[bait.id] or 0) > 0) then
			table.insert(out, bait)
		end
	end
	table.sort(out, function(a, b)
		return (table.find(Gear.baits, a) :: number) < (table.find(Gear.baits, b) :: number)
	end)
	return out
end

-- Sets what a hotbar slot shows: item icon, weight / count label, and the cream art when selected.
local function setSlot(slot: { [string]: any }, iconId: string, text: string, selected: boolean)
	setSlotIcon(slot, iconId)
	Canvas.setText(slot.Tag, text)
	slot.Dark.Visible = not selected
	slot.Selected.Visible = selected
end

local function renderHotbar(p: Profile)
	table.clear(slotActions)
	local slots = ui.slots
	local baitSlots = if phone then 2 else 3
	-- Slot 1: the rod in hand (selected), with its reach.
	local rod = Gear.rodById[p.rodId]
	setSlot(slots[1], rod.id, Format.distance(rod.reachKm * 1000), true)
	slots[1].New.Visible = false
	-- Next: baits (tap to equip); the equipped one is selected.
	local baits = hotbarBaits(p, baitSlots)
	for i = 2, 1 + baitSlots do
		local slot = slots[i]
		local bait = baits[i - 1]
		slot.New.Visible = false
		if bait then
			local count = if bait.infinite then "∞" else tostring(p.bait[bait.id] or 0)
			setSlot(slot, bait.id, count, bait.id == p.baitId)
			slotActions[i] = function()
				Actions.send(Remotes.Equip, "bait", bait.id)
			end
		else
			setSlot(slot, "", "", false)
		end
	end
	-- Rest: newest catches, with weight.
	local firstFish = 2 + baitSlots
	for i = firstFish, #slots do
		local slot = slots[i]
		local item: FishItem? = p.bag[#p.bag - (i - firstFish)]
		if item then
			setSlot(slot, item.speciesId, Format.weight(item.weightKg), false)
			slot.New.Visible = item.uid == newestUid
		else
			setSlot(slot, "", "", false)
			slot.New.Visible = false
		end
	end
	ui.bagText.Text = `{#p.bag}/{Economy.bagSize(p)}`
end

-- Alert badges on the menu, from what the player's screens already check (client copies of the same
-- tests, the server re-validates every claim): Daily = the streak reward is claimable today, or a bounty
-- / the bounty chest is ready (Screens/Daily); Rewards = the group reward has its Claim button
-- (Screens/Rewards); Rebirth = coins, rod and species requirements all met (Screens/Rebirth).
local function renderAlerts()
	local p = State.profile
	local dots = ui.menuDots
	if not p or not dots then
		return
	end
	local today = DailyData.today()
	local daily = p.daily.lastDay ~= today
	if p.bounties.day == today then
		local chestReady = #p.bounties.list > 0 and not p.bounties.chest
		for _, b in p.bounties.list do
			if not b.claimed then
				chestReady = false
				daily = daily or b.progress >= b.target
			end
		end
		daily = daily or chestReady
	end
	if dots.Daily then
		dots.Daily.Visible = daily
	end
	if dots.Rewards then
		dots.Rewards.Visible = Config.GROUP_ID ~= 0 and not p.social.group
	end
	if dots.Rebirth then
		dots.Rebirth.Visible = p.coins >= Rebirth.COST_COINS
			and p.ownedRods[Rebirth.REQUIRED_ROD] == true
			and Economy.speciesCaught(p) >= Rebirth.REQUIRED_SPECIES
	end
end

local function renderProfile()
	local p = State.profile
	if not p then
		return
	end
	TweenService:Create(shownCoins, Theme.COUNT, { Value = p.coins }):Play()
	ui.pearlText.Text = Format.short((p :: any).pearls or 0)
	ui.incomeText.Text = `+{Format.short(Economy.tankIncomeTotal(p))}/s`
	renderHotbar(p)
	renderAlerts()
	local rod, bait, ride = Gear.rodById[p.rodId], Gear.baitById[p.baitId], Gear.rideById[p.rideId]
	setChipIcon(ui.rodChip, rod.id)
	ui.rodChip.Label.Text = rod.name
	setChipIcon(ui.baitChip, bait.id)
	ui.baitChip.Label.Text = if bait.infinite
		then bait.name
		else `{bait.name} ×{p.bait[bait.id] or 0}`
	setIcon(ui.rideIconHolder, ui.rideIconEntry, ride.id, 54)
	ui.rideName.Text = ride.name
	ui.rideSub.Text = `Ramps pay ×{ride.rampMult} coins`
end

local function renderPhase()
	local phase = State.phase
	local data = State.phaseData
	local idle = phase == "Idle"
	local castMode = phase == "Charging" or phase == "Waiting" or phase == "Bite"
	local tow = phase == "Towing"

	ui.travel.Visible, ui.menu.Visible = idle, idle
	ui.hotbar.Visible = idle and not atLine
	ui.wx.Visible = idle
	ui.power.Visible = castMode
	ui.dist.Visible = phase == "Waiting" or phase == "Bite"
	ui.fight.Visible, ui.steerL.Visible, ui.steerR.Visible, ui.ride.Visible = tow, tow, tow, tow
	ui.cast.Visible = not tow and (atLine or not idle)
	ui.ring.Visible = phase == "Charging"
	if not idle then
		ui.stock.Visible = false
	end
	-- On phones the status card would sit under the fight/distance card mid-cast; hide it then.
	if phone then
		ui.statusCard.Visible = idle and ui.showStatus == true
	else
		ui.event.Visible = idle and ui.showStatus == true
	end

	ui.track.Visible = phase == "Charging"
	ui.wait.Visible = phase == "Waiting" or phase == "Bite"
	if phase == "Charging" then
		ui.castLabel.Text = "RELEASE"
		ui.powerHint.Text =
			'Hold to charge. Let go in the <font color="#b77a00">gold zone</font> for a Perfect cast and ×1.5 distance.'
	elseif phase == "Waiting" then
		ui.castLabel.Text = "REEL"
		ui.powerTitle.Text = if data.perfect then "Perfect cast" else "Nice cast"
		ui.wait.Text = "Waiting for a bite…"
		ui.wait.BackgroundColor3 = Theme.PAPER2
		ui.powerHint.Text =
			'Tap <font color="#b77a00">Reel</font> to pull the line in and cast again.'
		local band = Rarities.byId[data.band or "Common"]
		ui.distText.Text = Format.distance(data.distanceM or 0, true)
		ui.bandPill.Text = string.upper(band.id) .. " WATER"
		ui.bandPill.BackgroundColor3 = band.color
		ui.perfectPill.Visible = data.perfect == true
		ui.bestPill.Text =
			`Best {Format.distance(math.max(data.bestCastM or 0, data.distanceM or 0), true)}`
		Kit.pop(ui.distText)
	elseif phase == "Bite" then
		ui.castLabel.Text = "HOOK!"
		ui.wait.Text = "BITE! Tap HOOK now!"
		ui.wait.BackgroundColor3 = Color3.fromRGB(255, 226, 214)
		Kit.pop(ui.cast)
	else
		ui.castLabel.Text = ""
		if idle and data.escaped then
			notice("It got away…")
		end
	end
	if tow then
		for _, pip in ui.pips do
			pip.BackgroundColor3 = Color3.fromRGB(238, 242, 244)
		end
		ui.comboText.Text = ""
	end
	task.defer(position) -- after AutomaticSize settles
end

renderPhaseHook = function()
	renderPhase()
	renderStock()
end

local function onCaught(item: FishItem, value: number, isNew: boolean, isBest: boolean)
	newestUid = item.uid
	local species = Fish.byId[item.speciesId]
	local rarity = Rarities.byId[species.rarity]
	-- New species and Rare+ catches get the full reveal card; everything else a toast.
	if (isNew or rarity.order >= 3) and not Router.isOpen() then
		Router.open("Reveal", { item = item, value = value, isNew = isNew, isBest = isBest })
		if State.profile then
			renderHotbar(State.profile)
		end
		return
	end
	toastToken += 1
	local token = toastToken
	local t = ui.toast
	t.Icon:ClearAllChildren()
	Kit.icon(item.speciesId, 52, { Parent = t.Icon })
	t.Icon.Visible = true
	t.Title.Text = `{species.name} · {Format.weight(item.weightKg)}`
	local extra = if isNew then " · NEW!" elseif isBest then " · personal best" else ""
	local mutation = if item.mutation then " · " .. item.mutation else ""
	t.Sub.Text =
		`<font color="#{rarity.color:ToHex()}">{species.rarity}</font> · {item.sizeId}{mutation} · worth {Format.short(
			value
		)}{extra}`
	t.Sub.Visible = true
	t.Frame.Visible = true
	Kit.pop(t.Frame)
	task.delay(4, function()
		if toastToken == token then
			t.Frame.Visible = false
		end
	end)
	if State.profile then
		renderHotbar(State.profile)
	end
end

local function onRamp(amount: number, combo: number)
	for i, pip in ui.pips do
		pip.BackgroundColor3 = if i <= combo then Theme.GOLD else Color3.fromRGB(238, 242, 244)
	end
	ui.comboText.Text = `×{combo}`
	local pop = ui.rampPop
	local text = "+" .. Format.short(amount)
	pop.Text = text
	pop.Visible = true
	Kit.pop(pop)
	task.delay(1.2, function()
		if pop.Text == text then
			pop.Visible = false
		end
	end)
end

-- Live parts: power meter, charge ring, tow stamina, weather and stock clocks.
local lastSlow = 0
local function onFrame()
	if State.phase == "Charging" then
		local power = Actions.power()
		ui.fill.Size = UDim2.fromScale(power, 1)
		ui.marker.Position = UDim2.fromScale(power, 0.5)
		ui.powerTitle.Text = `Power {math.floor(power * 100)}%`
		ui.ringStroke.Transparency = 1 - power
	elseif State.phase == "Towing" then
		local total = State.phaseData.seconds or 5
		local left = math.max(0, total - (os.clock() - State.phaseStartedAt))
		ui.staminaFill.Size = UDim2.fromScale(left / total, 1)
		ui.staminaText.Text = `Fish stamina {math.floor(left / total * 100)}%`
		ui.snapText.Text = `Landing in {math.ceil(left)} s`
	end
	ui.cashText.Text = Format.short(shownCoins.Value)
	local t = os.clock()
	if t - lastSlow > 0.25 then
		lastSlow = t
		renderWeather()
		renderStock()
		renderAlerts() -- the daily reward becomes claimable when the UTC day turns
	end
end

local function topInset(): number
	local ok, rect = pcall(function()
		return (GuiService :: any).TopbarInset
	end)
	if ok and typeof(rect) == "Rect" and rect.Height > 0 then
		return rect.Height
	end
	return GuiService:GetGuiInset().Y
end

local function layout()
	local size = gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	-- Compact layout only for touch phones (wide screens) and genuinely tiny windows. Desktop windows,
	-- Studio included, get the full board-4.1 layout scaled to fit.
	local isPhone = (UserInputService.TouchEnabled and size.X / size.Y >= 1.6) or size.Y < 480
	local rebuild = isPhone ~= phone or not ui.travel
	phone = isPhone
	local w = if phone then Theme.PHONE_W else Theme.DESIGN_W
	local h = if phone then Theme.PHONE_H else Theme.DESIGN_H
	scale = math.min(size.X / w, size.Y / h)
	insetTop = topInset() / scale
	if rebuild then
		build()
		renderProfile()
		renderPhase()
	end
	uiScale.Scale = scale
	canvas.Size = UDim2.fromOffset(size.X / scale, size.Y / scale)
	task.defer(position)
end

-- Number keys pick hotbar slots on keyboard.
function Hud.useSlot(i: number)
	local action = slotActions[i]
	if action and State.phase == "Idle" then
		action()
	end
end

function Hud.init()
	gui = Kit.make("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true, -- use the top row too; positions add the top bar height themselves
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui"),
	})
	canvas = Kit.make("Frame", { Name = "Canvas", BackgroundTransparency = 1, Parent = gui })

	-- Roblox's player list sits top-right and grows with the server, covering the status cards.
	-- The plaza has the game's own leaderboards, so hide the default list (players can still
	-- reach other players from the Roblox menu). SetCoreGuiEnabled can fail very early; retry.
	task.spawn(function()
		for _ = 1, 10 do
			if
				pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false)
			then
				return
			end
			task.wait(0.5)
		end
	end)
end

function Hud.start()
	State.listen()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	State.ProfileChanged:Connect(renderProfile)
	-- First profile: offer the plot if this player has none yet.
	local claimConn
	claimConn = State.ProfileChanged:Connect(function()
		claimConn:Disconnect()
		if not (Players.LocalPlayer :: Player):GetAttribute("Plot") and not Router.isOpen() then
			Router.open("Claim")
		end
	end)
	State.PhaseChanged:Connect(renderPhase)
	-- Walking up to or away from the throwing line swaps the hotbar and the Cast button.
	task.spawn(function()
		local player = Players.LocalPlayer :: Player
		while true do
			local near = CastZone.playerNear(player)
			if near ~= atLine then
				atLine = near
				renderPhase()
			end
			task.wait(0.2)
		end
	end)
	State.Caught:Connect(onCaught)
	State.Ramp:Connect(onRamp)
	State.Notice:Connect(notice)
	RunService.RenderStepped:Connect(onFrame)

	local keys = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local i = table.find(keys, input.KeyCode)
		if i then
			Hud.useSlot(i)
		end
	end)
end

return Hud
