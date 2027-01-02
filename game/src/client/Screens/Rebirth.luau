--!strict
-- Rebirth (design board 15.13): two rewards, three things needed, a coin bar and one button. The button asks
-- a second time, because a rebirth takes the coins and gear away. Pieces: Ui/Glossy, in picture px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Rebirth"
Screen.canvas = true

local WHITE, INK = "ffffff", Glossy.INK
local ASK_TIME = 6 -- seconds the button waits for the second tap

local PLACE = { -- read off the approved picture, like all numbers here
	box = { 185, 129, 1235, 699 },
	head = 236,
	icon = { 336, 182, 194 },
	title = { 470, 187, 84 },
	cross = { 1256, 137, 115, 103 },
}

-- at: the middle of the picture, its size, the middle of the words
local function reward(
	s: Surface,
	x: number,
	w: number,
	kind: string,
	icon: string,
	big: string,
	what: string,
	at: { number }
)
	local inside = Glossy.card(s, "reward-" .. kind, x, 265, w, 185, kind, 0.25, 0.5)
	local line = Glossy.line[kind]
	Canvas.fit(inside, icon, at[1], 359, at[2], 168)
	Canvas.text(s, big, at[3], 333, 124, WHITE, line, 290)
	Canvas.text(s, what, at[3], 417, 44, WHITE, line, 320)
end

local function need(s: Surface, x: number, icon: string, label: string, done: boolean, size: number)
	Glossy.slab(s, "day", x, 469, 363, 145, Glossy.paint.blue, 22, 5)
	Canvas.fit(s, icon, x + 86, 541, 146, 122)
	Canvas.text(s, label, x + 252, if size > 50 then 541 else 560, size, WHITE, INK, 204)
	Glossy.mark(s, x + 329, 500, done)
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	Glossy.window(s, Glossy.paint.pink, "bw-ico-rebirth", "Rebirth", ctx.close, PLACE)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)

	local askUntil = 0
	local latest: Profile
	local render: (Profile) -> ()
	local function press()
		if os.clock() < askUntil then
			askUntil = 0
			Actions.send(Remotes.Rebirth)
			return
		end
		askUntil = os.clock() + ASK_TIME
		render(latest)
		task.delay(ASK_TIME, function()
			if host.Parent and askUntil > 0 and os.clock() >= askUntil then
				askUntil = 0
				render(latest)
			end
		end)
	end

	render = function(p: Profile)
		latest = p
		host:ClearAllChildren()
		local hs = Canvas.on(host)
		local cost, species = Rebirth.cost(p.rebirths), Rebirth.species(p.rebirths)
		local rod = Gear.rodById[Rebirth.REQUIRED_ROD]
		local coinsOk = p.coins >= cost
		local rodOk = p.ownedRods[rod.id] == true
		local speciesOk = Economy.speciesCaught(p) >= species
		local ready = coinsOk and rodOk and speciesOk
		local asking = ready and os.clock() < askUntil

		local more = `x{Rebirth.coinMult(p.rebirths + 1)}`
		reward(hs, 236, 556, "yellow", "coins", more, "Coins", { 373, 200, 634 })
		local pearls = `+{Rebirth.PEARLS_PER_REBIRTH}`
		reward(hs, 813, 560, "pink", "pearl", pearls, "Pearls", { 963, 190, 1203 })
		need(hs, 236, "bw-ico-coin", Format.short(cost), coinsOk, 58)
		need(hs, 622, rod.id, rod.name, rodOk, 34)
		need(hs, 1008, "bw-ico-index", `{species} fish`, speciesOk, 36)

		if asking then
			local bag = if #p.bag > 0 then ` and {#p.bag} Bag fish` else ""
			local lose = `You lose your coins, rods, boards, bait{bag}`
			Canvas.text(hs, lose, 804, 656, 38, "ffe14d", INK, 1120)
		else
			local have = `{Format.short(math.min(p.coins, cost))} / {Format.short(cost)}`
			Glossy.bar(hs, 273, 630, 1062, 53, p.coins / cost, have)
		end
		if ready then
			local label = if asking then "Tap again" else "Rebirth"
			Glossy.button(hs, 374, 699, 857, 107, "green", label, press, nil, 78)
		else
			Glossy.button(hs, 374, 699, 857, 107, "grey", "")
			local lock = Canvas.fit(hs, "bw-ico-lock", 641, 751, 82, 86)
			lock.ImageColor3 = Color3.fromHex("d4cfdc")
			Canvas.text(hs, "Rebirth", 862, 751, 78, "d9d4de", "54505e")
		end
	end

	return { render = render }
end

return Screen
