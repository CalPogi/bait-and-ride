-- Writes the pack boards as JSON for render.py: lune run tools/looks/dump.luau
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local offline = require("../studio-tests/offline")
local Looks = offline.load({ Vector3 = roblox.Vector3, CFrame = roblox.CFrame })("client/Ride/Looks")
local out = {}
for _, id in { "", "ride-clownfish-board", "ride-kraken-board" } do
	local list = {}
	for _, q in Looks.board(id) do
		table.insert(list, { q.size.X, q.size.Y, q.size.Z, q.color, { q.at:GetComponents() } })
	end
	table.insert(out, list)
end
local rods = {}
for _, id in { "", "rodskin-clownfish", "rodskin-kraken" } do
	local look = Looks.rod(id)
	local list = {}
	for i = 1, 9 do
		table.insert(list, look.piece(i, 9))
	end
	table.insert(rods, { list, look.reel })
end
print(serde.encode("json", { boards = out, rods = rods }))
