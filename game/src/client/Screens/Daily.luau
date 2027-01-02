--!strict
-- Daily (design board 15.12): Gifts = the seven days of the login streak, Bounties = three small jobs and the
-- chest for doing all three. Pieces: Ui/Glossy, in picture px. args.tab = "Bounties" opens that tab.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local DailyData = require(ReplicatedStorage.Shared.Data.Daily)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Daily"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local TABS = { { "Gifts", "rw-gift" }, { "Bounties", "bw-ico-bounties" } }
local LEVEL: { [string]: string } = { Easy = "3fb52a", Medium = "2b7fe0", Hard = "e0303c" }
local X, Y = 416, 275
local PLACE = { -- read off the approved picture, like all numbers of the gifts
	box = { 185, 144, 1237, 649 },
	head = 253,
	icon = { 338, 190, 190 },
	title = { 467, 205, 88 },
	cross = { 1288, 153, 99, 95 },
}

-- The day the streak stands at, and whether its gift was already taken.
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

-- "Spinner ×10" → "x10", "2× Luck 30 min" → "30 min": the picture says the rest. Fish go by their name.
local function short(reward: Types.Reward): string
	local fish = if reward.kind == "fish" and reward.id then Fish.byId[reward.id] else nil
	if fish then
		return fish.name
	end
	local label = string.gsub(reward.label, "×", "x")
	return string.match(label, "%d+ min$") or string.match(label, "x%d+$") or label
end

local function gifts(s: Surface, p: Profile)
	local day, taken = nextDay(p)
	local function claim()
		Actions.send(Remotes.ClaimDaily)
	end
	for d = 1, 6 do
		local reward = DailyData.STREAK[d]
		local x = X + ((d - 1) % 3) * 213
		local y = Y + ((d - 1) // 3) * 246
		local now = d == day and not taken
		local done = d < day or (d == day and taken)
		Glossy.slab(
			s,
			if now then "day-now" else "day",
			x,
			y,
			198,
			229,
			Glossy.paint[if now then "sky" else "blue"],
			22,
			6
		)
		Canvas.text(s, `Day {d}`, x + 99, y + 33, 36, WHITE, INK, 180)
		Canvas.fit(s, reward.icon, x + 99, y + 122, 156, 128)
		if done then
			Canvas.fit(s, "check", x + 99, y + 128, 122, 108)
		end
		if now then
			Glossy.button(s, x + 19, y + 168, 160, 52, "yellow", "Claim", claim, nil, 34)
		else
			Canvas.text(s, short(reward), x + 99, y + 204, 36, WHITE, INK, 184)
		end
	end
	local reward = DailyData.STREAK[7]
	local now, done = day == 7 and not taken, day == 7 and taken
	local inside = Glossy.card(s, "day-7", 1058, 274, 335, 482, "yellow", 0.5, 0.45)
	local cx, line = 1225, Glossy.line.yellow
	Canvas.text(s, "Day 7", cx, 322, 52, WHITE, line, 300)
	Canvas.fit(inside, reward.icon, cx, 490, 292, 240)
	if done then
		Canvas.fit(s, "check", cx, 490, 170, 150)
	end
	Canvas.text(s, short(reward), cx, 647, 40, WHITE, line, 310)
	if now then
		Glossy.button(s, 1106, 672, 238, 66, "green", "Claim", claim)
	else
		local fish = if reward.id then Fish.byId[reward.id] else nil
		if fish then
			Glossy.slab(s, "tag", 1116, 678, 216, 52, Glossy.paint.orange, 22, 4)
			Canvas.text(s, fish.rarity, cx, 703, 36, GOLD, "8a2a05", 200)
		end
	end
end

local function bounties(s: Surface, p: Profile)
	local list = p.bounties.list
	local finished = 0
	for i, b in list do
		if b.claimed then
			finished += 1
		end
		local y = Y + (i - 1) * 122
		local got = math.min(b.progress, b.target)
		Glossy.slab(s, "row", X, y, 977, 112, Glossy.paint.blue, 22, 5)
		Canvas.fit(s, b.icon, X + 90, y + 56, 140, 94)
		Canvas.text(s, b.title, X + 178, y + 32, 38, WHITE, INK, 560, "left")
		Glossy.chip(s, X + 176, y + 80, 36, LEVEL[b.difficulty] or "2b7fe0", b.difficulty)
		Glossy.bar(s, X + 326, y + 60, 410, 40, got / b.target, `{got} / {b.target}`)
		local cx = X + 868
		if b.claimed then
			Canvas.fit(s, "check", cx, y + 56, 96, 84)
		elseif got >= b.target then
			Glossy.button(s, X + 776, y + 17, 184, 76, "green", "Claim", function()
				Actions.send(Remotes.ClaimBounty, i)
			end)
		else
			Canvas.fit(s, b.reward.icon, cx, y + 38, 116, 66)
			Canvas.text(s, short(b.reward), cx, y + 86, 32, WHITE, INK, 180)
		end
	end

	-- the chest for doing all of them, with what is in it
	local y = Y + 370
	local inside = Glossy.card(s, "chest", X + 1, y, 975, 110, "orange", 0.1, 0.5)
	Canvas.fit(inside, "treasure-chest", X + 92, y + 54, 146, 98)
	for c, reward in DailyData.CHEST do
		local cx = X + 262 + (c - 1) * 160
		Canvas.fit(s, reward.icon, cx, y + 38, 106, 66)
		Canvas.text(s, short(reward), cx, y + 86, 34, WHITE, INK, 150)
	end
	local all = finished == #list and #list > 0
	if p.bounties.chest then
		Glossy.button(s, X + 724, y + 15, 236, 78, "grey", "Opened")
	elseif all then
		Glossy.button(s, X + 724, y + 15, 236, 78, "green", "Open", function()
			Actions.send(Remotes.ClaimBountyChest)
		end)
	else
		Glossy.button(
			s,
			X + 724,
			y + 15,
			236,
			78,
			"grey",
			`{finished} / {#list}`,
			nil,
			"bw-ico-lock"
		)
	end
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local tab = if ctx.args and ctx.args.tab == "Bounties" then "Bounties" else "Gifts"
	local profile: Profile? = nil

	Glossy.window(s, Glossy.paint.red, "bw-ico-daily", "Daily", ctx.close, PLACE)
	local timer = Glossy.timer(s, "dark", "0:00:00", { 1040, 171, 223, 68 }, true)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)
	local fill: () -> ()
	local tabs = Glossy.tabs(s, 211, 293, function(i)
		tab = TABS[i][1]
		fill()
	end, { 176, 160, 18 })
	fill = function()
		local p = profile
		if not p then
			return
		end
		host:ClearAllChildren()
		local hs = Canvas.on(host)
		local column = {}
		for _, t in TABS do
			table.insert(column, { icon = t[2], label = t[1], open = t[1] == tab })
		end
		tabs(column)
		if tab == "Gifts" then
			gifts(hs, p)
		else
			bounties(hs, p)
		end
	end

	local shown = ""
	local function tick()
		local left = DailyData.secondsToRollover()
		local text = string.format("%d:%02d:%02d", left // 3600, left % 3600 // 60, left % 60)
		if text ~= shown then
			shown = text
			Canvas.setText(timer, text)
		end
	end
	return {
		render = function(p: Profile)
			profile = p
			fill()
			tick()
		end,
		tick = tick,
	}
end

return Screen
