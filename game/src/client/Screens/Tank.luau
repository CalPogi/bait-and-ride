--!strict
-- Aquarium (board 4.5): one tank that grows, with the placed fish swimming in it, a strip of fish cards
-- and the next size. Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-tank.ps1, in board px.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage.Shared.Types)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Tanks = require(ReplicatedStorage.Shared.Data.Tanks)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Aquarium"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local OUTL = "3c3434"
local GOLD = "ffe27a"

-- Left column x 186-1072: the tank, then the fish cards. Next size board x 1092-1482.
local X, W = 186, 886
local CARD_W, CARD_H, CARD_Y, PITCH = 166, 226, 616, 180
local NX, NW = 1092, 390
local NC = NX + NW / 2
-- Where fish swim inside the glass.
local SWIM_X, SWIM_Y, SWIM_W, SWIM_H = 226, 398, 806, 160

-- Centre and box of fish i of n: one staggered row like the mock, more rows as the tank fills.
local function swimSpot(i: number, n: number): (number, number, number, number)
	local rows = if n <= 5 then 1 elseif n <= 12 then 2 else 3
	local perRow = math.ceil(n / rows)
	local r, c = (i - 1) // perRow, (i - 1) % perRow
	local inRow = math.min(perRow, n - r * perRow)
	local cell = SWIM_W / inRow
	local rowH = SWIM_H / rows
	local swing = (if c % 2 == 0 then -1 else 1) * (if rows == 1 then 24 else rowH * 0.1)
	return SWIM_X + cell * (c + 0.5),
		SWIM_Y + rowH * (r + 0.5) + swing,
		math.min(cell * 1.05, 200),
		if rows == 1 then 116 else rowH * 1.1
end

-- A slow up-and-down drift, out of step per fish. It ends with the picture.
local function drift(img: ImageLabel, i: number)
	if (GuiService :: any).ReducedMotionEnabled then
		return
	end
	local info = TweenInfo.new(
		1.8 + (i % 4) * 0.35,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut,
		-1,
		true
	)
	local t = TweenService:Create(img, info, { Position = img.Position + UDim2.fromOffset(0, 8) })
	img.Destroying:Once(function()
		t:Cancel()
	end)
	t:Play()
end

local function placeBest(p: Profile)
	local bag = table.clone(p.bag)
	table.sort(bag, function(a, b)
		return Economy.tankIncome(p, a) > Economy.tankIncome(p, b)
	end)
	for i = 1, math.min(p.tankSlots - #p.tank, #bag) do
		task.delay((i - 1) * 0.2, Actions.send, Remotes.PlaceFish, bag[i].uid)
	end
end

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local phone = Canvas.isPhone()
	local profile: Profile? = nil
	local selected: string? = nil
	local lastScroll = Vector2.zero

	-- panel, title, close
	Canvas.opaque(s, "shop-panel", 118, 95, 1432, 818)
	Canvas.titleSign(s, "tank-1-fishbowl", "Aquarium", 834)
	Canvas.fit(s, "close-button", 1494, 128, 128, 128)
	Canvas.button(s, 1430, 64, 128, 128, ctx.close)

	-- header boards: income + Place best, bank + Collect
	Canvas.opaque(s, "head-card", 186, 190, 642, 122)
	Canvas.opaque(s, "head-card", 840, 190, 642, 122)
	Canvas.fitOpaque(s, "bw-ico-coins", 276, 252, 124, 92)
	Canvas.text(s, "Tank earns", 345, 222, 30, INK, nil, 0, "left")
	local incomeText = Canvas.text(s, "", 345, 266, 40, GOLD, OUTL, 260, "left")
	Canvas.opaque(s, "btn-teal", 618, 218, 192, 68)
	Canvas.text(s, "Place best", 714, 252, 30, WHITE, "04262c", 160)
	Canvas.button(s, 618, 218, 192, 68, function()
		if profile then
			placeBest(profile)
		end
	end)
	Canvas.fitOpaque(s, "treasure-chest", 936, 252, 136, 100)
	Canvas.text(s, "In the tank now", 1012, 222, 30, INK, nil, 0, "left")
	local bankText = Canvas.text(s, "", 1012, 266, 40, GOLD, OUTL, 260, "left")
	Canvas.capped(s, "pill-orange", 1288, 220, 178, 66)
	Canvas.text(s, "Collect", 1377, 253, 31, WHITE, "5a2a08", 112)
	Canvas.button(s, 1288, 220, 178, 66, function()
		Actions.send(Remotes.CollectTank)
	end)

	-- the tank; its fish, name and the rest follow the profile and are redrawn in `dyn`
	Canvas.opaque(s, "tank-scene", X, 340, W, 262)
	Canvas.opaque(s, "next-board", NX, 330, NW, 512)
	local _, dyn = Canvas.group(s, 0, 0, 1672, 941)

	local render: (Profile) -> ()

	local function fishCard(d: Canvas.Surface, x: number, p: Profile, item: Types.FishItem)
		local species = Fish.byId[item.speciesId]
		local mx, y = x + CARD_W / 2, CARD_Y
		Canvas.opaque(d, "tank-card", x, y, CARD_W, CARD_H)
		local banner = "banner-" .. string.lower(species.rarity)
		Canvas.opaque(d, banner, x - 4, y - 6, CARD_W + 8, 34)
		if phone then -- larger words, a smaller picture, and the two numbers under each other
			Canvas.text(d, string.upper(species.rarity), mx, y + 11, 24, WHITE, OUTL, 150)
			Canvas.fitOpaque(d, item.speciesId, mx, y + 68, 140, 68)
			Canvas.text(d, species.name, mx, y + 122, 28, WHITE, OUTL, 150)
		else
			Canvas.text(d, string.upper(species.rarity), mx, y + 11, 17, WHITE, OUTL, 106)
			Canvas.fitOpaque(d, item.speciesId, mx, y + 88, 140, 92)
			Canvas.text(d, species.name, mx, y + 162, 21, INK, nil, 140)
		end
		Canvas.button(d, x, y, CARD_W, 180, function()
			selected = if selected == item.uid then nil else item.uid
			render(p)
		end)
		if selected == item.uid then
			local top, h = if phone then 142 else 182, if phone then 76 else 36
			Canvas.capped(d, "pill-orange", x + 5, y + top, CARD_W - 10, h)
			local size = if phone then 28 else 19
			Canvas.text(d, "Take out", mx, y + top + h / 2, size, WHITE, "5a2a08", 116)
			Canvas.button(d, x, y + top - 2, CARD_W, h + 8, function()
				selected = nil
				Actions.send(Remotes.UnplaceFish, item.uid)
			end)
			return
		end
		local weight = Format.weight(item.weightKg)
		if phone then
			Canvas.opaque(d, "chip-green", x + 5, y + 142, CARD_W - 10, 37)
			local earns = "+" .. Format.short(Economy.tankIncome(p, item)) .. "/s"
			local fit = Canvas.rowSize({ earns }, 28, 112)
			Canvas.pill(d, "bw-ico-coin", 26, 26, earns, fit, "22400f", mx, y + 160, 4)
			Canvas.opaque(d, "chip-teal", x + 5, y + 182, CARD_W - 10, 37)
			Canvas.text(d, weight, mx, y + 200, 28, WHITE, "0b3c48", 140)
			return
		end
		Canvas.opaque(d, "chip-teal", x + 5, y + 186, 66, 28)
		Canvas.text(d, weight, x + 38, y + 200, 14, WHITE, "0b3c48", 56)
		Canvas.opaque(d, "chip-green", x + 75, y + 186, 86, 28)
		local rate = "+" .. Format.short(Economy.tankIncome(p, item)) .. "/s"
		local size = Canvas.rowSize({ rate }, 14, 60)
		Canvas.pill(d, "bw-ico-coin", 15, 15, rate, size, "22400f", x + 118, y + 200, 3)
	end

	-- The fish cards, then empty ones to fill the strip (at least one while there is room). It scrolls
	-- sideways once there are more than five.
	local function strip(d: Canvas.Surface, p: Profile)
		local free = p.tankSlots - #p.tank
		local empty = math.min(free, math.max(1, 5 - #p.tank))
		local count = #p.tank + empty
		local top = CARD_Y - 10
		local _, host = Canvas.group(d, X - 6, top, W + 12, 246)
		local sf = Instance.new("ScrollingFrame")
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.Size = UDim2.fromScale(1, 1)
		sf.ScrollingDirection = Enum.ScrollingDirection.X
		sf.ScrollBarThickness = if count > 5 then 8 else 0
		sf.ScrollBarImageColor3 = Color3.fromHex("8a5a34")
		sf.CanvasSize = UDim2.fromOffset(count * PITCH - (PITCH - CARD_W) + 12, 0)
		sf.Parent = host
		sf.CanvasPosition = lastScroll
		sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			lastScroll = sf.CanvasPosition
		end)
		local cs = Canvas.on(sf, X - 6, top)
		for i, item in p.tank do
			fishCard(cs, X + (i - 1) * PITCH, p, item)
		end
		for i = #p.tank + 1, count do
			local x = X + (i - 1) * PITCH
			Canvas.opaque(cs, "tank-card-empty", x, CARD_Y, CARD_W, CARD_H)
			Canvas.text(
				cs,
				"Place fish",
				x + CARD_W / 2,
				CARD_Y + 162,
				if phone then 28 else 22,
				INK,
				nil,
				150
			)
			Canvas.button(cs, x, CARD_Y, CARD_W, CARD_H, function()
				ctx.open("Bag", { tab = "Fish" })
			end)
		end
	end

	local function nextSize(d: Canvas.Surface, p: Profile)
		local index = Tanks.indexFor(p.tankSlots)
		local tank = Tanks.sizes[index + 1]
		local shown = tank or Tanks.sizes[index]
		Canvas.opaque(d, "tag-cream", NC - 120, 352, 240, 54)
		Canvas.text(d, if tank then "Next size" else "Your tank", NC, 379, 32, INK, nil, 200)
		Canvas.fitOpaque(d, shown.id, NC, 515, 340, 200)
		Canvas.opaque(d, "stat-plank", NX + 22, 622, NW - 44, 50)
		Canvas.text(d, `{shown.name}  -  holds {shown.holds} fish`, NC, 647, 25, INK, nil, 300)
		if not tank then
			Canvas.text(d, "This is the biggest tank!", NC, 729, 26, INK, nil, 340)
			return
		end
		local bx, bw = NX + 22, NW - 44
		local price = Format.short(tank.price)
		if p.rebirths < tank.rebirth then
			Canvas.capped(d, "pill-grey", bx, 686, bw, 86)
			local words = `Needs Rebirth {tank.rebirth}`
			Canvas.pill(d, "bw-ico-lock", 38, 40, words, 28, "3e3430", NC, 729, 8)
			Canvas.button(d, bx, 686, bw, 86, function()
				ctx.open("Rebirth")
			end)
			Canvas.text(
				d,
				`Then it costs {price} coins`,
				NC,
				806,
				if phone then 28 else 21,
				INK,
				nil,
				340
			)
			return
		end
		if p.coins >= tank.price then
			Canvas.capped(d, "pill-orange", bx, 686, bw, 86)
			Canvas.text(d, "Upgrade", NX + 133, 729, 34, WHITE, "5a2a08", 150)
			Canvas.pill(d, "bw-ico-coin", 30, 30, price, 30, "5a2a08", NX + 268, 729, 5)
			Canvas.button(d, bx, 686, bw, 86, function()
				Actions.send(Remotes.UpgradeTank)
			end)
		else
			Canvas.capped(d, "pill-grey", bx, 686, bw, 86)
			Canvas.pill(d, "bw-ico-lock", 38, 40, `{price} coins`, 30, "3e3430", NC, 729, 8)
		end
		local after = Tanks.sizes[index + 2]
		if after then
			local need = if after.rebirth > p.rebirths
				then `{after.name} needs Rebirth {after.rebirth}`
				else `After that: {after.name}, {after.holds} fish`
			Canvas.text(d, need, NC, 806, if phone then 28 else 21, INK, nil, 340)
		end
	end

	function render(p: Profile)
		profile = p
		Canvas.setText(incomeText, `+{Format.short(Economy.tankIncomeTotal(p))} coins/s`)
		local bank = Economy.tankBankAt(p, workspace:GetServerTimeNow())
		Canvas.setText(bankText, `{Format.short(bank)} coins`)
		dyn:ClearAllChildren()
		local d = Canvas.on(dyn)
		for i, item in p.tank do
			local cx, cy, w, h = swimSpot(i, #p.tank)
			drift(Canvas.fitOpaque(d, item.speciesId, cx, cy, w, h), i)
		end
		local tank = Tanks.sizes[Tanks.indexFor(p.tankSlots)]
		Canvas.opaque(d, "tag-cream", 629 - 160, 328, 320, 58)
		Canvas.text(d, `{tank.name}    {#p.tank} / {p.tankSlots}`, 629, 357, 30, INK, nil, 280)
		strip(d, p)
		nextSize(d, p)
	end

	return {
		render = render,
		tick = function()
			local p = profile
			if p then
				local bank = Economy.tankBankAt(p, workspace:GetServerTimeNow())
				Canvas.setText(bankText, `{Format.short(bank)} coins`)
			end
		end,
	}
end

return Screen
