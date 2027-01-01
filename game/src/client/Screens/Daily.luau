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
local X, Y = 404, 232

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
		local x = X + 10 + ((d - 1) % 3) * 214
		local y = Y + ((d - 1) // 3) * 284
		local now = d == day and not taken
		local done = d < day or (d == day and taken)
		Glossy.slab(s, "day", x, y, 200, 270, Glossy.paint[if now then "sky" else "blue"], 22, 6)
		Canvas.text(s, `Day {d}`, x + 100, y + 34, 42, WHITE, INK, 180)
		Canvas.fit(s, reward.icon, x + 100, y + 130, 160, 124)
		if done then
			Canvas.fit(s, "check", x + 100, y + 134, 124, 110)
		end
		if now then
			Glossy.button(s, x + 12, y + 198, 176, 58, "yellow", "Claim", claim)
		else
			Canvas.text(s, short(reward), x + 100, y + 230, 38, WHITE, INK, 184)
		end
	end
	local reward = DailyData.STREAK[7]
	local now, done = day == 7 and not taken, day == 7 and taken
	local inside = Glossy.card(s, "day-7", X + 658, Y, 322, 554, "orange", 0.5, 0.42)
	local cx = X + 819
	Canvas.text(s, "Day 7", cx, Y + 46, 56, WHITE, INK, 300)
	Canvas.fit(inside, reward.icon, cx, Y + 234, 300, 280)
	if done then
		Canvas.fit(s, "check", cx, Y + 234, 170, 150)
	end
	Canvas.text(s, short(reward), cx, Y + 412, 44, WHITE, INK, 300)
	if now then
		Glossy.button(s, X + 690, Y + 452, 258, 80, "green", "Claim", claim)
	else
		local fish = if reward.id then Fish.byId[reward.id] else nil
		if fish then
			Canvas.text(s, fish.rarity, cx, Y + 478, 42, GOLD, "8a3505", 280)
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
		local y = Y + (i - 1) * 142
		local got = math.min(b.progress, b.target)
		Glossy.slab(s, "row", X + 10, y, 970, 130, Glossy.paint.blue, 22, 5)
		Canvas.fit(s, b.icon, X + 96, y + 62, 146, 106)
		Canvas.text(s, b.title, X + 184, y + 36, 38, WHITE, INK, 560, "left")
		Glossy.chip(s, X + 184, y + 90, 36, LEVEL[b.difficulty] or "2b7fe0", b.difficulty)
		Glossy.bar(s, X + 330, y + 72, 400, 36, got / b.target, `{got} / {b.target}`)
		local cx = X + 866
		if b.claimed then
			Canvas.fit(s, "check", cx, y + 62, 100, 90)
		elseif got >= b.target then
			Glossy.button(s, X + 772, y + 20, 190, 86, "green", "Claim", function()
				Actions.send(Remotes.ClaimBounty, i)
			end)
		else
			Canvas.fit(s, b.reward.icon, cx, y + 44, 120, 76)
			Canvas.text(s, short(b.reward), cx, y + 100, 32, WHITE, INK, 180)
		end
	end

	-- the chest for doing all of them, with what is in it
	local y = Y + 428
	local inside = Glossy.card(s, "chest", X + 10, y, 970, 126, "orange", 0.1, 0.5)
	Canvas.fit(inside, "treasure-chest", X + 96, y + 60, 150, 112)
	for c, reward in DailyData.CHEST do
		local cx = X + 262 + (c - 1) * 160
		Canvas.fit(s, reward.icon, cx, y + 44, 110, 76)
		Canvas.text(s, short(reward), cx, y + 98, 34, WHITE, INK, 150)
	end
	local all = finished == #list and #list > 0
	if p.bounties.chest then
		Glossy.button(s, X + 716, y + 18, 246, 84, "grey", "Opened")
	elseif all then
		Glossy.button(s, X + 716, y + 18, 246, 84, "green", "Open", function()
			Actions.send(Remotes.ClaimBountyChest)
		end)
	else
		Glossy.button(
			s,
			X + 716,
			y + 18,
			246,
			84,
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

	Glossy.window(s, Glossy.paint.red, "bw-ico-daily", "Daily", ctx.close)
	local timer = Glossy.timer(s, "dark", "0:00:00")
	local _, host = Canvas.group(s, 0, 0, 1600, 900)
	local fill: () -> ()
	local tabs = Glossy.tabs(s, 208, Y, function(i)
		tab = TABS[i][1]
		fill()
	end)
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
		local text =
			string.format("New in %d:%02d:%02d", left // 3600, left % 3600 // 60, left % 60)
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
