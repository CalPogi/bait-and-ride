--!strict
-- Rebirth (board 4.7): portal with requirements and the Rebirth button, what you gain, what you keep
-- and lose, and the rebirth road of tank unlocks.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-rebirth.ps1, in board px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Tanks = require(ReplicatedStorage.Shared.Data.Tanks)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Rebirth"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local BROWN = "3e2818"
local PLUM = "2a1450"
local TIMES = "\u{D7}"
local ASK_TIME = 6 -- seconds the button waits for the second tap

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local phone = Canvas.isPhone()
	local small = if phone then 28 else 21 -- the page's smallest text

	-- panel, title, close (same bounds as the other pages)
	Canvas.opaque(s, "shop-panel", 118, 95, 1432, 818)
	Canvas.titleSign(s, "rb-shell", "Rebirth", 834)
	Canvas.fit(s, "close-button", 1494, 128, 128, 128)
	Canvas.button(s, 1430, 64, 128, 128, ctx.close)

	-- left: purple board 420x689
	local lx = 403
	Canvas.opaque(s, "rebirth-panel", 193, 162, 420, 689)
	Canvas.iconH(s, "rb-swirl", lx, 358, 172, 380)

	-- right: band headers are the long plank; its raised sign spans 230..1224 of 1511, so text centres at x 1033
	local function band(y: number, t: string)
		Canvas.opaque(s, "band-plank", 627, y, 845, 61)
		Canvas.text(s, t, 1033, y + 30, 33, WHITE, BROWN, 520)
	end
	band(162, "You gain (forever):")

	-- keep / resets boxes 416x186, 12 apart
	local function iconBox(bx: number, t: string, items: { { string } })
		Canvas.opaque(s, "keep-box", bx, 443, 416.5, 186)
		Canvas.text(s, t, bx + 208, 470, 34, WHITE, "0b4a52", 300)
		for c, it in items do
			local cx = bx + 18 + 95.1 * (c - 0.5)
			if phone then -- a name of two words takes two lines, so it stays large enough to read
				Canvas.iconH(s, it[1], cx, 524, 54, 90)
				local lines = Canvas.wrap(it[2], 26, 88)
				for i, line in lines do
					local y = 583 + (i - (#lines + 1) / 2) * 28
					Canvas.text(s, line, cx, y, 26, INK, nil, 92)
				end
			else
				Canvas.iconH(s, it[1], cx, 543, 72, 90)
				Canvas.text(s, it[2], cx, 599, 21, INK, nil, 92)
			end
		end
	end
	iconBox(627, "YOU KEEP", {
		{ "rb-fish", "Tank Fish" },
		{ "rb-book", "Index" },
		{ "rb-ticket", "Passes" },
		{ "pearl", "Pearls" },
	})
	iconBox(1055.5, "RESETS", {
		{ "rb-coin-stack", "Coins" },
		{ "rb-rod", "Rods" },
		{ "rb-jetski", "Rides" },
		{ "rb-shrimp", "Bait & Bag" },
	})
	band(641, "Rebirth Road")

	-- road: cells across 714..851. Rope at the node line, nodes 56 at y 718..774, tags 124x58 at 784..842.
	local slots = {}
	for _, tank in Tanks.sizes do
		if tank.rebirth > 0 then
			table.insert(slots, tank)
		end
	end
	local cw, ny = 845 / #slots, 746
	local c0, c5 = 627 + cw / 2, 627 + cw * (#slots - 0.5)
	local rs = Canvas.group(s, c0, ny - 8, c5 - c0, 16, { ClipsDescendants = true })
	local rw = 12 * Canvas.aspect("road-rope")
	local rx = c0
	while rx < c5 do
		Canvas.opaque(rs, "road-rope", rx, ny - 6, rw, 12)
		rx += rw - 2
	end

	-- everything that follows the player's data is redrawn here on top
	local ds, dframe = Canvas.group(s, 0, 0, 1672, 941)

	local askUntil = 0 -- one tap can't undo hours of play: the button asks once more
	local latest: Profile
	local render: (Profile) -> ()

	render = function(p: Profile)
		latest = p
		dframe:ClearAllChildren()
		ds.z = 0
		local nextRb = p.rebirths + 1
		local cost, needed = Rebirth.cost(p.rebirths), Rebirth.species(p.rebirths)
		local coinsOk = p.coins >= cost
		local rod = Gear.rodById[Rebirth.REQUIRED_ROD]
		local rodOk = p.ownedRods[Rebirth.REQUIRED_ROD] == true
		local species = Economy.speciesCaught(p)
		local speciesOk = species >= needed
		local ready = coinsOk and rodOk and speciesOk
		local asking = ready and os.clock() < askUntil

		Canvas.text(ds, `Rebirth {nextRb}`, lx, 208, 52, WHITE, PLUM, 360)
		Canvas.text(ds, `You are Rebirth {p.rebirths} now.`, lx, 252, 26, WHITE, PLUM, 370)

		-- requirement rows 380x73, 10 apart: icon | name over bar | value pill
		local reqs = {
			{
				"rb-coin",
				`{Format.short(cost)} coins`,
				p.coins / cost,
				coinsOk,
				Format.short(p.coins),
			},
			{ "rb-trident", "Own the " .. rod.name, if rodOk then 1 else 0, rodOk, "No" },
			{
				"rb-fish-blue",
				`Index {needed} species`,
				species / needed,
				speciesOk,
				`{species}/{needed}`,
			},
		}
		local qs = Canvas.rowSize({ reqs[1][2], reqs[2][2], reqs[3][2] }, 23, 196)
		for r, q in reqs do
			local ry = 450 + (r - 1) * 83
			local rc = ry + 36.5
			local frac = math.clamp(q[3], 0, 1)
			Canvas.capped(ds, "req-row", 213, ry, 380, 73)
			Canvas.iconH(ds, q[1], 248, rc, 58, 56)
			Canvas.text(ds, q[2], 284, ry + 24, qs, INK, nil, 0, "left")
			Canvas.capped(ds, "bar-grey", 284, ry + 44, 192, 14)
			if frac > 0 then
				local fs =
					Canvas.group(ds, 284, ry + 40, 192 * frac, 22, { ClipsDescendants = true })
				Canvas.capped(fs, "bar-green", 284, ry + 44, 192, 14)
			end
			if q[4] then
				Canvas.capped(ds, "pill-green", 489, rc - 18, 92, 36)
				Canvas.fit(ds, "check", 535, rc, 28, 28)
			else
				Canvas.capped(ds, "pill-tan", 489, rc - 18, 92, 36)
				Canvas.text(ds, q[5], 535, rc, small, WHITE, BROWN, 84)
			end
		end

		-- the Rebirth button: lime when ready, grey with a lock until then
		if ready then
			Canvas.capped(ds, "btn-pill-lime", 213, 701, 380, 78)
			Canvas.pill(
				ds,
				"rb-shell",
				40 * Canvas.aspect("rb-shell"),
				40,
				if asking then "Tap again" else "Rebirth",
				38,
				"1f5a12",
				lx,
				740,
				12
			)
			Canvas.button(ds, 213, 701, 380, 78, function()
				if asking then
					askUntil = 0
					Actions.send(Remotes.Rebirth)
					return
				end
				askUntil = os.clock() + ASK_TIME
				render(latest)
				task.delay(ASK_TIME, function()
					if dframe.Parent and askUntil > 0 and os.clock() >= askUntil then
						askUntil = 0
						render(latest)
					end
				end)
			end)
		else
			Canvas.capped(ds, "btn-pill-grey", 213, 701, 380, 78)
			Canvas.pill(
				ds,
				"rw-lock",
				40 * Canvas.aspect("rw-lock"),
				40,
				"Rebirth",
				38,
				"3a3a3a",
				lx,
				740,
				12
			)
		end
		Canvas.text(
			ds,
			if asking
				then if #p.bag > 0
					then `You lose your coins, gear and {#p.bag} Bag fish.`
					else "You lose your coins, rods, rides and bait."
				elseif ready then "Ready! Tap Rebirth to go again."
				elseif not speciesOk then `Catch {needed - species} more species to unlock.`
				elseif not rodOk then `Buy the {rod.name} to unlock.`
				else `Save up {Format.short(cost)} coins to unlock.`,
			lx,
			805,
			small,
			WHITE,
			PLUM,
			370
		)

		-- gain cards 202x196, 12 apart
		-- the tank this rebirth opens, else the next one on the road
		local unlock = slots[#slots]
		for i = #slots, 1, -1 do
			if slots[i].rebirth >= nextRb then
				unlock = slots[i]
			end
		end
		local gains = {
			{
				"teal",
				"0b4a52",
				unlock.name,
				"rb-tank",
				if unlock.rebirth == nextRb
					then "Unlocked to buy"
					elseif unlock.rebirth > nextRb then `At Rebirth {unlock.rebirth}`
					else "Already unlocked",
			},
			{
				"green",
				"1f5a12",
				`{TIMES}{Rebirth.coinMult(nextRb)} coins`,
				"rb-coins",
				`Up from {TIMES}{Rebirth.coinMult(p.rebirths)}`,
			},
			{
				"blue",
				"0e3a73",
				`+{Rebirth.PEARLS_PER_REBIRTH} pearls`,
				"pearl",
				"For spirits & draws",
			},
			{
				"purple",
				"3a1a63",
				"2nd spirit slot",
				"spirit-bubble-wisp",
				if nextRb == Spirits.SECOND_SLOT_REBIRTH
					then "Unlocked"
					elseif
						nextRb < Spirits.SECOND_SLOT_REBIRTH
					then `At Rebirth {Spirits.SECOND_SLOT_REBIRTH}`
					else "Already unlocked",
			},
		}
		local gs = Canvas.rowSize({ gains[1][3], gains[2][3], gains[3][3], gains[4][3] }, 22, 134)
		for i, q in gains do
			local gx, gy = 627 + (i - 1) * 214.25, 235
			local gc = gx + 101.1
			Canvas.opaque(ds, "gain-card-" .. q[1], gx, gy, 202.25, 196)
			Canvas.text(ds, q[3], gc, gy + 24, gs, WHITE, q[2], 0)
			Canvas.iconH(ds, q[4], gc, gy + 99, 86, 170)
			Canvas.text(ds, q[5], gc, gy + 160, small, INK, nil, 184)
		end

		-- road nodes: gold = your next unlock, lock = far away
		local names = {}
		for i, u in slots do
			names[i] = u.name
		end
		local ts = Canvas.rowSize(names, 21, 110)
		for i, u in slots do
			local done = p.rebirths >= u.rebirth
			local isNext = not done and (i == 1 or p.rebirths >= slots[i - 1].rebirth)
			local locked = u.rebirth >= 5 and not done and not isNext
			local cx = 627 + cw * (i - 0.5)
			local rim = if isNext then "6b4300" else BROWN
			Canvas.fitOpaque(
				ds,
				if isNext then "road-node-gold" else "road-node-brown",
				cx,
				ny,
				56,
				56
			)
			if locked then
				Canvas.iconH(ds, "rw-lock", cx, ny, 36, 36)
			else
				Canvas.text(ds, tostring(u.rebirth), cx, ny, 30, WHITE, rim)
			end
			Canvas.capped(
				ds,
				if isNext then "road-tag-gold" else "road-tag-brown",
				cx - 64,
				784,
				128,
				58
			)
			Canvas.text(ds, u.name, cx, 813, ts, WHITE, rim, 0)
		end
	end

	return { render = render }
end

return Screen
