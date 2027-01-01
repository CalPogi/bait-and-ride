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
	local rays = Canvas.img(s, "fx-rays", CX - 620, -220, 1240, 1240)
	local glow = Canvas.img(s, "fx-glow", CX - 420, 50, 840, 700)
	glow.ImageColor3 = Color3.fromHex(color) -- the rays are gold: a tint turns them green
	rays.ImageTransparency, glow.ImageTransparency = 0.5, 0.35
	Canvas.loop(rays, TweenInfo.new(40, Enum.EasingStyle.Linear), { Rotation = 360 })
	Canvas.text(s, `{species.rarity}!`, CX, 130, 150, color, INK, 1000)
	Canvas.fit(s, item.speciesId, CX, 380, 620, 380)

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
	local TAG, GAP = 46, 14
	local wide = -GAP
	for _, tag in tags do
		wide += Canvas.textW(tag.word, TAG * 0.72) + TAG + GAP
	end
	local x = CX - wide / 2
	for _, tag in tags do
		Glossy.chip(s, x, 584, TAG, tag.color, tag.word)
		x += Canvas.textW(tag.word, TAG * 0.72) + TAG + GAP
	end

	Canvas.text(s, species.name, CX, 646, 76, WHITE, INK, 1000)
	Canvas.text(s, Format.weight(item.weightKg), CX, 712, 56, GOLD, INK, 600)
	Glossy.button(s, 390, 760, 400, 112, "green", "Put in tank", function()
		Actions.send(Remotes.PlaceFish, item.uid)
		ctx.close()
	end, "bw-ico-tank")
	Glossy.button(s, 814, 760, 400, 112, "orange", "Keep", ctx.close, "bw-ico-bag")
	return {}
end

return Screen
