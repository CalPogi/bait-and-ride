-- Bag, tank, sell, shop, bad payloads and the rebirth guard, through the HUD's remotes.
local R = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 10)
local out, profile, notices = {}, nil, {}
local conns = {
	R.Profile.OnClientEvent:Connect(function(p)
		profile = p
	end),
	R.Notice.OnClientEvent:Connect(function(t)
		table.insert(notices, t)
	end),
}
local function log(s)
	table.insert(out, s)
end
R.CollectTank:FireServer()
local t0 = os.clock()
while not profile and os.clock() - t0 < 5 do
	task.wait(0.1)
end
if not profile then
	return "no profile"
end
log(("start: coins=%d bag=%d tank=%d/%d"):format(profile.coins, #profile.bag, #profile.tank, profile.tankSlots))

if #profile.bag > 0 then
	R.PlaceFish:FireServer(profile.bag[1].uid)
	task.wait(0.8)
	log(("placed: tank=%d bag=%d"):format(#profile.tank, #profile.bag))
	task.wait(4)
	local c0 = profile.coins
	R.CollectTank:FireServer()
	task.wait(0.8)
	log(("collected after ~5s: +%d coins (tank pays %s/s)"):format(profile.coins - c0, "?"))
	-- take it back out to sell later
	R.UnplaceFish:FireServer(profile.tank[1].uid)
	task.wait(0.8)
	log(("unplaced: tank=%d bag=%d"):format(#profile.tank, #profile.bag))
end

local c1, b1 = profile.coins, #profile.bag
R.SellFilter:FireServer({
	rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" },
	sizes = { "Small", "Normal", "Big", "Huge", "Colossal" },
	keepBest = true,
})
task.wait(0.8)
log(
	("sell all, keep bests: sold=%d +%d coins (bests kept: %d)"):format(
		b1 - #profile.bag,
		profile.coins - c1,
		#profile.bag
	)
)
c1, b1 = profile.coins, #profile.bag
if b1 > 0 then
	local uids = {}
	for _, f in profile.bag do
		table.insert(uids, f.uid)
	end
	R.SellFish:FireServer(uids)
	task.wait(0.8)
	log(("sell by id: sold=%d +%d coins"):format(b1 - #profile.bag, profile.coins - c1))
end

-- Bad payloads: must be ignored with no server errors.
R.SellFish:FireServer("not a table")
R.SellFish:FireServer({ 1, 2, 3 })
R.Buy:FireServer("rod", { evil = true })
R.Buy:FireServer("hack", "rod-leviathan")
R.Buy:FireServer("bait", "bait-bread", 1e9)
R.CastRelease:FireServer(0 / 0)
R.PlaceFish:FireServer(string.rep("x", 5000))
R.Equip:FireServer("rod", "rod-leviathan") -- not owned
task.wait(0.8)
log(("after bad payloads: coins=%d rod=%s"):format(profile.coins, profile.rodId))

local c2 = profile.coins
R.Buy:FireServer("bait", "bait-bread", 1)
task.wait(0.6)
R.Equip:FireServer("bait", "bait-bread")
task.wait(0.6)
log(
	("buy Bread x10: coins %d -> %d, bread=%s, equipped=%s"):format(
		c2,
		profile.coins,
		tostring(profile.bait["bait-bread"]),
		profile.baitId
	)
)

local c3 = profile.coins
R.Buy:FireServer("rod", "rod-driftwood")
task.wait(0.6)
log(
	("buy Driftwood (800K): coins %d -> %d, owned=%s"):format(
		c3,
		profile.coins,
		tostring(profile.ownedRods["rod-driftwood"])
	)
)

R.Rebirth:FireServer()
task.wait(0.6)
R.UpgradeTank:FireServer()
task.wait(0.6)
log(("rebirths=%d tankSlots=%d"):format(profile.rebirths, profile.tankSlots))
log("notices: " .. table.concat(notices, " | "))
for _, c in conns do
	c:Disconnect()
end
return table.concat(out, "\n")
