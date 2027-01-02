--!strict
-- Catch card (design board 15.7): shown for new fish and for Rare and up. The fish in light rays, its name and
-- weight, and two buttons: into the tank, or keep it in the Bag. No Sell here (Kiel, 2027-01-01).
-- args = { item, value, isNew, isBest }. Pieces: Ui/Glossy, in picture px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

local Screen = {}
Screen.title = "Nice catch!"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local CX = 800

function Screen.build(ctx)
	local args = ctx.args
	local item = args.item
	local species = Fish.byId[item.speciesId]
	local look = Glossy.rarity[species.rarity] or Glossy.rarity.Other
	local s = Glossy.on(ctx.body, true)

	local color = Glossy.paint[look.paint].top
	local rays = Glossy.rays(s, CX, 365, 1500, color, 0.1)
	Canvas.loop(rays, TweenInfo.new(40, Enum.EasingStyle.Linear), { Rotation = 360 })
	local run = {
		color,
		Glossy.paint[look.paint].low,
		Glossy.line[look.paint] or INK,
	}
	Glossy.words(s, `{species.rarity}!`, CX, 97, 184, run, -4)
	Canvas.fitOpaque(s, item.speciesId, 790, 362, 530, 340)

	-- what is special about this one: new or the best so far, a size, a mutation
	local tags: { { word: any, color: string } } = {}
	if args.isNew then
		table.insert(tags, { word = "New!", color = "e0303c" })
	elseif args.isBest then
		table.insert(tags, { word = "Your biggest!", color = "ef8a12" })
	end
	if item.sizeId ~= "Normal" then
		table.insert(tags, { word = item.sizeId, color = "2b7fe0" })
	end
	if item.mutation then
		table.insert(tags, { word = item.mutation, color = "9a3fd0" })
	end
	local TAG, GAP = 52, 14
	local wide = -GAP
	for _, tag in tags do
		wide += Canvas.textW(tag.word, TAG * 0.72) + TAG + GAP
	end
	local x = CX - wide / 2
	for _, tag in tags do
		Glossy.chip(s, x, 540, TAG, tag.color, tag.word)
		x += Canvas.textW(tag.word, TAG * 0.72) + TAG + GAP
	end

	Canvas.text(s, species.name, CX, 600, 84, WHITE, INK, 1000)
	Canvas.text(s, Format.weight(item.weightKg), CX, 678, 62, GOLD, INK, 600)
	Glossy.button(s, 390, 733, 396, 123, "big-green", "Put in tank", function()
		Actions.send(Remotes.PlaceFish, item.uid)
		ctx.close()
	end, "bw-ico-tank", 44)
	Glossy.button(s, 814, 733, 394, 123, "big-orange", "Keep", ctx.close, "bw-ico-bag", 44)
	return {}
end

return Screen
