--!strict
-- Rewards (design board 15.31): the community chest, four cards and the code box. Likes and favorites are only
-- asked for, never paid for (Roblox does not allow that). Pieces: Ui/Glossy, in picture px.

local AvatarEditorService = game:GetService("AvatarEditorService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Rewards"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local X, W = 204, 1200
local CY, CH = 424, 272 -- the four cards
local GAP = 14
local CW = (W - GAP * 3) / 4

-- colour, title, picture, prize picture, prize; step: which of the chest's three it is
type Card = {
	paint: string,
	title: string,
	art: string,
	icon: string?,
	prize: string,
	step: string?,
}
local CARDS: { Card } = {
	{ paint = "leaf", title = "Like the game", art = "rw-like", prize = "It helps us grow" },
	{
		paint = "purple",
		title = "Join the group",
		art = "rw-group",
		icon = "bait-golden-lure",
		prize = "Golden Lure x2",
		step = "group",
	},
	{
		paint = "blue",
		title = "Join our Discord",
		art = "rw-discord",
		icon = "bait-golden-lure",
		prize = "Golden Lure x3",
		step = "discord",
	},
	{
		paint = "pink",
		title = "Follow on TikTok",
		art = "rw-tiktok",
		icon = "boost-luck",
		prize = "2x luck, 30 min",
		step = "tiktok",
	},
}

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	Glossy.window(s, Glossy.paint.red, "bw-ico-rewards", "Rewards", ctx.close)

	-- the chest
	local chest = Glossy.card(s, "chest-card", X, 234, W, 176, "deep", 0.11, 0.5)
	Canvas.fit(chest, "rw-chest", X + 134, 320, 214, 156)
	Canvas.text(s, "Community chest", X + 262, 274, 54, WHITE, INK, 470, "left")

	for i, c in CARDS do
		local x = X + (i - 1) * (CW + GAP)
		local mx = x + CW / 2
		local card = Glossy.card(s, "reward-card", x, CY, CW, CH, c.paint, 0.5, 0.42)
		Canvas.text(s, c.title, mx, CY + 32, 36, WHITE, INK, CW - 24)
		Canvas.fit(card, c.art, mx, CY + 106, 200, 104)
		if c.icon then
			Canvas.pill(s, c.icon, 40, 40, c.prize, 30, INK, mx, CY + 176, 6)
		else
			Canvas.text(s, c.prize, mx, CY + 176, 30, WHITE, INK, CW - 24)
		end
	end

	-- the code box: a real TextBox on a white field
	Glossy.slab(s, "code-row", X, 710, W, 92, Glossy.paint.orange, 24, 6)
	Canvas.fit(s, "rw-ticket", X + 74, 752, 120, 84)
	Glossy.tile(s, "code-field", X + 146, 724, 744, 60, Glossy.paint.white)
	local _, field = Canvas.group(s, X + 146, 724, 744, 60)
	local box = Instance.new("TextBox")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundTransparency = 1
	box.Text = ""
	box.PlaceholderText = "Type a code here"
	box.PlaceholderColor3 = Color3.fromHex("7f94b5")
	box.Font = Enum.Font.FredokaOne
	box.TextSize = 40
	box.TextColor3 = Color3.fromHex(INK)
	box.ClearTextOnFocus = false
	box.Parent = field
	Glossy.button(s, X + 910, 720, 272, 68, "green", "Redeem", function()
		if box.Text ~= "" then
			Actions.send(Remotes.RedeemCode, box.Text)
			box.Text = ""
		end
	end)

	-- what follows the profile, apart from the box, so that a half typed code stays
	local _, host = Canvas.group(s, 0, 0, 1600, 900)

	return {
		render = function(p: Profile)
			host:ClearAllChildren()
			local hs = Canvas.on(host)
			local done = 0
			for _, c in CARDS do
				if c.step and p.social[c.step] then
					done += 1
				end
			end
			if p.social.chest then
				Canvas.text(hs, "Opened! Thank you.", X + 264, 340, 42, GOLD, INK, 500, "left")
			else
				Canvas.text(hs, "Do all 3 to open it", X + 264, 324, 34, WHITE, INK, 470, "left")
				Canvas.fit(hs, "bait-jig", X + 290, 370, 58, 50)
				Canvas.text(hs, "Glow Jig x10", X + 324, 370, 34, GOLD, INK, 200, "left")
				Canvas.fit(hs, "bw-ico-coin", X + 556, 370, 50, 50)
				Canvas.text(hs, "10M", X + 588, 370, 34, GOLD, INK, 100, "left")
			end
			Glossy.bar(hs, X + 770, 296, 390, 54, done / 3, `{done} / 3`)

			for i, c in CARDS do
				local x = X + (i - 1) * (CW + GAP) + 16
				local function put(kind: string, label: string, act: (() -> ())?)
					Glossy.button(hs, x, CY + 198, CW - 32, 62, kind, label, act)
				end
				if not c.step then
					put("orange", "Favorite", function()
						pcall(function()
							AvatarEditorService:PromptSetFavorite(
								game.PlaceId,
								Enum.AvatarItemType.Asset,
								true
							)
						end)
					end)
				elseif p.social[c.step] then
					put("grey", "Claimed")
					Canvas.fit(hs, "check", x + CW - 44, CY + 200, 52, 52)
				elseif c.step ~= "group" then
					put("green", "Enter code", function()
						box:CaptureFocus()
					end)
				elseif Config.GROUP_ID == 0 then
					put("grey", "Soon")
				else
					put("green", "Claim", function()
						Actions.send(Remotes.ClaimSocial, "group")
					end)
				end
			end
		end,
	}
end

return Screen
