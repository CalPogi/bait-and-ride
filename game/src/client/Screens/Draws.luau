--!strict
-- Draws (Brain/Design/Draws.md): three Pearl banners, Spirits, Limited Rods and Limited Boards, each a
-- painted scene with its big prizes standing in it. Drawn with Ui/Canvas at the numbers of
-- tools/mockup/draws, in board px. Every banner shows the odds of each prize, the sure draw and what a
-- prize you already own turns into. Where paid random items are restricted a note replaces the buttons.
-- Prizes are equipped in the Bag. The pull itself plays in Ui/DrawReveal.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Types = require(ReplicatedStorage.Shared.Types)
local Draws = require(ReplicatedStorage.Shared.Data.Draws)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local DrawArt = require(script.Parent.Parent.Ui.DrawArt)
local DrawReveal = require(script.Parent.Parent.Ui.DrawReveal)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Layers = require(script.Parent.Parent.Ui.Layers)
local Actions = require(script.Parent.Parent.Actions)
local State = require(script.Parent.Parent.State)

type Profile = Types.PlayerProfile
type Banner = Draws.Banner
type Prize = Draws.Prize
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Draws"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = DrawArt.INK
local GOLD = Color3.fromHex("ffd23a")

-- The painted scene inside its rope frame, board px.
local SX, SY, SW, SH = 62, 168, 1548, 596

type Look = {
	tab: string,
	scene: string,
	icon: string, -- on the tab
	bag: string, -- Bag tab where its prizes are equipped
	line: string,
	badge: string,
	plateAt: number, -- how far down a hero its name plate starts
	motes: string, -- colour of the sparkles drifting over the scene
	-- prize id, centre x, top, size (in the scene), without a name plate
	heroes: { { any } },
}

local GEAR_LINE = "You only get them from draws, and you keep them when you Rebirth."
local LOOKS: { [string]: Look } = {
	spirits = {
		tab = "Spirits",
		scene = "bg-spirits",
		icon = "spirit-coral-flame",
		bag = "Spirits",
		line = "Sea friends that follow you around. Each one has its own perk.",
		badge = "7 to collect",
		plateAt = 0.90,
		motes = "ffe6fb",
		heroes = {
			{ "spirit-bubble-wisp", 700, 34, 148, true },
			{ "spirit-pebble-pal", 1424, 36, 148, true },
			{ "spirit-driftwood-sprite", 886, 30, 156, true },
			{ "spirit-foam-puff", 1238, 30, 156, true },
			{ "spirit-sand-swirl", 780, 190, 208 },
			{ "spirit-fog-ghostlight", 1344, 190, 208 },
			{ "spirit-coral-flame", 1062, 92, 306 },
		},
	},
	rods = {
		tab = "Rods",
		scene = "bg-rods",
		icon = "rod-galaxy",
		bag = "Rods",
		line = GEAR_LINE,
		badge = "Never sold in shops",
		plateAt = 0.86,
		motes = "fff3c4",
		heroes = {
			{ "rod-sakura", 1390, 96, 262 },
			{ "rod-magma", 716, 96, 262 },
			{ "rod-galaxy", 1062, 24, 400 },
		},
	},
	boards = {
		tab = "Boards",
		scene = "bg-boards",
		icon = "ride-galaxy-board",
		bag = "Rides",
		line = GEAR_LINE,
		badge = "Never sold in shops",
		plateAt = 0.86,
		motes = "fff6cf",
		heroes = {
			{ "ride-shark-board", 1390, 96, 262 },
			{ "ride-rainbow-board", 716, 96, 262 },
			{ "ride-galaxy-board", 1062, 24, 400 },
		},
	},
}
local ORDER = { "spirits", "rods", "boards" }

local function calm(): boolean
	return (GuiService :: any).ReducedMotionEnabled
end

-- How far this page hangs below the canvas top, board px. On a phone (same test as Controllers/Hud)
-- Roblox's own buttons would cover the sign's icon and word, so they start under them. The strip the
-- Router leaves free at the bottom is always a little higher than this.
local WORD_TOP = 52 -- the top of the sign's icon
local function hang(body: Frame): number
	local gui = body:FindFirstAncestorWhichIsA("ScreenGui")
	local view = if gui then gui.AbsoluteSize else Vector2.zero
	local phone = (UserInputService.TouchEnabled and view.X / view.Y >= 1.6) or view.Y < 480
	if not phone or view.Y <= 0 then
		return 0
	end
	local top = GuiService.TopbarInset.Height
	local k = math.min(view.X / 1672, (view.Y - top) / 941) -- the Router's canvas scale
	return math.max(0, math.ceil(top / k) + 5 - WORD_TOP)
end

-- More of the sign's two ropes, from where the picture ends (y 3) up past the edge of the screen: as far
-- as the backdrop, since a phone with a notch shows a strip above the canvas too.
local function ropes(s: Surface, cx: number, up: number)
	local l = Layers["title-sign"]
	if not l then
		return
	end
	local kx, ky = 509 / l.w, 170 / l.h
	for _, rope in { { 140, 58 }, { 858, 56 } } do -- x and width in the picture; y 2 to 27 is plain rope
		for i = 1, math.ceil((up + 160) / (25 * ky)) do
			local img = Canvas.img(
				s,
				"title-sign",
				cx - 254.5 + rope[1] * kx,
				4 - i * 25 * ky,
				rope[2] * kx,
				25 * ky + 1 -- 1 px over the next, so rounding leaves no gap
			)
			img.ImageRectOffset = Vector2.new(rope[1], 2)
			img.ImageRectSize = Vector2.new(rope[2], 25)
		end
	end
end

-- The shared window cuts pages off at a phone's safe area, which left the ropes ending under the notch
-- strip. This page runs past it while it is open.
local opened = 0
local function runToEdge(body: Frame, far: Frame)
	local gui = body:FindFirstAncestorWhichIsA("ScreenGui")
	if not gui then
		return
	end
	opened += 1
	local mine = opened
	gui.ClipToDeviceSafeArea = false
	far.Destroying:Once(function()
		if mine == opened then -- not when the page was rebuilt in the meantime
			gui.ClipToDeviceSafeArea = true
		end
	end)
end

local function pct(banner: Banner, prize: Prize): string
	return string.format("%g%%", Draws.percent(banner, prize))
end

local function sorted(banner: Banner): { Prize }
	local out = table.clone(banner.prizes)
	table.sort(out, function(a: Prize, b: Prize)
		if a.weight ~= b.weight then
			return a.weight < b.weight
		end
		return a.name < b.name
	end)
	return out
end

-- One big prize: a glow in its rarity colour and the picture, bobbing slowly.
local function hero(
	s: Surface,
	prize: Prize,
	x: number,
	y: number,
	size: number,
	h: number,
	i: number
)
	local g, f = Canvas.group(s, x - size / 2, y, size, h)
	local glow = DrawArt.fx(f, "glow", 0)
	DrawArt.put(glow, size / 2, h / 2, size * 1.6, size * 1.6, DrawArt.HUE[prize.rarity], 0.85)
	Canvas.fit(g, prize.icon, x, y + h / 2, size, h)
	if calm() then
		return
	end
	local home = f.Position
	f.Position = home + UDim2.fromOffset(140, 0)
	local come = TweenService:Create(
		f,
		TweenInfo.new(0.48, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, i * 0.045),
		{ Position = home }
	)
	come.Completed:Once(function()
		if f.Parent then
			Canvas.loop(
				f,
				TweenInfo.new(
					2.3 + (i % 3) * 0.2,
					Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut,
					-1,
					true
				),
				{ Position = home - UDim2.fromOffset(0, 14) }
			)
		end
	end)
	come:Play()
end

-- Small sparkles drifting up over the scene.
local function motes(root: GuiObject, color: Color3)
	if calm() then
		return
	end
	local rng = Random.new(11)
	for i = 1, 16 do
		local x, y, size =
			rng:NextInteger(20, SW - 20), rng:NextInteger(80, SH), rng:NextInteger(10, 24)
		local m = DrawArt.fx(root, if i % 2 == 0 then "star" else "glow", 1)
		DrawArt.put(m, x, y, size, size, color, 0.9)
		local info = TweenInfo.new(
			rng:NextNumber(5, 10),
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true
		)
		Canvas.loop(m, info, {
			Position = UDim2.fromOffset(x + rng:NextInteger(-50, 50), y - rng:NextInteger(60, 150)),
			ImageTransparency = 0.75,
		})
	end
end

-- Every prize and its chance, along the bottom of the scene.
local function oddsStrip(s: Surface, banner: Banner)
	local x, y, w = SX + 36, SY + SH - 132, SW - 72
	local strip = DrawArt.box(s, x, y, w, 100, DrawArt.NIGHT, 0.72, 20)
	local list = sorted(banner)
	local cell = (w - 6) / #list
	-- Seven prizes leave narrow cells, so their names take two lines and stay readable on a phone.
	local many = #list > 5
	local icon, size = if many then 72 else 84, if many then 23 else 27
	local tx = icon + 14
	for i, prize in list do
		local cx = x + 6 + (i - 1) * cell
		local wide = cell - tx - 4
		Canvas.fit(strip, prize.icon, cx + 6 + icon / 2, y + 50, icon, icon)
		local lines = if many then string.split(prize.name, " ") else { prize.name }
		for n, line in lines do
			local ly = if many then y + 20 + (n - 1) * 24 else y + 29
			Canvas.text(strip, line, cx + tx, ly, size, WHITE, nil, wide, "left")
		end
		local color = DrawArt.HUE[prize.rarity]
		local py = if many then y + 75 else y + 66
		Canvas.text(strip, pct(banner, prize), cx + tx, py, 38, color, nil, 0, "left")
	end
end

-- The words on the left of the scene. Returns how to bring the box under them up to date.
local function words(s: Surface, banner: Banner, look: Look): (Profile) -> ()
	local x, y = SX + 50, SY + 42
	local bw = Canvas.textW(look.badge, 22) + 46
	local badge = DrawArt.box(s, x, y, bw, 40, GOLD, 1, 20, 3)
	Canvas.text(badge, look.badge, x + bw / 2, y + 20, 22, "4a3200")
	Canvas.text(s, banner.name, x, y + 92, 76, WHITE, INK, 560, "left")
	for i, line in Canvas.wrap(look.line, 27, 480) do
		Canvas.text(s, line, x + 2, y + 162 + (i - 1) * 32, 27, WHITE, "1c1a4a", 0, "left")
	end

	local by = y + 232
	local box = DrawArt.box(s, x, by, 470, 146, DrawArt.NIGHT, 0.62, 20)
	local gold = Canvas.text(box, "", x + 20, by + 31, 24, GOLD, nil, 0, "left")
	local rest = Canvas.text(box, "", x + 20, by + 31, 24, WHITE, nil, 0, "left")
	local track, trackFrame =
		DrawArt.box(box, x + 24, by + 59, 422, 26, Color3.fromHex("2d1a10"), 1, 13)
	Kit.stroke(4, Color3.fromHex("a56a38")).Parent = trackFrame
	local _, fill = DrawArt.box(track, x + 24, by + 59, 0, 26, WHITE, 1, 13)
	Kit.gradient(Color3.fromHex("ffe27a"), Color3.fromHex("ffb01f")).Parent = fill
	local small = Canvas.text(box, "", x + 20, by + 114, 20, "dfe5ff", nil, 430, "left")

	local function show(first: string, second: string, part: number, under: string)
		Canvas.setText(gold, first)
		rest:SetAttribute("cx", 20 + Canvas.textW(first .. " ", 24))
		Canvas.setText(rest, second)
		Canvas.setText(small, under)
		fill.Visible = part > 0
		fill.Size = UDim2.fromScale(math.clamp(part, 0.06, 1), 1)
	end
	return function(p: Profile)
		if banner.pity then
			local at: number = (p.drawPity or {} :: any)[banner.id] or 0
			local left = banner.pity - at
			show(
				"Legendary or better",
				`within {left} draw{if left == 1 then "" else "s"}`,
				at / banner.pity,
				`Sure at draw {banner.pity}. You are at {at}.`
			)
		else
			local have = 0
			for _, prize in banner.prizes do
				if Draws.owned(p, prize) then
					have += 1
				end
			end
			show(
				`You have {have}`,
				`of {#banner.prizes}`,
				have / #banner.prizes,
				"Equip them in the Bag."
			)
		end
	end
end

-- The full table on paper, with the rules of the sure draw.
local function oddsSheet(body: Frame, banner: Banner)
	local cover = Kit.make("TextButton", { -- a button, so nothing behind it can be pressed
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromHex("080824"),
		BackgroundTransparency = 0.28,
		Position = UDim2.fromOffset(-1500, -1000),
		Size = UDim2.fromOffset(4672, 3000),
		ZIndex = 1000,
		Parent = body,
	})
	local function shut()
		cover:Destroy()
	end
	cover.Activated:Connect(shut)
	local s = Canvas.on(cover, -1500, -1000)
	local paper, sheet = DrawArt.box(s, 136, 24, 1400, 890, Color3.fromHex("fff6e0"), 1, 26, 5)
	sheet.Active = true
	local brown, soft = "422a1a", "80624a"
	-- centred: Roblox's own buttons lie over the sheet's top-left corner
	Canvas.text(paper, `{banner.name}: all odds`, 836, 82, 56, brown, nil, 900)

	local x = { 190, 760, 1200, 1482 }
	local function right(t: string, edge: number, cy: number, size: number, color: string)
		Canvas.text(paper, t, edge - Canvas.textW(t, size), cy, size, color, nil, 0, "left")
	end
	Canvas.text(paper, "Prize", x[1], 146, 28, soft, nil, 0, "left")
	Canvas.text(paper, "Rarity", x[2], 146, 28, soft, nil, 0, "left")
	right("If you own it", x[3], 146, 28, soft)
	right("Chance each draw", x[4], 146, 28, soft)
	local y = 206
	for _, prize in sorted(banner) do
		Canvas.group(paper, 190, y - 36, 1292, 2, {
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromHex("ead9b4"),
		})
		Canvas.fit(paper, prize.icon, x[1] + 32, y, 62, 62)
		Canvas.text(paper, prize.name, x[1] + 78, y, 36, brown, nil, 470, "left")
		DrawArt.box(paper, x[2], y - 13, 26, 26, DrawArt.HUE[prize.rarity], 1, 5, 2)
		Canvas.text(paper, prize.rarity, x[2] + 40, y, 36, brown, nil, 0, "left")
		local back = Draws.refund(prize)
		right(if back > 0 then `{back} pearls` else "Stacks up", x[3], y, 36, brown)
		right(pct(banner, prize), x[4], y, 36, brown)
		y += 70
	end

	y += 4
	local function para(t: string, color: string)
		for _, line in Canvas.wrap(t, 30, 1280) do
			Canvas.text(paper, line, 190, y, 30, color, nil, 0, "left")
			y += 40
		end
		y += 12
	end
	if banner.pity then
		-- the same prizes and weights the server picks from when the sure draw comes
		local sum, parts = 0, {}
		for _, prize in banner.prizes do
			if Draws.PITY_RARITIES[prize.rarity] then
				sum += prize.weight
			end
		end
		for _, prize in banner.prizes do
			if Draws.PITY_RARITIES[prize.rarity] then
				table.insert(
					parts,
					string.format("%s %.1f%%", prize.rarity, prize.weight / sum * 100)
				)
			end
		end
		para(`Sure at draw {banner.pity}`, "a05a00")
		y -= 12
		para(
			`If {banner.pity - 1} draws in a row give no Legendary or Mythic, the next one is sure to: `
				.. table.concat(parts, ", ")
				.. ". Getting one early starts the count again.",
			brown
		)
	end
	para("A ×10 is ten single draws with these same chances.", brown)
	DrawArt.plank(paper, "Close", 721, 824, 230, 78, shut)
end

function Screen.build(ctx)
	local body: Frame = ctx.body
	local player = Players.LocalPlayer :: Player
	local profile: Profile? = nil
	local bannerId = "spirits"
	local waiting = 0 -- until when a draw is on its way, so a double tap doesn't pay twice
	local update: ((Profile) -> ())? = nil

	-- the backdrop fills the window; everything else hangs from the page, lower on phones
	local far, farFrame = Canvas.group(Canvas.on(body), -720, -160, 3112, 1400)
	runToEdge(body, farFrame)
	local down = hang(body)
	local _, page = Canvas.group(Canvas.on(body), 0, down, 1672, 941, { ZIndex = 2 })
	local s = Canvas.on(page)
	local sceneHost, sceneFrame = Canvas.group(s, SX, SY, SW, SH, { ClipsDescendants = true })
	DrawArt.ropeFrame(s, 38, 144, 1596, 644)
	if down > 0 then
		ropes(s, 290, down)
	end
	Canvas.titleSign(s, "bw-ico-draws", "Draws", 290, if down > 0 then 0 else 56)

	-- ---------- top row ----------
	local tabs: { [string]: { frame: TextButton, stroke: UIStroke, cover: Frame } } = {}
	local pick: (string) -> ()
	for i, id in ORDER do
		local look = LOOKS[id]
		local x = 560 + (i - 1) * 226
		local t, b = DrawArt.button(s, x, 20, 210, 106, function()
			pick(id)
		end)
		local pic, clip = Canvas.group(t, x, 20, 210, 106, { ClipsDescendants = true })
		-- (a clip follows the frame's square box; the thick border hides the picture's corners)
		DrawArt.scene(pic, look.scene, x, 20, 210, 106)
		Canvas.fit(pic, look.icon, x + 156, 68, 112, 96)
		local cover = Kit.make("Frame", {
			BackgroundColor3 = DrawArt.NIGHT,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 50,
			Parent = clip,
		})
		local edge = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 51,
			Parent = b,
		}, { Kit.corner(8) })
		local stroke = Kit.stroke(5, Color3.fromHex(INK))
		stroke.Parent = edge
		t.z = 60
		Canvas.text(t, look.tab, x + 14, 102, 30, WHITE, INK, 0, "left")
		tabs[id] = { frame = b, stroke = stroke, cover = cover }
	end
	Canvas.opaque(s, "wallet-plank", 1260, 32, 262, 78)
	Canvas.fit(s, "pearl", 1288, 71, 88, 88)
	local purse = Canvas.text(s, "0", 1408, 71, 38, WHITE, INK, 160)
	local close = DrawArt.button(s, 1532, 16, 108, 106, ctx.close)
	Canvas.fitOpaque(close, "close-button", 1586, 69, 108, 106)

	-- ---------- bottom row ----------
	DrawArt.plank(s, "All odds", 46, 828, 190, 72, function()
		oddsSheet(body, Draws.byId[bannerId])
	end)
	DrawArt.plank(s, "Bag", 250, 828, 190, 72, function()
		ctx.open("Bag", { tab = LOOKS[bannerId].bag })
	end, "bw-ico-bag")
	local tip = "Got it already? It turns into pearls."
	local tipBox = DrawArt.box(s, 466, 835, Canvas.textW(tip, 22) + 90, 58, DrawArt.NIGHT, 0.6, 29)
	Canvas.fit(tipBox, "pearl", 500, 864, 44, 44)
	Canvas.text(tipBox, tip, 532, 864, 22, WHITE, nil, 0, "left")

	local noteBox, noteFrame = DrawArt.box(s, 526, 690, 620, 76, DrawArt.NIGHT, 0.92, 38, 4)
	local noteLabel = Canvas.text(noteBox, "", 836, 728, 34, WHITE, nil, 570)
	noteFrame.ZIndex = 900
	noteFrame.Visible = false
	local noteAt = 0
	local function note(t: string)
		noteAt += 1
		local mine = noteAt
		Canvas.setText(noteLabel, t)
		noteFrame.Visible = true
		task.delay(2, function()
			if mine == noteAt then
				noteFrame.Visible = false
			end
		end)
	end

	-- True when the draw was sent; a purse that is too light says what is missing.
	local function send(banner: Banner, count: number): boolean
		local p = profile
		if not p or os.clock() < waiting then
			return false
		end
		local cost = if count == 1 then banner.cost1 else banner.cost10
		if p.pearls < cost then
			local short = cost - p.pearls
			note(`You need {short} more pearl{if short == 1 then "" else "s"}`)
			DrawReveal.close()
			return false
		end
		waiting = os.clock() + 3
		Actions.send(Remotes.Draw, banner.id, count)
		return true
	end

	-- The buttons are drawn once per price; a banner shows its own pair.
	local pairsOf: { [string]: Frame } = {}
	local faces: { { cost: number, art: string, looks: { [string]: ImageLabel } } } = {}
	for _, id in ORDER do
		local banner = Draws.byId[id]
		local g, f = Canvas.group(s, 1002, 780, 640, 150, { Visible = false })
		pairsOf[id] = f
		local one = DrawArt.priceButton(
			g,
			{ "rv-btn-cream", "btn-grey" },
			"Draw ×1",
			banner.cost1,
			1002,
			808,
			290,
			112,
			function()
				send(banner, 1)
			end
		)
		local ten, _, face = DrawArt.priceButton(
			g,
			{ "rv-btn-orange", "btn-grey" },
			"Draw ×10",
			banner.cost10,
			1308,
			808,
			324,
			112,
			function()
				send(banner, 10)
			end
		)
		local save = `Save {banner.cost1 * 10 - banner.cost10}`
		local w = Canvas.textW(save, 20) + 34
		local tag = DrawArt.box(face, 1638 - w, 788, w, 36, Color3.fromHex("ff5b5b"), 1, 18, 3)
		Canvas.text(tag, save, 1638 - w / 2, 806, 20, WHITE)
		table.insert(faces, { cost = banner.cost1, art = "rv-btn-cream", looks = one })
		table.insert(faces, { cost = banner.cost10, art = "rv-btn-orange", looks = ten })
	end
	local blocked, blockedFrame = DrawArt.box(s, 1002, 828, 630, 72, DrawArt.NIGHT, 0.7, 20)
	Canvas.text(blocked, "Draws aren't available where you are.", 1317, 864, 26, WHITE, nil, 600)

	local function render(p: Profile)
		profile = p
		Canvas.setText(purse, Format.short(p.pearls))
		if update then
			update(p)
		end
		-- Unknown (attribute not set yet) counts as blocked, like on the server.
		local restricted = player:GetAttribute("DrawsRestricted") ~= false
		blockedFrame.Visible = restricted
		for id, f in pairsOf do
			f.Visible = id == bannerId and not restricted
		end
		for _, f in faces do
			f.looks[f.art].Visible = p.pearls >= f.cost
			f.looks["btn-grey"].Visible = p.pearls < f.cost
		end
	end

	pick = function(id: string)
		bannerId = id
		local banner, look = Draws.byId[id], LOOKS[id]
		for tab, t in tabs do
			local on = tab == id
			t.stroke.Color = if on then GOLD else Color3.fromHex(INK)
			t.stroke.Thickness = if on then 7 else 5
			t.cover.Visible = not on
		end
		far.root:ClearAllChildren()
		far.z = 0
		DrawArt.scene(far, look.scene, -720, -160, 3112, 1400, Color3.fromRGB(105, 108, 140))
		sceneFrame:ClearAllChildren()
		sceneHost.z = 0
		DrawArt.scene(sceneHost, look.scene, SX - 14, SY, SW + 28, SH + 14)
		local _, shade = Canvas.group(sceneHost, SX, SY, SW, SH, {
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromHex("0c0a30"),
		})
		Kit.make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.22),
				NumberSequenceKeypoint.new(0.26, 0.5),
				NumberSequenceKeypoint.new(0.46, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = shade,
		})
		local _, air = Canvas.group(sceneHost, SX, SY, SW, SH)
		motes(air, Color3.fromHex(look.motes))

		local byIcon: { [string]: Prize } = {}
		for _, prize in banner.prizes do
			byIcon[prize.icon] = prize
		end
		for i, h in look.heroes do
			local tall = h[4] * (if id == "spirits" then 1 else 0.92)
			hero(sceneHost, byIcon[h[1]], SX + h[2], SY + h[3], h[4], tall, i)
		end
		for _, h in look.heroes do
			local prize = byIcon[h[1]]
			if not h[5] then
				local y = SY + h[3] + h[4] * look.plateAt
				DrawArt.plate(sceneHost, prize.rarity, prize.name, prize.label, SX + h[2], y)
			end
		end
		update = words(sceneHost, banner, look)
		oddsStrip(sceneHost, banner)
		if profile then
			render(profile)
		end
	end

	-- ctx.args.tab opens a banner directly (e.g. { tab = "Rods" } from the Bag or a test).
	local start = "spirits"
	for id, look in LOOKS do
		if ctx.args and ctx.args.tab == look.tab then
			start = id
		end
	end
	pick(start)

	local function showResults(id: string, results: { any })
		waiting = 0
		local banner = Draws.byId[id]
		if not banner then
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
		DrawReveal.play(items, if count == 1 then banner.cost1 else banner.cost10, function()
			send(banner, count)
		end)
	end

	local results = State.DrawResult:Connect(showResults)
	local allowed = player:GetAttributeChangedSignal("DrawsRestricted"):Connect(function()
		if profile then
			render(profile)
		end
	end)
	far.root.Destroying:Once(function()
		results:Disconnect()
		allowed:Disconnect()
	end)

	return { render = render }
end

return Screen
