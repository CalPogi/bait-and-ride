--!strict
-- Rewards (board 4.13): Community Chest, four social cards and the code box.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-rewards.ps1, in board px. The art is drawn
-- once; the chest steps, count and the card buttons are redrawn from the profile. Likes/favorites are only
-- prompted, never rewarded (Roblox doesn't allow paying for them).

local AvatarEditorService = game:GetService("AvatarEditorService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Rewards"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local BROWN = "3e2818"
local GOLD = "ffe27a"
local NAVY = "0d2f52"
local CHIP: { [string]: string } = { teal = "0b4a52", grey = "3a3a3a", lime = "2f5a12" }

-- colour, ribbon stroke, title, tag, picture, prize icon, prize text
local CARDS = {
	{ "green", "1f5a12", "Like + Favorite", "IN GAME", "rw-like", "", "Helps the game grow." },
	{ "purple", "3a1a63", "Join the Group", "ROBLOX", "rw-group", "rw-lure", "Golden Lure ×2" },
	{ "blue", "0e3a73", "Join our Discord", "DISCORD", "rw-discord", "rw-lure", "Golden Lure ×3" },
	{ "pink", "6a1240", "Follow on TikTok", "TIKTOK", "rw-tiktok", "rw-clover", "2× Luck 30 min" },
}

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)

	-- panel, title, close
	Canvas.opaque(s, "shop-panel", 118, 95, 1432, 818)
	Canvas.img(s, "title-sign", 834 - 254.5, 3, 509, 170)
	Canvas.pill(s, "rw-gift", 82, 86, "Rewards", 62, BROWN, 834, 96, 14)
	Canvas.img(s, "title-wave", 834 + (82 + 14) / 2 - 80, 126, 160, 24) -- under the text's centre
	Canvas.fit(s, "close-button", 1494, 128, 128, 128)
	Canvas.button(s, 1430, 64, 128, 128, ctx.close)

	-- Community Chest banner: title | steps line, prizes, rope track | chest with the n / 3 pill
	Canvas.capped(s, "chest-banner", 193, 162, 1279, 160)
	Canvas.text(s, "Community", 383, 217, 44, WHITE, NAVY, 300)
	Canvas.text(s, "Chest", 383, 267, 44, WHITE, NAVY, 300)
	local _, rule = Canvas.group(s, 560, 184, 4, 116) -- the mock's round-capped line (186..298 plus 2 px caps)
	rule.BackgroundTransparency = 0
	rule.BackgroundColor3 = Color3.fromHex("e8f4ff")
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = rule
	local trH = 44
	local trW = trH * 882 / 120
	local trX = 588
	Canvas.opaque(s, "rope-track", trX, 281 - trH / 2, trW, trH)
	Canvas.fitOpaque(s, "rw-chest", 1330, 218, 160, 112)
	Canvas.opaque(s, "pill-slate", 1264, 266, 132, 44)

	-- four social cards, 310×400, 13 apart from x 193
	for c, k in CARDS do
		local cx0, cy0 = 193 + (c - 1) * 323, 336
		local mx = cx0 + 155
		Canvas.opaque(s, `social-card-{k[1]}`, cx0, cy0, 310, 400)
		-- maxW 200 not the mock's 196: "Join our Discord" is 195.9 wide after one shrink step, so a hair wider
		-- measure in Roblox (advance vs ink) made it shrink a second time, ~8% smaller than the mock
		Canvas.text(s, k[3], mx, cy0 + 31, 26, WHITE, k[2], 200)
		Canvas.opaque(s, "tag-dark", mx - 64, cy0 + 66, 128, 32)
		Canvas.text(s, k[4], mx, cy0 + 82, 17, WHITE, nil, 108)
		Canvas.fitOpaque(s, k[5], mx, cy0 + 184.5, 266, 140)
		local pi = k[6]
		if pi ~= "" then
			local pw = 32 * Canvas.aspect(pi)
			local x0 = mx - (pw + 8 + Canvas.textW(k[7], 24)) / 2
			Canvas.fitOpaque(s, pi, x0 + pw / 2, cy0 + 276, pw, 32)
			Canvas.text(s, k[7], x0 + pw + 8, cy0 + 276, 24, INK, nil, 0, "left")
		else
			Canvas.text(s, k[7], mx, cy0 + 276, 23, INK, nil, 266)
		end
	end

	-- code bar: ticket, field (a real TextBox on top of the art), Redeem
	Canvas.capped(s, "code-plank", 193, 750, 1279, 101)
	Canvas.fitOpaque(s, "rw-ticket", 316, 800, 104, 74)
	Canvas.capped(s, "code-field", 382, 771, 697, 58)
	local _, field = Canvas.group(s, 382, 771, 697, 58)
	local box = Instance.new("TextBox")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundTransparency = 1
	box.Text = ""
	box.PlaceholderText = "ENTER A CODE"
	box.PlaceholderColor3 = Color3.fromHex("a39584")
	box.Font = Enum.Font.FredokaOne
	box.TextSize = 36 -- the mock's 30 em, ×1.21 like Canvas.text
	box.TextColor3 = Color3.fromHex(INK)
	box.ClearTextOnFocus = false
	box.Parent = field
	Canvas.opaque(s, "btn-redeem", 1095, 762, 300, 76)
	Canvas.pill(
		s,
		"rw-check",
		36 * Canvas.aspect("rw-check"),
		36,
		"Redeem",
		34,
		"1f4a10",
		1245,
		800,
		12
	)
	Canvas.button(s, 1095, 762, 300, 76, function()
		if box.Text ~= "" then
			Actions.send(Remotes.RedeemCode, box.Text)
			box.Text = ""
		end
	end)

	-- the parts that follow the profile (after the TextBox, so its text survives a redraw)
	local dyn, dynFrame = Canvas.group(s, 0, 0, 1672, 941)

	local function render(p: Profile)
		dynFrame:ClearAllChildren()
		-- steps in game order: group, discord, tiktok
		local steps = { p.social.group, p.social.discord, p.social.tiktok }
		local done = 0
		for _, d in steps do
			if d then
				done += 1
			end
		end
		if p.social.chest then
			Canvas.text(dyn, "Opened!", 588, 193, 26, WHITE, NAVY, 0, "left")
			Canvas.text(
				dyn,
				"Thanks for being part of the crew!",
				588,
				232,
				29,
				GOLD,
				NAVY,
				640,
				"left"
			)
		else
			Canvas.text(dyn, "Do all 3 to open it:", 588, 193, 26, WHITE, NAVY, 0, "left")
			local jw = 34 * Canvas.aspect("rw-jig")
			local px = 588
			Canvas.fitOpaque(dyn, "rw-jig", px + jw / 2, 232, jw, 34)
			px += jw + 8
			Canvas.text(dyn, "Glow Jig ×10", px, 232, 29, GOLD, NAVY, 0, "left")
			px += Canvas.textW("Glow Jig ×10", 29) + 12
			Canvas.text(dyn, "and", px, 232, 23, WHITE, NAVY, 0, "left")
			px += Canvas.textW("and", 23) + 12
			Canvas.fitOpaque(dyn, "rw-coin", px + 15, 232, 30, 30)
			px += 38
			Canvas.text(dyn, "10M coins", px, 232, 29, GOLD, NAVY, 0, "left")
		end
		-- node centres measured on rope-track (882 wide: 60.5, 438.5, 819.5); the done node covers the empty one
		local fr = { 0.0686, 0.4972, 0.9291 }
		for i, d in steps do
			if d then
				Canvas.fitOpaque(dyn, "node-done", trX + trW * fr[i], 281, trH * 1.02, trH * 1.02)
			end
		end
		Canvas.text(dyn, `{done} / 3`, 1330, 288, 26, WHITE)

		-- card buttons: Favorite | Claim / Soon / Claimed | Enter code / Claimed | Enter code / Claimed
		for c = 1, #CARDS do
			local cx0, cy0 = 193 + (c - 1) * 323, 336
			local style, label, icon = "teal", "Enter code", "rw-code"
			local act: (() -> ())? = function()
				box:CaptureFocus()
			end
			if c == 1 then
				label, icon = "Favorite", "rw-star"
				act = function()
					pcall(function()
						AvatarEditorService:PromptSetFavorite(
							game.PlaceId,
							Enum.AvatarItemType.Asset,
							true
						)
					end)
				end
			elseif steps[c - 1] then
				style, label, icon, act = "lime", "Claimed", "rw-check", nil
			elseif c == 2 then
				if Config.GROUP_ID == 0 then
					style, label, icon, act = "grey", "Soon", "rw-lock", nil
				else
					label, icon = "Claim", "rw-gift"
					act = function()
						Actions.send(Remotes.ClaimSocial, "group")
					end
				end
			end
			Canvas.opaque(dyn, `btn-pill-{style}`, cx0 + 22, cy0 + 305, 266, 74)
			Canvas.pill(
				dyn,
				icon,
				32 * Canvas.aspect(icon),
				32,
				label,
				29,
				CHIP[style],
				cx0 + 155,
				cy0 + 340,
				10
			)
			if act then
				Canvas.button(dyn, cx0 + 22, cy0 + 305, 266, 74, act)
			end
		end
	end

	return { render = render }
end

return Screen
