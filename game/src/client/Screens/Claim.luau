--!strict
-- Claim your plot (board 4.1). Opens on join until the player has a plot.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-claim.ps1 (approved 2026-12-15), in board px.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

local Screen = {}
Screen.title = "Your Plot"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "2a140a"
local BROWN = "4a2110"

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local fcx = 830.5

	-- golden light and sparkles behind the pop-up
	Canvas.shine(s, 832, 507, 790, 545)
	Canvas.glint(s, 457, 140, 46)
	Canvas.glint(s, 1208, 148, 50)
	Canvas.glint(s, 292, 445, 54)
	Canvas.glint(s, 1385, 432, 66)

	-- frame and close button
	Canvas.opaque(s, "cl-frame", 310, 147, 1044, 721)
	Canvas.img(s, "close-button", 1228, 107, 148, 144)
	Canvas.button(s, 1228, 107, 148, 144, ctx.close)

	-- hanging title sign, palm island, title + wave
	Canvas.opaque(s, "cl-sign", 499, 0, 666, 238)
	Canvas.iconH(s, "cl-palm", 659, 158, 164, 200)
	Canvas.text(s, "Your Plot", 920, 143, 70, WHITE, BROWN, 322)
	Canvas.img(s, "title-wave", 782, 188, 276, 28)

	-- heading and sub plank
	Canvas.text(s, "This island is free!", fcx, 283, 84, WHITE, BROWN, 676)
	Canvas.opaque(s, "cl-splash-l", 403, 267, 66, 66)
	Canvas.opaque(s, "cl-splash-r", 1212, 267, 66, 66)
	Canvas.capped(s, "cl-sub", fcx - 411, 328, 822, 60)
	Canvas.text(s, "Claim it for your own aquarium house and dock.", fcx, 360, 30, INK, nil, 700)

	-- perk cards 294×262, 12 apart; labels share one size
	local perks =
		{ { "cl-bowl", "Aquarium" }, { "cl-dock", "Private dock" }, { "cl-bag", "Idle coins" } }
	local ps = Canvas.rowSize({ perks[1][2], perks[2][2], perks[3][2] }, 36, 196)
	for i, q in perks do
		local x0 = fcx - 453 + (i - 1) * 306
		local y0 = 400
		Canvas.opaque(s, "cl-card", x0, y0, 294, 262)
		Canvas.iconH(s, q[1], x0 + 147, y0 + 96, 178, 270)
		Canvas.text(s, q[2], x0 + 0.5 * 294, y0 + 0.834 * 262 + 2, ps, INK)
	end

	-- claim button (icon + text as one unit)
	Canvas.capped(s, "cl-btn", fcx - 340, 674, 680, 126)
	Canvas.pill(
		s,
		"cl-map",
		112 * Canvas.aspect("cl-map"),
		112,
		"Claim plot",
		66,
		"4b1d0c",
		fcx,
		737,
		12
	)
	Canvas.button(s, fcx - 340, 674, 680, 126, function()
		Actions.send(Remotes.ClaimPlot)
	end)

	local player = Players.LocalPlayer :: Player
	local conn
	conn = player:GetAttributeChangedSignal("Plot"):Connect(function()
		conn:Disconnect()
		ctx.close()
	end)
	return {}
end

return Screen
