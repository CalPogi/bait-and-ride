--!strict
-- Draws (design board 15.22), for eggs only: an egg, every pet inside it with its chance, and two buttons. The
-- pet index is Screens/Pets, the player's own pets are in the Bag (Kiel, 2027-01-02). The server rolls
-- (server/Systems/DrawSystem); the hatching plays over the page. Pieces: Ui/Glossy.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local PetData = require(ReplicatedStorage.Shared.Data.Pets)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)

type Surface = Canvas.Surface
type Pet = PetData.Pet
type Egg = PetData.Egg
type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Draws"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local X, Y, GAP = 842, 234, 12
local CELL, TALL = 103, 130 -- one pet's tile

local function calm(): boolean
	return (GuiService :: any).ReducedMotionEnabled == true
end

local function picture(s: Surface, id: string, x: number, y: number, w: number, h: number)
	return Canvas.fit(s, "pet-" .. id, x, y, w, h)
end

-- The wallet in the header, left of the X.
local function wallet(s: Surface, pearls: number)
	Glossy.slab(s, "wallet", 1018, 138, 230, 62, Glossy.paint.night, 30, 4)
	Canvas.fit(s, "pearl", 1030, 168, 84, 84)
	Canvas.text(s, Format.short(pearls), 1150, 166, 44, WHITE, INK, 150)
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

-- A button with its price under its words: pearls, or how many eggs the player has won.
local function hatch(
	s: Surface,
	x: number,
	w: number,
	kind: string,
	label: string,
	cost: number | string,
	press: () -> ()
)
	local y, h = 664, 130
	Glossy.slab(s, "button-" .. kind, x, y, w, h, Glossy.paint[kind], 26, 10)
	Canvas.text(s, label, x + w / 2, y + 38, 48, WHITE, INK, w - 20)
	if typeof(cost) == "string" then
		Canvas.text(s, cost, x + w / 2, y + 86, 44, GOLD, INK, w - 20)
	else
		Canvas.pill(s, "pearl", 54, 54, tostring(cost), 44, INK, x + w / 2, y + 86, 8)
	end
	Canvas.button(s, x, y, w, h, press)
end

local function eggPage(s: Surface, egg: Egg, p: Profile, press: (number) -> ())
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
	if egg.sure > 1 then
		local since = p.drawPity[egg.id] or 0
		local left = egg.sure - since
		Canvas.text(s, "Epic or better", 610, 700, 34, WHITE, INK, 390)
		Glossy.bar(
			s,
			424,
			726,
			372,
			42,
			since / egg.sure,
			if left == 1 then "in the next egg" else `in {left} eggs or less`
		)
	else
		Canvas.text(s, "Always Epic or better!", 610, 736, 38, GOLD, INK, 390)
	end
	-- the best pet fills three places, the others one each
	local at = 0
	for i, pet in egg.pets do
		local wide = if i == 1 then 3 else 1
		tile(
			s,
			X + at % 5 * (CELL + GAP),
			Y + at // 5 * (TALL + GAP),
			CELL * wide + GAP * (wide - 1),
			pet,
			p.pets[pet.id] == true
		)
		at += wide
	end
	local free = p.freeEggs[egg.id] or 0
	local function one()
		press(1)
	end
	local words = if free == 1 then "1 free egg" else `{free} free eggs`
	if egg.cost1 <= 0 then
		if free > 0 then
			hatch(s, X, 562, "green", "Hatch", words, one)
		else
			Canvas.text(s, egg.won or "", X + 281, 728, 46, GOLD, INK, 540)
		end
		return
	end
	-- unknown (attribute not set yet) counts as restricted, as on the server
	local blocked = (Players.LocalPlayer :: Player):GetAttribute("DrawsRestricted") ~= false
	if blocked and free > 0 then
		hatch(s, X, 562, "green", "Hatch", words, one)
	elseif blocked then
		Canvas.text(s, "Win eggs at events to hatch them", X + 281, 728, 38, GOLD, INK, 540)
	else
		local price: number | string = if free > 0 then words else egg.cost1
		hatch(s, X, 275, "green", "Hatch 1", price, one)
		hatch(s, X + 287, 275, "orange", "Hatch 10", egg.cost10, function()
			press(10)
		end)
	end
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local tab = if ctx.args and ctx.args.tab then ctx.args.tab else PetData.eggs[1].tab
	local profile: Profile? = nil
	local waiting = 0 -- an answer is on its way until then
	local play: (Egg, { Hatched }) -> ()
	-- Sends it, or opens the pearls in the Store when there are too few.
	local function hatchNow(egg: Egg, count: number): boolean
		local p = profile
		if not p or os.clock() < waiting then
			return false
		end
		local free = count == 1 and (p.freeEggs[egg.id] or 0) > 0
		if not free and p.pearls < (if count == 10 then egg.cost10 else egg.cost1) then
			ctx.open("Store", { tab = "Pearls" })
			return false
		end
		waiting = os.clock() + 3
		Actions.send(Remotes.Draw, egg.id, count)
		return true
	end

	Glossy.window(s, Glossy.paint.purple, "bw-ico-draws", "Draws", ctx.close)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)

	local fill: () -> ()
	local tabs = Glossy.tabs(s, 204, Y, function(i)
		tab = PetData.eggs[i].tab
		fill()
	end)
	fill = function()
		local m = profile
		if not m then
			return
		end
		host:ClearAllChildren()
		local hs = Canvas.on(host)
		wallet(hs, m.pearls)
		local column = {}
		for _, egg in PetData.eggs do
			table.insert(column, {
				icon = egg.id,
				label = egg.tab,
				open = egg.tab == tab,
				locked = egg.soon ~= nil,
			})
			if egg.tab == tab then
				eggPage(hs, egg, m, function(count)
					hatchNow(egg, count)
				end)
			end
		end
		tabs(column)
	end

	-- The hatching, over the whole window: the egg, three taps (or a little patience), then what was in it.
	local stage: Frame? = nil
	local function over()
		if stage then
			stage:Destroy()
			stage = nil
		end
	end
	play = function(egg: Egg, got: { Hatched })
		over()
		local root = Instance.new("TextButton")
		root.Text = ""
		root.AutoButtonColor = false
		root.BackgroundColor3 = Color3.fromHex("0b1a3c")
		root.BackgroundTransparency = 0.12
		root.BorderSizePixel = 0
		root.Size = UDim2.fromOffset(1672 * 3, 941 * 3)
		root.Position = UDim2.fromOffset(-1672, -941)
		root.ZIndex = 500
		root.Parent = ctx.body
		stage = root :: any
		local body = Instance.new("Frame")
		body.BackgroundTransparency = 1
		body.Size = UDim2.fromOffset(1672, 941)
		body.Position = UDim2.fromOffset(1672, 941)
		body.Parent = root
		local cracks, turn = 0, 0
		local function show()
			if root.Parent == nil then
				return
			end
			turn += 1
			cracks = 3
			body:ClearAllChildren()
			Audio.play("draw-open")
			if #got > 1 then
				Screen.ten(body, got, over)
				return
			end
			local first = got[1]
			Screen.one(body, egg, first, function()
				local p = profile
				-- a new pet without a free place: "Take along" swaps it in
				if first.new and p and not table.find(p.petsOut, first.pet) then
					Actions.send(Remotes.EquipPet, first.pet)
				end
				over()
			end, function()
				if not hatchNow(egg, 1) then
					over()
				end
			end, profile)
		end
		local function crack()
			if cracks >= 2 then
				if cracks == 2 then
					show()
				end
				return
			end
			cracks += 1
			turn += 1
			body:ClearAllChildren()
			Audio.play("draw-land")
			Screen.egg(body, egg, cracks)
			local mine = turn
			task.delay(0.7, function()
				if mine == turn then
					crack()
				end
			end)
		end
		if calm() then
			show()
			return
		end
		Audio.play("draw-fall")
		Screen.egg(body, egg, 0)
		task.delay(2.5, function()
			if turn == 0 and root.Parent ~= nil then
				crack()
			end
		end)
		root.Activated:Connect(crack)
	end

	local heard = State.DrawResult:Connect(function(id: string, got: { Hatched })
		waiting = 0
		local egg = PetData.eggById[id]
		if egg and #got > 0 then
			play(egg, got)
		end
	end)
	local allowed = (Players.LocalPlayer :: Player)
		:GetAttributeChangedSignal("DrawsRestricted")
		:Connect(fill)
	host.Destroying:Once(function()
		heard:Disconnect()
		allowed:Disconnect()
	end)

	return {
		render = function(p: Profile)
			profile = p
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
	local cracked = `{egg.id}-crack{cracks}`
	local shell = Canvas.fit(s, if Canvas.has(cracked) then cracked else egg.id, 800, 450, 760, 620)
	-- it rocks, harder with every crack
	shell.Rotation = -3 * (cracks + 1)
	Canvas.loop(
		shell,
		TweenInfo.new(
			0.45 / (cracks + 1),
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true
		),
		{ Rotation = 3 * (cracks + 1) }
	)
	Canvas.text(s, "Tap the egg!", 800, 820, 76, WHITE, INK, 900)
end

-- One pet out of its egg.
function Screen.one(
	body: GuiObject,
	egg: Egg,
	got: Hatched,
	close: () -> (),
	again: () -> (),
	p: Profile?
)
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
	local free = if p then p.freeEggs[egg.id] or 0 else 0
	if free > 0 then
		Glossy.button(s, 814, 772, 400, 108, "orange", `Hatch again ({free} free)`, again)
	elseif egg.cost1 > 0 then
		Glossy.button(s, 814, 772, 400, 108, "orange", `Hatch again  {egg.cost1}`, again, "pearl")
	end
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
