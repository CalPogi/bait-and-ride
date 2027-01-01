-- Reports the current profile as the client sees it.
local R = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 10)
local profile, notices = nil, {}
local c1 = R.Profile.OnClientEvent:Connect(function(p)
	profile = p
end)
local c2 = R.Notice.OnClientEvent:Connect(function(t)
	table.insert(notices, t)
end)
R.CollectTank:FireServer() -- triggers a fresh snapshot
local t0 = os.clock()
while not profile and os.clock() - t0 < 8 do
	task.wait(0.1)
end
c1:Disconnect()
c2:Disconnect()
if not profile then
	return "no profile after 8s"
end
local species = 0
for _ in profile.index do
	species += 1
end
local rods = {}
for id in profile.ownedRods do
	table.insert(rods, id)
end
return ("coins=%d bag=%d tank=%d species=%d bestCast=%d rods=%s bait=%s nextUid=%d%s"):format(
	profile.coins,
	#profile.bag,
	#profile.tank,
	species,
	profile.bestCastM,
	table.concat(rods, ","),
	profile.baitId,
	profile.nextUid,
	if #notices > 0 then " notices: " .. table.concat(notices, " | ") else ""
)
