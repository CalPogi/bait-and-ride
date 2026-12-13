-- Plays the core loop as the client would, through the same remotes the HUD uses.
local RS = game:GetService("ReplicatedStorage")
local R = RS:WaitForChild("Remotes", 10)
local out = {}
local function log(s) table.insert(out, s) end

local profile, phase, phaseData = nil, "Idle", {}
local caught, notices, ramps = {}, {}, 0
local conns = {}
table.insert(conns, R.Profile.OnClientEvent:Connect(function(p) profile = p end))
table.insert(conns, R.FishingState.OnClientEvent:Connect(function(ph, d)
	phase, phaseData = ph, d or {}
	if ph == "Bite" then
		task.wait(0.3) -- human-ish reaction
		R.Hook:FireServer()
	end
end))
table.insert(conns, R.Caught.OnClientEvent:Connect(function(item, value, isNew, isBest)
	table.insert(caught, { item = item, value = value, isNew = isNew, isBest = isBest })
end))
table.insert(conns, R.RampCoins.OnClientEvent:Connect(function(amount, combo) ramps += 1 end))
table.insert(conns, R.Notice.OnClientEvent:Connect(function(t) table.insert(notices, t) end))

-- Ask for a fresh snapshot: any harmless request triggers one; collect 0 coins.
R.CollectTank:FireServer()
local t0 = os.clock()
while not profile and os.clock() - t0 < 5 do task.wait(0.1) end
if not profile then return "NO PROFILE received" end
log(("start: coins=%d bag=%d tank=%d rod=%s bait=%s"):format(profile.coins, #profile.bag, #profile.tank, profile.rodId, profile.baitId))

local function waitPhase(target, timeout)
	local t = os.clock()
	while phase ~= target and os.clock() - t < timeout do task.wait(0.05) end
	return phase == target
end

for cast = 1, 3 do
	local before = #caught
	R.CastStart:FireServer()
	if not waitPhase("Charging", 3) then log("cast " .. cast .. ": never Charging (phase=" .. phase .. ")") break end
	task.wait(1.45) -- ~0.9 power: inside the gold Perfect zone
	R.CastRelease:FireServer(0.91)
	if not waitPhase("Waiting", 3) then log("cast " .. cast .. ": never landed (phase=" .. phase .. ")") break end
	log(("cast %d landed %s m band=%s perfect=%s"):format(cast, tostring(phaseData.distanceM), tostring(phaseData.band), tostring(phaseData.perfect)))
	if not waitPhase("Towing", 8) then log("cast " .. cast .. ": no tow (phase=" .. phase .. ", escaped=" .. tostring(phaseData.escaped) .. ")") continue end
	local towSecs = phaseData.seconds
	-- Hit ramps during the tow, faster than allowed, to check the server's cooldown.
	local t = os.clock()
	while phase == "Towing" and os.clock() - t < 20 do
		R.RampHit:FireServer()
		task.wait(0.4)
	end
	local c = caught[#caught]
	if #caught > before then
		log(("cast %d tow %ss → caught %s %s %.2fkg mut=%s worth %d new=%s"):format(cast, tostring(towSecs), c.item.sizeId, c.item.speciesId, c.item.weightKg, tostring(c.item.mutation), c.value, tostring(c.isNew)))
	else
		log("cast " .. cast .. ": tow ended without a catch (phase=" .. phase .. ")")
	end
	task.wait(0.5)
end
task.wait(0.5)
log(("after casts: coins=%d bag=%d ramps paid=%d bestCast=%d"):format(profile.coins, #profile.bag, ramps, profile.bestCastM))

-- Place the first fish in the tank, wait, collect.
if #profile.bag > 0 then
	local uid = profile.bag[1].uid
	R.PlaceFish:FireServer(uid)
	task.wait(1)
	log(("placed: tank=%d bag=%d"):format(#profile.tank, #profile.bag))
	task.wait(3)
	local c0 = profile.coins
	R.CollectTank:FireServer()
	task.wait(1)
	log(("collect after ~3s: +%d coins"):format(profile.coins - c0))
end

-- Sell everything left in the Bag (keepBest off) and check coins go up.
local c1, b1 = profile.coins, #profile.bag
R.SellFilter:FireServer({ rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }, sizes = { "Small", "Normal", "Big", "Huge", "Colossal" }, keepBest = false })
task.wait(1)
log(("sell all: sold=%d +%d coins"):format(b1 - #profile.bag, profile.coins - c1))

-- Bad payloads must be ignored without errors.
R.SellFish:FireServer("not a table")
R.Buy:FireServer("rod", { evil = true })
R.Buy:FireServer("hack", "rod-leviathan")
R.CastRelease:FireServer(0/0)
R.PlaceFish:FireServer(string.rep("x", 5000))
task.wait(0.5)

-- Shop: buy a bait pack if affordable, equip it.
local c2 = profile.coins
R.Buy:FireServer("bait", "bait-bread", 1)
task.wait(0.6)
R.Equip:FireServer("bait", "bait-bread")
task.wait(0.6)
log(("buy Bread x10: coins %d → %d, bread=%s, equipped=%s"):format(c2, profile.coins, tostring(profile.bait["bait-bread"]), profile.baitId))

-- Rebirth must be refused (not enough coins / no Trident).
R.Rebirth:FireServer()
task.wait(0.6)
log("rebirths=" .. profile.rebirths)
log("notices: " .. table.concat(notices, " | "))

for _, c in conns do c:Disconnect() end
return table.concat(out, "\n")
