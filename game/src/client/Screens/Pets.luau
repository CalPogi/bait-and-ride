--!strict
-- Pets (design board 15.22), in place of Draws: an egg, every pet inside it with its chance, and two buttons.
-- The last tab is the player's own pets. Nothing opens it until Kiel okays the look. Pieces: Ui/Glossy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetData = require(ReplicatedStorage.Shared.Data.Pets)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)

type Surface = Canvas.Surface
type Pet = PetData.Pet
type Egg = PetData.Egg
-- what the page needs to know about the player
export type Mine = { pearls: number, pets: { [string]: boolean }, equipped: string?, since: number }

local Screen = {}
Screen.title = "Pets"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local X, Y, GAP = 842, 234, 12
local CELL, TALL = 103, 130 -- one pet's tile
local MINE = "Mine"

local function picture(s: Surface, id: string, x: number, y: number, w: number, h: number)
	return Canvas.fit(s, "pet-" .. id, x, y, w, h)
end

-- The wallet in the header, left of the X.
local function wallet(s: Surface, pearls: number)
	Glossy.slab(s, "wallet", 1018, 138, 230, 62, Glossy.paint.night, 30, 4)
	Canvas.fit(s, "pearl", 1030, 168, 84, 84)
	Canvas.text(s, tostring(pearls), 1150, 166, 44, WHITE, INK, 150)
end

local function tile(s: Surface, x: number, y: number, w: number, pet: Pet, have: boolean)
	local look = Glossy.rarity[pet.rarity]
	Glossy.tile(s, "pet-" .. string.lower(pet.rarity), x, y, w, TALL, Glossy.paint[look.paint])
	if w > CELL then
		-- the best one gets a wide tile with its name
		picture(s, pet.id, x + 88, y + 66, 170, 124)
		Canvas.text(s, pet.name, x + w - 88, y + 32, 34, WHITE, INK, 160)
		Canvas.text(s, pet.rarity, x + w - 88, y + 64, 26, WHITE, "8a4a05", 160)
		Canvas.text(s, `{pet.percent}%`, x + w - 88, y + 101, 42, WHITE, INK)
	else
		picture(s, pet.id, x + w / 2, y + 50, w - 8, 88)
		Canvas.text(s, `{pet.percent}%`, x + w / 2, y + TALL - 21, 34, WHITE, INK, w)
	end
	if have then
		Canvas.fit(s, "check", x + w - 12, y + 12, 38, 38)
	end
end

-- A price: the pearl and the number, under the words of its button.
local function hatch(
	s: Surface,
	x: number,
	w: number,
	kind: string,
	label: string,
	cost: number,
	press: () -> ()
)
	local y, h = 664, 130
	Glossy.slab(s, "button-" .. kind, x, y, w, h, Glossy.paint[kind], 26, 10)
	Canvas.text(s, label, x + w / 2, y + 38, 48, WHITE, INK, w - 20)
	Canvas.pill(s, "pearl", 54, 54, tostring(cost), 44, INK, x + w / 2, y + 86, 8)
	Canvas.button(s, x, y, w, h, press)
end

local function eggPage(s: Surface, egg: Egg, mine: Mine, press: (number) -> ())
	local card = Glossy.card(s, "egg-card", 396, Y, 428, 560, "pink", 0.5, 0.42)
	Canvas.text(s, egg.name, 610, 282, 62, WHITE, INK, 400)
	local shell = Canvas.fit(card, egg.id, 610, 490, 420, 350)
	if egg.soon then
		shell.ImageColor3 = Color3.fromHex("3a3f66")
		Canvas.fit(s, "bw-ico-lock", 610, 480, 130, 130)
		Canvas.text(s, "Coming soon", 1122, 440, 72, WHITE, INK, 540)
		Canvas.text(s, egg.soon, 1122, 510, 38, GOLD, INK, 540)
		return
	end
	local left = egg.sure - mine.since
	Canvas.text(s, "Epic or better", 610, 700, 34, WHITE, INK, 390)
	Glossy.bar(
		s,
		424,
		726,
		372,
		42,
		mine.since / egg.sure,
		if left == 1 then "in the next egg" else `in {left} eggs or less`
	)
	-- the best pet fills three places, the twelve others one each
	local at = 0
	for i, pet in egg.pets do
		local wide = if i == 1 then 3 else 1
		tile(
			s,
			X + at % 5 * (CELL + GAP),
			Y + at // 5 * (TALL + GAP),
			CELL * wide + GAP * (wide - 1),
			pet,
			mine.pets[pet.id] == true
		)
		at += wide
	end
	hatch(s, X, 275, "green", "Hatch 1", egg.cost1, function()
		press(1)
	end)
	hatch(s, X + 287, 275, "orange", "Hatch 10", egg.cost10, function()
		press(10)
	end)
end

local function minePage(
	s: Surface,
	mine: Mine,
	picked: string?,
	pick: (string) -> (),
	equip: (string) -> ()
)
	local pet = PetData.byId[picked or mine.equipped or ""]
	local look = if pet then Glossy.rarity[pet.rarity] else nil
	local card =
		Glossy.card(s, "my-pet", 396, Y, 428, 560, if look then look.paint else "deep", 0.5, 0.42)
	if pet and look then
		picture(card, pet.id, 610, 436, 380, 320)
		Canvas.text(s, pet.name, 610, 282, 52, WHITE, INK, 400)
		Canvas.text(s, pet.perk, 610, 634, 42, GOLD, INK, 400)
		if mine.equipped == pet.id then
			Glossy.button(s, 440, 678, 340, 96, "grey", "With you")
		else
			Glossy.button(s, 440, 678, 340, 96, "green", "Take along", function()
				equip(pet.id)
			end)
		end
	end
	local have, all = 0, PetData.eggs[1].pets
	for i, one in all do
		local x, y = X + (i - 1) % 5 * (CELL + GAP), Y + (i - 1) // 5 * (TALL + 28)
		if mine.pets[one.id] then
			have += 1
			Glossy.tile(
				s,
				"pet-" .. string.lower(one.rarity),
				x,
				y,
				CELL,
				TALL,
				Glossy.paint[Glossy.rarity[one.rarity].paint]
			)
			picture(s, one.id, x + CELL / 2, y + 64, CELL - 6, 108)
			if mine.equipped == one.id then
				Canvas.fit(s, "check", x + CELL - 12, y + 12, 42, 42)
			end
			Canvas.button(s, x, y, CELL, TALL, function()
				pick(one.id)
			end)
		else
			Glossy.tile(s, "pet-none", x, y, CELL, TALL, Glossy.paint.night)
			picture(s, one.id, x + CELL / 2, y + 64, CELL - 20, 92).ImageColor3 =
				Color3.fromHex("0a1c40")
		end
	end
	Glossy.bar(s, X + 4, 728, 555, 46, have / #all, `{have} / {#all} pets`)
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local tab = if ctx.args and ctx.args.tab then ctx.args.tab else PetData.eggs[1].tab
	local picked: string? = nil
	local mine: Mine? = nil
	Glossy.window(s, Glossy.paint.purple, "bw-ico-draws", "Pets", ctx.close)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)

	local function fill()
		local m = mine
		if not m then
			return
		end
		host:ClearAllChildren()
		local hs = Canvas.on(host)
		wallet(hs, m.pearls)
		local function tabAt(i: number, icon: string, name: string, locked: boolean)
			local y = Y + (i - 1) * 142
			Glossy.tab(hs, 204, y, 174, 130, icon, name, name == tab)
			if locked then
				Canvas.fit(hs, "bw-ico-lock", 348, y + 34, 46, 46)
			end
			Canvas.button(hs, 204, y, 174, 130, function()
				tab = name
				fill()
			end)
		end
		for i, egg in PetData.eggs do
			tabAt(i, egg.id, egg.tab, egg.soon ~= nil)
			if egg.tab == tab then
				eggPage(hs, egg, m, function(count)
					ctx.hatch(egg, count)
				end)
			end
		end
		tabAt(#PetData.eggs + 1, "pet-" .. (m.equipped or "duck"), MINE, false)
		if tab == MINE then
			minePage(hs, m, picked, function(id)
				picked = id
				fill()
			end, ctx.equip)
		end
	end

	return {
		render = function(m: Mine)
			mine = m
			fill()
		end,
	}
end

-- ---- hatching ----
export type Hatched = { pet: string, new: boolean }

local function light(s: Surface, color: string)
	local rays = Canvas.img(s, "fx-rays", 800 - 640, 420 - 640, 1280, 1280)
	local glow = Canvas.img(s, "fx-glow", 800 - 460, 420 - 400, 920, 800)
	glow.ImageColor3 = Color3.fromHex(color)
	rays.ImageTransparency, glow.ImageTransparency = 0.45, 0.25
	Canvas.loop(rays, TweenInfo.new(40, Enum.EasingStyle.Linear), { Rotation = 360 })
end

-- The egg before it opens. cracks: 0 whole, 1, 2; lean: degrees.
function Screen.egg(body: GuiObject, egg: Egg, cracks: number)
	local s = Glossy.on(body, true)
	light(s, "ffd84a")
	Canvas.fit(s, if cracks > 0 then `{egg.id}-crack{cracks}` else egg.id, 800, 450, 760, 620)
	Canvas.text(s, "Tap the egg!", 800, 820, 76, WHITE, INK, 900)
end

-- One pet out of its egg.
function Screen.one(body: GuiObject, egg: Egg, got: Hatched, close: () -> (), again: () -> ())
	local pet = PetData.byId[got.pet]
	local s = Glossy.on(body, true)
	local color = Glossy.paint[Glossy.rarity[pet.rarity].paint].top
	light(s, color)
	Canvas.text(s, `{pet.rarity}!`, 800, 92, 130, color, INK, 1100)
	picture(s, pet.id, 800, 378, 640, 440)
	if got.new then
		Glossy.chip(s, 800 - Canvas.textW("New!", 36) / 2 - 25, 606, 50, "e0303c", "New!")
	else
		Canvas.pill(s, "pearl", 60, 60, `+{PetData.AGAIN[pet.rarity]}`, 48, INK, 800, 606, 8)
	end
	Canvas.text(s, pet.name, 800, 668, 78, WHITE, INK, 1000)
	Canvas.text(s, pet.perk, 800, 730, 48, GOLD, INK, 800)
	Glossy.button(s, 390, 772, 400, 108, "green", if got.new then "Take along" else "Okay", close)
	Glossy.button(s, 814, 772, 400, 108, "orange", `Hatch again  {egg.cost1}`, again, "pearl")
end

-- Ten at once.
function Screen.ten(body: GuiObject, got: { Hatched }, close: () -> ())
	local s = Glossy.on(body, true)
	light(s, "ffd84a")
	local new, back = 0, 0
	for _, g in got do
		if g.new then
			new += 1
		else
			back += PetData.AGAIN[PetData.byId[g.pet].rarity]
		end
	end
	Canvas.text(
		s,
		if new == 1 then "1 new pet!" else `{new} new pets!`,
		800,
		110,
		110,
		WHITE,
		INK,
		1100
	)
	for i, g in got do
		local pet = PetData.byId[g.pet]
		local x, y = 180 + (i - 1) % 5 * 252, 212 + (i - 1) // 5 * 274
		Glossy.card(s, "pet-card", x, y, 232, 254, Glossy.rarity[pet.rarity].paint, 0.5, 0.4)
		picture(s, pet.id, x + 116, y + 100, 210, 172)
		if g.new then
			Canvas.text(s, pet.name, x + 116, y + 216, 34, WHITE, INK, 216)
			Glossy.ribbon(s, x, y + 10, "New!")
		else
			Canvas.pill(
				s,
				"pearl",
				46,
				46,
				`+{PetData.AGAIN[pet.rarity]}`,
				40,
				INK,
				x + 116,
				y + 216,
				6
			)
		end
	end
	Glossy.button(s, 600, 774, 400, 108, "green", "Nice!", close)
	if back > 0 then
		Canvas.pill(s, "pearl", 60, 60, `+{back}`, 48, INK, 1120, 826, 8)
	end
end

return Screen
