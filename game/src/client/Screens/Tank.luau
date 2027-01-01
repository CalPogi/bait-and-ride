--!strict
-- Tank (design board 15.30): the tank with its fish swimming, what it earns, every fish in it, and the next size.
-- Pieces: Ui/Glossy, in picture px.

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
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Tank"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local X, W = 204, 760
local TOP, TALL = 234, 236 -- the tank
local GY, GW, GH = 576, 716, 224 -- the fish under it
local ACROSS, GAP = 5, 12
local TW = (GW - GAP * (ACROSS - 1)) / ACROSS
local NX, NW = 984, 420 -- the next size
local NC = NX + NW / 2

-- Middle and box of fish i of n: staggered rows, more of them as the tank fills.
local function swimSpot(i: number, n: number): (number, number, number, number)
	local rows = if n <= 5 then 1 elseif n <= 12 then 2 else 3
	local perRow = math.ceil(n / rows)
	local r, c = (i - 1) // perRow, (i - 1) % perRow
	local cell = (W - 60) / math.min(perRow, n - r * perRow)
	local rowH = 168 / rows
	local swing = (if c % 2 == 0 then -1 else 1) * (if rows == 1 then 24 else rowH * 0.1)
	return X + 30 + cell * (c + 0.5),
		TOP + 36 + rowH * (r + 0.5) + swing,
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

local function nextSize(s: Surface, p: Profile, rebirth: () -> ())
	local index = Tanks.indexFor(p.tankSlots)
	local tank = Tanks.sizes[index + 1]
	local size = tank or Tanks.sizes[index]
	local card = Glossy.card(s, "tank-next", NX, TOP, NW, 566, "purple", 0.5, 0.46)
	Canvas.text(s, size.name, NC, TOP + 46, 56, WHITE, INK, NW - 30)
	Canvas.text(s, `Room for {size.holds} fish`, NC, TOP + 96, 36, GOLD, INK, NW - 30)
	Canvas.fitOpaque(card, size.id, NC, TOP + 262, 350, 260)
	local x, y, w, h = NX + 20, TOP + 430, NW - 40, 100
	if not tank then
		Canvas.text(s, "The biggest one there is!", NC, y + 46, 38, WHITE, INK, w)
		return
	end
	local price = Format.short(tank.price)
	if p.rebirths < tank.rebirth then
		Glossy.button(s, x, y - 16, w, h, "grey", `Needs Rebirth {tank.rebirth}`, rebirth)
		Canvas.pill(s, "bw-ico-coin", 40, 40, `then {price}`, 32, INK, NC, y + 110, 8)
	else
		local can = p.coins >= tank.price
		Canvas.text(s, "Make it bigger", NC, y - 14, 34, WHITE, INK, w)
		Glossy.button(
			s,
			x,
			y + 14,
			w,
			h,
			if can then "green" else "grey",
			price,
			if can
				then function()
					Actions.send(Remotes.UpgradeTank)
				end
				else nil,
			"bw-ico-coin"
		)
	end
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local profile: Profile? = nil
	local selected: string? = nil
	local render: (Profile) -> ()

	Glossy.window(s, Glossy.paint.leaf, "bw-ico-tank", "Tank", ctx.close)

	-- the water: the painted tank without its wooden rim, which hangs over the edge here
	local water = Glossy.slab(s, "tank-view", X, TOP, W, TALL, Glossy.paint.deep, 24, 4)
	Canvas.img(water, "tank-scene", X - 106, TOP - 58, 883 * 1.1, 270 * 1.24)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 24)
	corner.Parent = water.root
	local _, swim = Canvas.group(s, 0, 0, 1600, 900)

	-- what it earns, and the two buttons
	local income = Canvas.text(s, "", X + 6, 498, 42, WHITE, INK, 196, "left")
	Canvas.text(s, "tank earns", X + 6, 538, 30, WHITE, INK, 196, "left")
	Glossy.button(s, X + 212, 484, 222, 76, "blue", "Add my best", function()
		if profile then
			placeBest(profile)
		end
	end)
	Glossy.slab(s, "button-orange", X + 446, 484, W - 446, 76, Glossy.paint.orange, 24, 8)
	local bank = Canvas.text(s, "", X + 626, 519, 42, WHITE, "8a3505", 226)
	Canvas.fit(s, "bw-ico-coin", X + 484, 519, 56, 56)
	Canvas.button(s, X + 446, 484, W - 446, 76, function()
		Actions.send(Remotes.CollectTank)
	end)

	local _, gridHost = Canvas.group(s, 0, 0, 1600, 900)
	local _, side = Canvas.group(s, 0, 0, 1600, 900)
	local list: Surface? = nil -- kept while its height stays the same, so that it does not scroll back
	local lines = -1
	local th = 106 -- how high a fish's tile is: one row fills the room of two

	local function collect(p: Profile)
		local now = Economy.tankBankAt(p, workspace:GetServerTimeNow())
		Canvas.setText(bank, `Collect {Format.short(now)}`)
	end

	local function tile(ls: Surface, x: number, y: number, p: Profile, item: Types.FishItem)
		local look = Glossy.rarity[Fish.byId[item.speciesId].rarity] or Glossy.rarity.Other
		Glossy.tile(ls, "bag-" .. look.paint, x, y, TW, th, Glossy.paint[look.paint])
		Canvas.fit(ls, item.speciesId, x + TW / 2, y + (th - 26) / 2, TW - 14, th - 38)
		if selected == item.uid then
			Glossy.button(ls, x + 6, y + th - 58, TW - 12, 54, "red", "Take out", function()
				selected = nil
				Actions.send(Remotes.UnplaceFish, item.uid)
			end)
			return
		end
		local earns = `+{Format.short(Economy.tankIncome(p, item))}/s`
		Canvas.text(ls, earns, x + TW / 2, y + th - 19, 29, WHITE, INK, TW - 10)
		Canvas.button(ls, x, y, TW, th, function()
			selected = item.uid
			render(p)
		end)
	end

	render = function(p: Profile)
		profile = p
		Canvas.setText(income, `+{Format.short(Economy.tankIncomeTotal(p))}/s`)
		collect(p)

		swim:ClearAllChildren()
		local ws = Canvas.on(swim)
		for i, item in p.tank do
			local cx, cy, w, h = swimSpot(i, #p.tank)
			drift(Canvas.fitOpaque(ws, item.speciesId, cx, cy, w, h), i)
		end
		local tank = Tanks.sizes[Tanks.indexFor(p.tankSlots)]
		Glossy.chip(ws, X + 14, TOP + 32, 42, INK, `{tank.name}  {#p.tank} / {p.tankSlots}`)

		local need = math.ceil(p.tankSlots / ACROSS)
		th = if need == 1 then GH else 106
		local ls = list
		if ls and need == lines then
			ls.root:ClearAllChildren()
			ls.z = 0
		else
			gridHost:ClearAllChildren()
			lines = need
			ls = Glossy.column(Canvas.on(gridHost), X, GY, GW, GH, need * (th + GAP) - GAP)
			list = ls
		end
		local gs = ls :: Surface
		for i = 1, p.tankSlots do
			local x, y = X + (i - 1) % ACROSS * (TW + GAP), GY + (i - 1) // ACROSS * (th + GAP)
			local item = p.tank[i]
			if item then
				tile(gs, x, y, p, item)
			else
				Glossy.tile(gs, "bag-none", x, y, TW, th, Glossy.paint.night)
				Canvas.text(gs, "+", x + TW / 2, y + (th - 34) / 2, 62, WHITE, INK)
				Canvas.text(gs, "Add fish", x + TW / 2, y + th - 22, 28, WHITE, INK, TW - 10)
				Canvas.button(gs, x, y, TW, th, function()
					ctx.open("Bag", { tab = "Fish" })
				end)
			end
		end

		side:ClearAllChildren()
		nextSize(Canvas.on(side), p, function()
			ctx.open("Rebirth")
		end)
	end

	return {
		render = render,
		tick = function(_p: any?)
			if profile then
				collect(profile)
			end
		end,
	}
end

return Screen
