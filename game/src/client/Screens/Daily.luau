--!strict
-- Daily (board 4.12): login streak, three daily bounties and the bounty chest.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-daily.ps1, in board px. The art is drawn
-- once; the streak cards, bounty rows, chest button and medal number are redrawn from the profile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local DailyData = require(ReplicatedStorage.Shared.Data.Daily)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Daily"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local BROWN = "3e2818"
local CREAM = "fff1d0"
local CARD = { "grey", "green", "blue", "purple", "purple", "pink" }
local TAG: { [string]: string } = { easy = "1f5a12", medium = "0e3a73", hard = "6a1010" }
local SIGN_Y = 431

local function nextDay(p: Profile): (number, boolean)
	local today = DailyData.today()
	local d = p.daily
	if d.lastDay == today then
		return d.streak, true
	elseif d.lastDay == today - 1 then
		return (d.streak % #DailyData.STREAK) + 1, false
	end
	return 1, false
end

local function clock(seconds: number): string
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	return `{h} h {m} m`
end

-- "Bread Dough ×10" -> two lines, "500K" -> one (the mock's reward labels).
local function rewardLines(label: string): { string }
	local head, tail = label:match("^(.+) (%d+ min)$")
	if not head then
		head, tail = label:match("^(.+) (%S+)$")
	end
	return if head and tail then { head, tail } else { label }
end

-- RewardLabel: short amounts are big cream outlined numbers, words are two dark lines.
local function rewardLabel(
	s: Surface,
	label: string,
	cx: number,
	cy: number,
	big: number,
	small: number,
	maxW: number
)
	local lines = rewardLines(label)
	if #lines == 1 then
		Canvas.text(s, lines[1], cx, cy, big, CREAM, BROWN, maxW)
	else
		Canvas.text(s, lines[1], cx, cy - small * 0.6, small, INK, nil, maxW)
		Canvas.text(s, lines[2], cx, cy + small * 0.62, small * 1.15, INK, nil, maxW)
	end
end

-- Sign plank with its icon and title.
local function sign(s: Surface, t: string, icon: string, x: number, w: number)
	Canvas.capped(s, "sign-plank", x, SIGN_Y - 30, w, 60)
	Canvas.fitOpaque(s, icon, x + 38, SIGN_Y, 52, 52)
	Canvas.text(s, t, x + 72, SIGN_Y - 1, 34, WHITE, BROWN, w - 98, "left")
end

-- Teal timer pill: the art once, the clock + text redrawn by the returned function.
local function timerPill(s: Surface, x: number, y: number, w: number, icon: number): (string) -> ()
	Canvas.capped(s, "pill-timer", x, y, w, 38)
	local g, f = Canvas.group(s, x, y, w, 38)
	return function(t: string)
		f:ClearAllChildren()
		Canvas.pill(g, "ui-clock", icon, icon, t, 19, "0b3d40", x + w / 2, y + 19, 6)
	end
end

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)

	-- panel, title, close
	Canvas.opaque(s, "shop-panel", 118, 95, 1432, 818)
	Canvas.img(s, "title-sign", 834 - 254.5, 3, 509, 170)
	Canvas.pill(s, "bw-ico-daily", 90, 82, "Daily", 66, BROWN, 834, 96, 14)
	Canvas.img(s, "title-wave", 834 + (90 + 14) / 2 - 80, 126, 160, 24) -- under the text's centre
	Canvas.fit(s, "close-button", 1494, 128, 128, 128)
	Canvas.button(s, 1430, 64, 128, 128, ctx.close)

	-- streak: medal column, six day cards with arrows, Day 7 card
	Canvas.opaque(s, "streak-medal", 193, 160, 190, 184)
	local medalNum = Canvas.text(s, "1", 288, 233, 74, "ffd84a", "5a3510")
	Canvas.text(s, "Days in a row", 288, 308, 23, WHITE, "7a1410", 160)
	local setMedal = timerPill(s, 193, 352, 190, 26)
	for d = 1, 6 do
		local cx0, cy0 = 395 + (d - 1) * 142.4, 181
		Canvas.opaque(s, `day-card-{CARD[d]}`, cx0, cy0, 133, 208)
		Canvas.fitOpaque(s, "arrow-next", cx0 + 137.7, cy0 + 110, 14, 22)
	end
	Canvas.opaque(s, "day-card-day7", 1252, 170, 220, 228)

	-- bounties board
	Canvas.opaque(s, "board-bounties", 193, 412, 760, 439)
	sign(s, "Daily Bounties", "bw-ico-bounties", 284, 336)
	local setNew = timerPill(s, 632, SIGN_Y - 19, 220, 25)

	-- chest board: picture, done plank, the three loot tiles
	Canvas.opaque(s, "board-chest", 962, 412, 510, 439)
	sign(s, "Bounty Chest", "treasure-chest", 1047, 340)
	local ccx = 1216.5
	Canvas.fitOpaque(s, "bounty-chest-pic", ccx, 526, 280, 106)
	Canvas.opaque(s, "done-plank", ccx - 145, 587, 290, 46)
	for c, r in DailyData.CHEST do
		local tx = 1014 + (c - 1) * 139
		local mx = tx + 127 / 2
		local one = #rewardLines(r.label) == 1
		Canvas.opaque(s, "reward-tile", tx, 645, 127, 88)
		Canvas.fitOpaque(
			s,
			r.icon,
			mx,
			if one then 675 else 671,
			if one then 86 else 82,
			if one then 48 else 40
		)
		rewardLabel(s, r.label, mx, if one then 715 else 710, 26, 16, 114)
	end

	-- everything that follows the profile goes in one group, redrawn by render
	local dyn, dynFrame = Canvas.group(s, 0, 0, 1672, 941)
	local claimed = false
	local shown = ""

	local function tick()
		local clk = clock(DailyData.secondsToRollover())
		local key = clk .. tostring(claimed)
		if key == shown then
			return
		end
		shown = key
		setMedal(if claimed then `Next in {clk}` else "Ready!")
		setNew(`New in {clk}`)
	end

	local function claimDay()
		Actions.send(Remotes.ClaimDaily)
	end

	local function render(p: Profile)
		dynFrame:ClearAllChildren()
		local day, got1 = nextDay(p)
		claimed = got1
		Canvas.setText(medalNum, tostring(if claimed then p.daily.streak else math.max(day - 1, 0)))

		-- Day 1..6 cards: claimed (green chip + check), today (Claim chip + ring) or locked
		for d = 1, 6 do
			local reward = DailyData.STREAK[d]
			local cx0, cy0 = 395 + (d - 1) * 142.4, 181
			local mx = cx0 + 66.5
			local isToday = d == day and not claimed
			local live = isToday or d < day or (d == day and claimed)
			if isToday then
				Canvas.opaque(dyn, "select-ring", cx0 - 3, cy0 - 3, 139, 214)
			end
			Canvas.text(dyn, `Day {d}`, mx, cy0 + 21, 25, WHITE, "3e3430", 116)
			Canvas.fitOpaque(dyn, reward.icon, mx, cy0 + 97, 98, 74)
			if live then
				rewardLabel(dyn, reward.label, mx, cy0 + 151, 30, 20, 116)
				Canvas.capped(
					dyn,
					if isToday then "btn-pill-teal" else "chip-claimed",
					cx0 + 8,
					cy0 + 170,
					117,
					32
				)
				Canvas.text(
					dyn,
					if isToday then "Claim" else "Claimed",
					mx,
					cy0 + 186,
					20,
					WHITE,
					if isToday then "0b4a52" else "1f5a12"
				)
				if not isToday then
					Canvas.fitOpaque(dyn, "check", cx0 + 111, cy0 + 52, 44, 40)
				end
			else
				rewardLabel(dyn, reward.label, mx, cy0 + 161, 30, 22, 122)
			end
			if isToday then
				Canvas.button(dyn, cx0, cy0, 133, 208, claimDay)
			end
		end

		-- Day 7: the icon rides higher to make room for the chip once it is claimable or claimed
		local r7 = DailyData.STREAK[7]
		local today7 = day == 7 and not claimed
		local live7 = today7 or (day == 7 and claimed)
		if today7 then
			Canvas.opaque(dyn, "select-ring", 1248, 166, 228, 236)
		end
		Canvas.text(dyn, "Day 7", 1362, 197, 31, WHITE, "5a3510")
		Canvas.fitOpaque(
			dyn,
			r7.icon,
			1362,
			if live7 then 276 else 290,
			176,
			if live7 then 96 else 112
		)
		Canvas.text(
			dyn,
			r7.label,
			1362,
			if live7 then 344 else 367,
			if live7 then 23 else 25,
			WHITE,
			"6a3d00",
			186
		)
		if live7 then
			Canvas.capped(
				dyn,
				if today7 then "btn-pill-teal" else "chip-claimed",
				1292,
				358,
				140,
				32
			)
			Canvas.text(
				dyn,
				if today7 then "Claim" else "Claimed",
				1362,
				374,
				20,
				WHITE,
				if today7 then "0b4a52" else "1f5a12"
			)
			if not today7 then
				Canvas.fitOpaque(dyn, "check", 1448, 232, 44, 40)
			else
				Canvas.button(dyn, 1252, 170, 220, 228, claimDay)
			end
		end

		-- bounty rows: x 246..900, 12 apart
		local list = p.bounties.list
		local claimedCount = 0
		local rx = 232 + 14
		local rw = 914 - 14 - rx
		local rh = (799 - 473 - 2 * 12) / 3
		for i, b in list do
			if b.claimed then
				claimedCount += 1
			end
			local ready = b.progress >= b.target and not b.claimed
			local y = 473 + (i - 1) * (rh + 12)
			local key = string.lower(b.difficulty)
			Canvas.opaque(dyn, "bounty-row", rx, y, rw, rh)
			-- left column: tag on top, picture under it
			local tw = if key == "medium" then 100 else 88
			Canvas.opaque(dyn, `tag-{key}`, rx + 12, y + 8, tw, 28)
			Canvas.text(
				dyn,
				string.upper(b.difficulty),
				rx + 12 + tw / 2,
				y + 22,
				17,
				WHITE,
				TAG[key] or "6a1010"
			)
			Canvas.fitOpaque(dyn, b.icon, rx + 90, y + 64, 130, 58)
			-- middle column: title lines + 8 + bar, centred as one block
			local tx = rx + 170
			local lines = Canvas.wrap(b.title, 22, 226)
			local ty = y + (rh - (#lines * 24 + 8 + 24)) / 2
			for li, line in lines do
				Canvas.text(dyn, line, tx, ty + 11 + (li - 1) * 24, 22, INK, nil, 0, "left")
			end
			local by = ty + #lines * 24 + 8
			local got = math.min(b.progress, b.target)
			Canvas.capped(dyn, "bar-dark", tx, by, 286, 24)
			if got > 0 then
				Canvas.capped(dyn, "bar-green", tx, by, math.max(40, 286 * got / b.target), 24)
			end
			Canvas.text(dyn, `{got} / {b.target}`, tx + 143, by + 12, 20, WHITE, "2a2a2a")
			-- reward box: icon + label centred as one block (claimable / claimed swap the label for a chip)
			local mx = rx + rw * 0.8725
			if ready or b.claimed then
				Canvas.fitOpaque(dyn, b.reward.icon, mx, y + 30, 72, 38)
				Canvas.capped(
					dyn,
					if ready then "btn-pill-teal" else "chip-claimed",
					mx - 60,
					y + 53,
					120,
					30
				)
				Canvas.text(
					dyn,
					if ready then "Claim" else "Claimed",
					mx,
					y + 68,
					20,
					WHITE,
					if ready then "0b4a52" else "1f5a12"
				)
				if ready then
					Canvas.button(dyn, mx - 64, y + 8, 128, rh - 16, function()
						Actions.send(Remotes.ClaimBounty, i)
					end)
				end
			elseif #rewardLines(b.reward.label) == 1 then
				Canvas.fitOpaque(dyn, b.reward.icon, mx, y + 36, 86, 48)
				rewardLabel(dyn, b.reward.label, mx, y + 77, 27, 17, 128)
			else
				Canvas.fitOpaque(dyn, b.reward.icon, mx, y + 28, 80, 40)
				rewardLabel(dyn, b.reward.label, mx, y + 71, 27, 17, 128)
			end
		end

		-- bounty chest: count and the Open button (locked / open / opened)
		Canvas.text(dyn, `{claimedCount} / {#list} done`, ccx, 610, 28, CREAM, BROWN)
		if p.bounties.chest then
			Canvas.opaque(dyn, "btn-pill-lime", ccx - 145, 745, 290, 54)
			Canvas.pill(
				dyn,
				"rw-check",
				34 * Canvas.aspect("rw-check"),
				34,
				"Opened",
				32,
				"2f5a12",
				ccx,
				772,
				12
			)
		elseif claimedCount == #list and #list > 0 then
			Canvas.opaque(dyn, "btn-orange", ccx - 145, 745, 290, 54)
			Canvas.pill(
				dyn,
				"rw-gift",
				38 * Canvas.aspect("rw-gift"),
				38,
				"Open",
				32,
				"5a3510",
				ccx,
				772,
				12
			)
			Canvas.button(dyn, ccx - 145, 745, 290, 54, function()
				Actions.send(Remotes.ClaimBountyChest)
			end)
		else
			Canvas.opaque(dyn, "btn-grey", ccx - 145, 745, 290, 54)
			Canvas.pill(dyn, "bw-ico-lock", 30, 38, "Open", 32, "2e2e2e", ccx, 772, 12)
		end
		shown = ""
		tick()
	end

	return { render = render, tick = tick }
end

return Screen
