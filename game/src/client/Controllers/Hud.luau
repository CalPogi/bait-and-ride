--!strict
-- Main HUD: travel bar + hotbar (final board 3.1) and the cast / tow focus modes (3.2).
-- Every size comes from Theme.T (text) and Theme.S (controls): no one-off numbers, so elements
-- stay consistent with each other. One UIScale maps the design canvas to the screen:
--   desktop/tablet: 1600×1000 canvas
--   wide phones:    1200×560 canvas, plus a compact arrangement that keeps the thumbstick
--                   (bottom-left) and jump button (bottom-right) clear: 3×2 menu, 7-slot hotbar,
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
local CarryCode = require(ReplicatedStorage.Shared.CarryCode)
local CastZone = require(ReplicatedStorage.Shared.CastZone)

local State = require(script.Parent.Parent.State)
local Actions = require(script.Parent.Parent.Actions)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Icons = require(script.Parent.Parent.Ui.Icons)
local HudParts = require(script.Parent.Parent.Ui.HudParts)
local Router = require(script.Parent.Parent.Ui.Router)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem

local T, S = Theme.T, Theme.S
local H, V = Enum.FillDirection.Horizontal, Enum.FillDirection.Vertical
local WHITE = Color3.new(1, 1, 1)
-- hotbar slots: dark and see-through, so the fish on them stand out
local SLOT, SLOT_ON, SLOT_EDGE =
	Color3.fromHex("33313a"), Color3.fromHex("5b5240"), Color3.fromHex("15131a")
local OUTLINE = "281c16" -- the HUD mock's text outline (tools/ui-match/mock-hud3.ps1)

-- Numbers of the HUD mock, in its 1672×941 px. The hotbar scales them by one factor (build).
-- 10 between slots (Kiel, 2026-12-26). No wood behind them (Kiel, 2026-12-27): each slot and the Bag is
-- its own see-through card like the Run button, and the Bag is one more square, set a little apart.
local SLOT_W, SLOT_H, SLOT_PITCH = 88, 86, 98
local SLOT_RADIUS = 16
local BAG_GAP = 22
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
local lastCoins = -1 -- the amount the label shows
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

-- The mock's At: the whole image at width w (height from its aspect), centred on (cx, cy).
local function at(s: Canvas.Surface, name: string, cx: number, cy: number, w: number): ImageLabel
	local h = w / Canvas.aspect(name)
	return Canvas.img(s, name, cx - w / 2, cy - h / 2, w, h)
end

-- Alert badge at an icon's top-right (badge-red with a white outlined "!"), hidden until renderAlerts.
local function dot(parent: GuiObject): Frame
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(BADGE, BADGE),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.86, 0.1),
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

-- One hotbar slot at its place in the row: see-through cream, solid with an orange edge when selected (the
-- rod in hand, the equipped bait), number top-left, weight / count bottom-right, item icon between them.
-- k scales the mock's px.
local function buildSlot(index: number, k: number): { [string]: any }
	local w, h = SLOT_W * k, SLOT_H * k
	local b = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = SLOT,
		BackgroundTransparency = 0.25,
		Position = UDim2.fromOffset((index - 1) * SLOT_PITCH * k, 0),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 2,
	}, { Kit.corner(SLOT_RADIUS * k) })
	local edge = Kit.stroke(3, SLOT_EDGE)
	edge.Parent = b
	local s = Canvas.on(b)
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
		Edge = edge,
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

-- Where Roblox's own buttons (menu, chat, microphone) end, in canvas px. Their number differs by player.
local function robloxEnds(): number
	local ok, rect = pcall(function()
		return (GuiService :: any).TopbarInset
	end)
	return if ok and typeof(rect) == "Rect"
		then math.max(0, (rect.Min.X - gui.AbsolutePosition.X) / scale)
		else 0
end

-- The signs hang a little left of the middle, but never under Roblox's buttons or over the money: they move
-- between the two, and get smaller when that gap is too narrow.
local function placeSigns(k: number)
	local fit = ui.travelScale
	local wide = ui.travel.AbsoluteSize.X / scale / fit.Scale
	local from = robloxEnds() + 14
	local to = (ui.status.AbsolutePosition.X - gui.AbsolutePosition.X) / scale - 16
	if wide <= 0 or to <= from then
		return
	end
	fit.Scale = math.clamp((to - from) / wide, 0.5, 1)
	wide *= fit.Scale
	local middle = canvas.Size.X.Offset * 0.406
	local x = math.max(from, math.min(middle - wide / 2, to - wide))
	ui.travel.AnchorPoint = Vector2.zero
	ui.travel.Position = UDim2.fromOffset(x, 46 * k * fit.Scale)
end

-- Build --------------------------------------------------------------------------

local function build()
	canvas:ClearAllChildren()
	uiScale = Kit.make("UIScale", { Parent = canvas })
	ui = {}
	table.clear(slotActions)

	-- Signs, menus, money and weather stand where the picture has them (design board 15.1), at one factor each.
	local k = if phone then 0.74 else 1
	local travel = row(22 * k, { Parent = canvas })
	for i, sign in
		{
			{ "Shop", "hud-ico-shop", "red" },
			{ "Tank", "hud-ico-tank", "green" },
			{ "Sell", "hud-ico-sell", "yellow" },
		}
	do
		local b = HudParts.sign(sign[1], sign[2], sign[3], k)
		b.LayoutOrder = i
		b.Parent = travel
		Kit.pressable(b, function()
			teleportTo(sign[1])
		end)
	end
	ui.travel = travel
	ui.travelScale = Kit.make("UIScale", { Parent = travel })

	-- Menu: two columns of three (see position for where they stand).
	ui.menuDots = {}
	local function menu(items: { { string } }): Frame
		local side = column(0, { Parent = canvas })
		for i, m in items do
			local b = HudParts.side(m[2], m[3], if phone then 0.68 else 0.95)
			b.LayoutOrder = i
			b.Parent = side
			if ALERTS[m[1]] then
				ui.menuDots[m[1]] = dot(b)
			end
			Kit.pressable(b, function()
				Router.open(m[1])
			end)
		end
		return side
	end
	ui.menu = menu({
		{ "Index", "Index", "bw-ico-index" },
		{ "Daily", "Daily", "bw-ico-daily" },
		{ "Rewards", "Rewards", "bw-ico-rewards" },
	})
	ui.menuRight = menu({
		{ "Draws", "Pets", if Icons["bw-ico-draws"] then "bw-ico-draws" else "pearl" },
		{ "Rebirth", "Rebirth", "bw-ico-rebirth" },
		{ "Store", "Store", "hud-store" },
	})

	-- Top right: coins, pearls, the weather with its time, the gear.
	local status = row(10 * k, { Parent = canvas })
	local function money(icon: string, order: number): TextLabel
		local f, words = HudParts.money(icon, k)
		f.LayoutOrder = order
		f.Parent = status
		return words
	end
	lastCoins = -1 -- the new label still says 0
	ui.cashText = money("bw-ico-coin", 1)
	ui.pearlText = money("pearl", 2)
	local weather, setWeather = HudParts.weather(k)
	weather.LayoutOrder = 3
	weather.Parent = status
	ui.setWeather = setWeather
	Kit.pressable(weather, function()
		ui.showWeather = not ui.showWeather
		renderPhaseHook()
	end)
	local gear = HudParts.gear(k)
	gear.LayoutOrder = 4
	gear.Parent = status
	Kit.pressable(gear, function()
		Router.open("Settings")
	end)
	ui.status = status
	-- the money grows with its number, and the signs make room
	status:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if ui.status == status then
			placeSigns(k)
		end
	end)
	ui.cardK = if phone then 0.84 else 1

	-- Hotbar (bottom centre): a row of see-through slots with the Bag at its end. Desktop scales the mock's
	-- numbers to S.slot; phones draw them 1:1.
	local slotCount = if phone then 7 else 9
	k = if phone then 1 else S.slot / SLOT_W
	local bagX = (slotCount - 1) * SLOT_PITCH + SLOT_W + BAG_GAP
	local hotbar = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset((bagX + SLOT_W) * k, SLOT_H * k),
		Parent = canvas,
	})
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
	-- Bag: a card like the slots with the backpack and "Bag"; the count rides on a small pill.
	local bag = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = SLOT,
		BackgroundTransparency = 0.25,
		Position = UDim2.fromOffset(bagX * k, 0),
		Size = UDim2.fromOffset(SLOT_W * k, SLOT_H * k),
		ZIndex = 2,
		Parent = hotbar,
	}, { Kit.corner(SLOT_RADIUS * k), Kit.stroke(3, SLOT_EDGE) })
	local bagSurface = Canvas.on(bag)
	at(bagSurface, "bw-ico-bag", 44 * k, 35 * k, 56 * k)
	Canvas.text(bagSurface, "Bag", 44 * k, 69 * k, 25 * k, WHITE, OUTLINE)
	ui.bagText = pill(Theme.LINE, Theme.PAPER, {
		Text = "0/40",
		TextSize = T.caption - 4,
		Size = UDim2.fromOffset(0, 18),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 6, 0, -9),
		ZIndex = 4,
		Parent = bag,
	})
	Kit.pressable(bag, function()
		Router.open("Bag")
	end)
	ui.hotbar = hotbar

	-- Toast (catches, notices) -----------------------------------------------------------
	local toast = Kit.card({
		BackgroundColor3 = Color3.fromHex("1b4f9c"),
		BackgroundTransparency = 0.1,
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
	local toastTitle = Kit.text(
		"",
		T.body,
		{ Font = Theme.DISPLAY, TextColor3 = WHITE, LayoutOrder = 1, Parent = toastText }
	)
	local toastSub = Kit.text(
		"",
		T.caption,
		{ TextColor3 = WHITE, RichText = true, LayoutOrder = 2, Parent = toastText }
	)
	ui.toast = { Frame = toast, Icon = toastIcon, Title = toastTitle, Sub = toastSub }

	-- Cast prompt: one line of text at the bottom of the screen says what to do in each phase (Kiel,
	-- 2026-12-26: no hook icon, only text). It is also the button on touch, so its press area is larger
	-- than the words.
	local castHeight = if phone then 84 else 76
	local cast = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(if phone then 640 else 760, castHeight),
		Parent = canvas,
	})
	ui.castLabel = Kit.title("", T.title, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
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
	ui.cast, ui.castHeight = cast, castHeight

	-- Focus: power / waiting panel (bottom centre) ---------------------------------------
	-- Only the bar, as in the approved film: green to orange, and the gold stretch for a perfect cast.
	local power = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromHex("1d3347"),
		Size = UDim2.new(0.44, 0, 0, if phone then 44 else 40),
		ClipsDescendants = true,
		Visible = false,
		Parent = canvas,
	}, { Kit.round(), Kit.stroke(S.stroke) })
	ui.fill = Kit.make(
		"Frame",
		{ BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = power },
		{
			Kit.round(),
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
	Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 190, 30),
		BorderSizePixel = 0,
		Position = UDim2.fromScale(Catch.PERFECT_MIN, 0),
		Size = UDim2.fromScale(Catch.PERFECT_MAX - Catch.PERFECT_MIN, 1),
		Parent = power,
	}, { Kit.stroke(S.stroke) })
	ui.power = power
end

-- Thumbs need both sides of the screen; with a mouse or a gamepad all six menu buttons stand together at the
-- left (Kiel, 2027-01-02).
local function thumbs(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Positions ----------------------------------------------------------------------------
-- Everything anchored to screen edges; vertical offsets derive from the top bar and hotbar.

local function position()
	local below = insetTop + 12 -- first row under Roblox's top bar

	local k = if phone then 0.74 else 1
	place(ui.status, 1, 0, -12, 14 * k)
	placeSigns(k)
	local side = if phone then 138 else 210
	place(ui.menu, 0, 0, 14, math.max(side, below))
	if thumbs() then
		place(ui.menuRight, 1, 0, -14, math.max(side, below))
	else
		local wide = HudParts.SIDE.X * if phone then 0.68 else 0.95
		place(ui.menuRight, 0, 0, 14 + wide, math.max(side, below))
	end
	if ui.card then
		place(ui.card, 1, 0, -14, 14 * k + 136 * k)
	end

	-- Cast: in the hotbar's place (it only shows at the throwing line, where the hotbar hides); the
	-- power meter sits above it.
	place(ui.cast, 0.5, 1, 0, -S.edge)

	place(ui.power, 0.5, 1, 0, -S.edge - 20)

	place(ui.toast.Frame, 0.5, 0, 0, 176 * k)
end

-- Rendering --------------------------------------------------------------------------------

-- The weather in the corner and, when it was tapped, its card.
local function renderWeather()
	local id = ReplicatedStorage:GetAttribute("Weather")
	local w = if typeof(id) == "string" then Weather.byId[id] else nil
	if not w then
		return
	end
	local endsAt = ReplicatedStorage:GetAttribute("WeatherEndsAt")
	local left = if typeof(endsAt) == "number" then endsAt - workspace:GetServerTimeNow() else 0
	ui.setWeather(w.id, Format.clock(left))
	local up = ReplicatedStorage:GetAttribute("WeatherFish")
	local key = if ui.showWeather
			and State.phase == "Idle"
			and not State.showing
		then `{w.id}:{up}`
		else ""
	if key ~= ui.cardKey then
		ui.cardKey = key
		if ui.card then
			ui.card:Destroy()
			ui.card = nil
		end
		-- at the right the card lies where they are
		ui.menuRight.Visible = ui.menu.Visible and (key == "" or not thumbs())
		if key ~= "" then
			local fish = {}
			for _, one in string.split(if typeof(up) == "string" then up else "", ",") do
				local sp = Fish.byId[one]
				if sp then
					table.insert(fish, { id = sp.id, name = sp.name, rarity = sp.rarity :: string })
				end
			end
			ui.card, ui.cardEnds = HudParts.weatherCard(w, fish, ui.cardK, function()
				ui.showWeather = false
				renderPhaseHook()
			end)
			ui.card.ZIndex = 20
			ui.card.Parent = canvas
			position()
			Kit.pop(ui.card)
		end
	end
	if ui.card then
		Canvas.setText(ui.cardEnds, `Ends in {Format.clock(left)}`)
	end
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

-- Sets what a hotbar slot shows: item icon, weight / count label, and the solid card when selected.
local function setSlot(slot: { [string]: any }, iconId: string, text: string, selected: boolean)
	setSlotIcon(slot, iconId)
	Canvas.setText(slot.Tag, text)
	slot.Button.BackgroundColor3 = if selected then SLOT_ON else SLOT
	slot.Edge.Color = if selected then Theme.GOLD else SLOT_EDGE
end

local function renderHotbar(p: Profile)
	table.clear(slotActions)
	local slots = ui.slots
	local baitSlots = if phone then 2 else 3
	-- Slot 1: the rod in hand (selected), with its reach.
	local rod = Gear.rodById[p.rodId]
	-- Carrying a fish: that fish is selected instead, and this slot puts it away.
	local _, carried =
		CarryCode.read((Players.LocalPlayer :: Player):GetAttribute(CarryCode.ATTRIBUTE))
	setSlot(slots[1], rod.id, Format.distance(rod.reachKm * 1000), carried == nil)
	if carried then
		slotActions[1] = function()
			Actions.send(Remotes.Carry, carried)
		end
	end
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
	-- Rest: newest catches, with weight. Tap one to carry it, again to put it away.
	local firstFish = 2 + baitSlots
	for i = firstFish, #slots do
		local slot = slots[i]
		local item: FishItem? = p.bag[#p.bag - (i - firstFish)]
		if item then
			setSlot(slot, item.speciesId, Format.weight(item.weightKg), item.uid == carried)
			slotActions[i] = function()
				Actions.send(Remotes.Carry, item.uid)
			end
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
		dots.Rebirth.Visible = p.coins >= Rebirth.cost(p.rebirths)
			and p.ownedRods[Rebirth.REQUIRED_ROD] == true
			and Economy.speciesCaught(p) >= Rebirth.species(p.rebirths)
	end
end

local function renderProfile()
	local p = State.profile
	if not p then
		return
	end
	TweenService:Create(shownCoins, Theme.COUNT, { Value = p.coins }):Play()
	Canvas.setText(ui.pearlText, Format.short(p.pearls))
	renderHotbar(p)
	renderAlerts()
end

-- What to do right now, in the words of the input the player is using.
local function castWords(phase: string): string
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	if phase ~= "Idle" then
		return "" -- the film shows no words from the press to the bite; R or a tap there still reels in
	end
	return if touch
		then "Hold here, then let go to cast"
		else "Hold left click, then let go to cast"
end

local function renderPhase()
	local phase = State.phase
	local idle = phase == "Idle" and not State.showing
	local charging = phase == "Charging"

	ui.travel.Visible, ui.menu.Visible = idle, idle
	ui.hotbar.Visible = idle and not atLine
	ui.status.Visible = idle
	ui.menuRight.Visible = idle and (not ui.card or not thumbs())
	ui.power.Visible = charging
	-- from the throw on, Ride/RideHud says what happens
	ui.cast.Visible = charging or phase == "Waiting" or (idle and atLine)
	ui.castLabel.Text = castWords(phase)
	if not idle then
		ui.toast.Frame.Visible = false
	end
	if phase == "Idle" and State.phaseData.escaped then
		State.phaseData.escaped = nil
		notice("It got away…")
	end
	task.defer(position) -- after AutomaticSize settles
end

renderPhaseHook = function()
	renderPhase()
	renderWeather()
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

-- Live parts: power meter, weather and stock clocks.
local lastSlow = 0
local function onFrame()
	if State.phase == "Charging" then
		local power = Actions.power()
		ui.fill.Size = UDim2.fromScale(power, 1)
	end
	if shownCoins.Value ~= lastCoins then
		lastCoins = shownCoins.Value
		Canvas.setText(ui.cashText, Format.short(lastCoins))
	end
	local t = os.clock()
	if t - lastSlow > 0.25 then
		lastSlow = t
		renderWeather()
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
	if action and State.phase == "Idle" and not State.showing then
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
	pcall(function() -- the chat or the microphone button comes and goes
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
	end)
	layout()
	State.ProfileChanged:Connect(renderProfile);
	(Players.LocalPlayer :: Player)
		:GetAttributeChangedSignal(CarryCode.ATTRIBUTE)
		:Connect(function()
			if State.profile then
				renderHotbar(State.profile)
			end
		end)
	State.PhaseChanged:Connect(renderPhase)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if ui.travel then
			position()
			renderPhase()
		end
	end)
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
	State.ShowChanged:Connect(renderPhase)
	State.Landed:Connect(onCaught)
	State.Notice:Connect(notice)
	RunService.RenderStepped:Connect(onFrame)

	local keys = {
		Enum.KeyCode.One,
		Enum.KeyCode.Two,
		Enum.KeyCode.Three,
		Enum.KeyCode.Four,
		Enum.KeyCode.Five,
		Enum.KeyCode.Six,
		Enum.KeyCode.Seven,
		Enum.KeyCode.Eight,
		Enum.KeyCode.Nine,
	}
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
