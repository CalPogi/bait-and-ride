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

local function reward(s: Surface, x: number, kind: string, icon: string, big: string, what: string)
	local inside = Glossy.card(s, "reward-" .. kind, x, 232, 570, 196, kind, 0.25, 0.5)
	Canvas.fit(inside, icon, x + 142, 328, 220, 170)
	Canvas.text(s, big, x + 400, 306, 112, WHITE, INK, 320)
	Canvas.text(s, what, x + 400, 388, 46, WHITE, INK, 320)
end

local function need(s: Surface, x: number, icon: string, label: string, done: boolean)
	Glossy.slab(s, "need", x, 444, 374, 146, Glossy.paint.blue, 22, 5)
	Canvas.fit(s, icon, x + 86, 514, 132, 116)
	Canvas.text(s, label, x + 254, 516, 46, WHITE, INK, 200)
	Glossy.mark(s, x + 346, 464, done)
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	Glossy.window(s, Glossy.paint.purple, "bw-ico-rebirth", "Rebirth", ctx.close)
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

		reward(hs, 226, "yellow", "coins", `x{Rebirth.coinMult(p.rebirths + 1)}`, "Coins")
		reward(hs, 812, "pink", "pearl", `+{Rebirth.PEARLS_PER_REBIRTH}`, "Pearls")
		need(hs, 226, "bw-ico-coin", Format.short(cost), coinsOk)
		need(hs, 617, rod.id, rod.name, rodOk)
		need(hs, 1008, "bw-ico-index", `{species} fish`, speciesOk)

		if asking then
			local bag = if #p.bag > 0 then ` and {#p.bag} Bag fish` else ""
			local lose = `You lose your coins, rods, boards, bait{bag}`
			Canvas.text(hs, lose, 804, 637, 38, "ffe14d", INK, 1120)
		else
			local have = `{Format.short(math.min(p.coins, cost))} / {Format.short(cost)}`
			Glossy.bar(hs, 262, 612, 1084, 50, p.coins / cost, have)
		end
		if ready then
			local label = if asking then "Tap again" else "Rebirth"
			Glossy.button(hs, 372, 682, 864, 112, "green", label, press)
		else
			Glossy.button(hs, 372, 682, 864, 112, "grey", "Rebirth", nil, "bw-ico-lock")
		end
	end

	return { render = render }
end

return Screen
