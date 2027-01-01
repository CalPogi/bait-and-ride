-- Builds every board, rod skin and trail with the game's own Props on a stand-in stage:
--   lune run tools/studio-tests/looks_test.luau
local roblox = require("@lune/roblox")
local offline = require("./offline")
local moved, hidden, made = {}, {}, 0
local function thing(props)
	local t
	t = table.clone(props or {})
	t.Destroy = function() t.gone = true end
	t.Clear = function() end
	made += 1
	return t
end
local Stage = {
	eye = roblox.Vector3.new(0, 5, 10),
	folder = function() return "folder" end,
	base = function() return {} end,
	make = function(_, props) return thing(props) end,
	part = function(props) return thing(props) end,
	oval = function(size, color, props)
		local t = thing(props)
		t.Size, t.Color = size, color
		return t
	end,
	move = function(p, at) moved[p], hidden[p] = at, nil end,
	hide = function(p) hidden[p], moved[p] = true, nil end,
	scale = function() end,
	neon = function(c) return c end,
}
local time = 0
local globals: { [string]: any } = { os = { clock = function() return time end } }
for _, name in { "Vector3", "CFrame", "Color3", "ColorSequence", "NumberSequence", "NumberSequenceKeypoint", "UDim2", "Enum" } do
	globals[name] = (roblox :: any)[name]
end
local load = offline.load(globals, { ["client/Ride/Stage"] = Stage, ["client/Ui/Layers"] = {} })
local Props, Looks = load("client/Ride/Props"), load("client/Ride/Looks")
Props.build()
local CF = roblox.CFrame.new(0, 2, 0)
local function count(t) local n = 0 for _ in t do n += 1 end return n end
for _, look in { { nil, nil, nil }, { "ride-clownfish-board", "rodskin-clownfish", nil }, { "ride-kraken-board", "rodskin-kraken", "trail-ink" }, { "ride-surfboard", "nothing", "nothing" } } do
	Props.look(look[1], look[2], look[3])
	moved, hidden = {}, {}
	local drops = 0
	for _ = 1, 120 do
		time += 1 / 60
		Props.board(CF)
		drops = math.max(drops, count(moved) - #Looks.board(look[1]))
	end
	assert((drops > 3) == (look[3] == "trail-ink"), `drops: {drops}`)
	Props.board(nil)
	assert(count(moved) == 0, "all put away")
	print(look[1] or "first board", #Looks.board(look[1]), "parts,", drops, "drops of ink at most")
end
Props.rod(roblox.Vector3.zero, roblox.Vector3.yAxis, roblox.Vector3.xAxis, 0.5, 1)
print("OK")
