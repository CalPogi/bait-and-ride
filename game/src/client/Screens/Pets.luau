--!strict
-- Pets (design board 15.23): the index of every pet by egg, dark shapes until hatched, as the Fish Index does
-- for fish. Eggs are hatched on Draws (Screens/Draws), the player's own pets are in the Bag.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetData = require(ReplicatedStorage.Shared.Data.Pets)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)

type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Pets"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local X, Y, W, H = 402, 232, 960, 484
local ACROSS, GAP = 4, 14
local TW, TH = (W - GAP * (ACROSS - 1)) / ACROSS, 236

local function drawTile(s: Surface, x: number, y: number, pet: PetData.Pet, have: boolean)
	local cx, icon = x + TW / 2, "pet-" .. pet.id
	if not have then
		Glossy.tile(s, "pet-none", x, y, TW, TH, Glossy.paint.night)
		Canvas.fit(s, icon, cx, y + 104, 190, 148).ImageColor3 = Color3.fromHex("0a1c40")
		Canvas.text(s, "???", cx, y + 206, 34, WHITE, INK)
		return
	end
	local look = Glossy.rarity[pet.rarity]
	Glossy.tile(s, "pet-" .. look.paint, x, y, TW, TH, Glossy.paint[look.paint])
	Canvas.fit(s, icon, cx, y + 96, 200, 156)
	Glossy.chip(s, x + 10, y + 24, 30, look.chip, pet.rarity)
	Canvas.text(s, pet.name, cx, y + 183, 32, WHITE, INK, TW - 16)
	Canvas.text(s, pet.perk, cx, y + 214, 28, GOLD, INK, TW - 16)
end

-- pets: the ids the player has ever hatched
function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local eggs: { PetData.Egg } = {}
	for _, egg in PetData.eggs do
		if not egg.again then
			table.insert(eggs, egg)
		end
	end
	local open = eggs[1]
	local pets: { [string]: boolean } = {}

	Glossy.window(s, Glossy.paint.teal, "pet-pup", "Pets", ctx.close)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)

	local fill: () -> ()
	local tabs = Glossy.tabs(s, 206, Y, function(i)
		open = eggs[i]
		fill()
	end)
	fill = function()
		host:ClearAllChildren()
		local hs = Canvas.on(host)
		local column = {}
		for _, egg in eggs do
			table.insert(column, {
				icon = egg.id,
				label = egg.tab,
				open = egg == open,
				locked = egg.soon ~= nil,
			})
		end
		tabs(column)
		if open.soon then
			Canvas.text(hs, "Coming soon", X + W / 2, Y + 200, 72, WHITE, INK, W)
			Canvas.text(hs, open.soon, X + W / 2, Y + 280, 44, GOLD, INK, W)
			return
		end
		-- the best ones first, as on Draws
		local lines, have = math.ceil(#open.pets / ACROSS), 0
		local ls = Glossy.column(hs, X, Y, W, H, lines * (TH + GAP) - GAP)
		for i, pet in open.pets do
			have += if pets[pet.id] then 1 else 0
			local x, y = X + (i - 1) % ACROSS * (TW + GAP), Y + (i - 1) // ACROSS * (TH + GAP)
			drawTile(ls, x, y, pet, pets[pet.id] == true)
		end
		Glossy.bar(hs, X + 4, 744, 600, 46, have / #open.pets, `{have} / {#open.pets} pets`)
		Glossy.button(hs, X + 630, 734, 334, 66, "green", "Hatch eggs", function()
			ctx.open("Draws")
		end)
	end

	return {
		render = function(mine: { pets: { [string]: boolean } })
			pets = mine.pets
			fill()
		end,
	}
end

return Screen
