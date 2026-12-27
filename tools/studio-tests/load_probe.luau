--!strict
-- Times what a joining player waits for. Put it in StarterPlayerScripts as a LocalScript named LoadProbe
-- (Edit mode), press Play, wait a minute, read the "[LoadProbe]" lines, then remove it before saving.
-- Studio keeps downloads on disk and in memory, so compare runs that started from the same state.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")

local began = os.clock()
local OK = Enum.AssetFetchStatus.Success
local ui = script.Parent:WaitForChild("Client"):WaitForChild("Ui")
local layers = require(ui:WaitForChild("Layers")) :: any
local icons = require(ui:WaitForChild("Icons")) :: any
local gui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")

local pages, items = {}, {}
for _, l in layers do
	table.insert(if l.icon then items else pages, l.id)
end
for _, id in icons do
	table.insert(items, id)
end

local function here(ids: { string }): (number, number)
	local n = 0
	for _, id in ids do
		if ContentProvider:GetAssetFetchStatus(id) == OK then
			n += 1
		end
	end
	return n, #ids
end

-- A picture in a hidden frame is never drawn, so it never counts as loaded.
local function hidden(inst: Instance?): boolean
	while inst and inst:IsA("GuiObject") do
		if not inst.Visible then
			return true
		end
		inst = inst.Parent
	end
	return false
end

-- The pictures of the page that is open (the island picker on joining), by IsLoaded: the fetch status can
-- say Failure for a picture that is on the screen.
local function page(): (number, number)
	local n, all = 0, 0
	local screens = gui:FindFirstChild("Screens")
	local canvas = screens and screens:FindFirstChild("Canvas", true)
	for _, inst in if canvas then canvas:GetDescendants() else {} do
		if
			(inst:IsA("ImageLabel") or inst:IsA("ImageButton"))
			and inst.Image ~= ""
			and not hidden(inst)
		then
			all += 1
			n += if inst.IsLoaded then 1 else 0
		end
	end
	return n, all
end

-- Says when the first page opened and when its last picture came in.
task.spawn(function()
	local opened: number? = nil
	while os.clock() - began < 60 do
		local n, all = page()
		if all > 0 then
			local now = os.clock() - began
			opened = opened or now
			if n == all then
				print(
					string.format(
						"[LoadProbe] first page: opened %.2f s, all %d pictures in at %.2f s",
						opened :: number,
						all,
						now
					)
				)
				return
			end
		end
		task.wait()
	end
	print("[LoadProbe] first page: never complete within 60 s")
end)

local function sheets(): (number, number)
	local seen, ids = {}, {}
	local map = workspace:FindFirstChild("Map")
	for _, inst in if map then map:GetDescendants() else {} do
		if inst:IsA("MeshPart") and inst.TextureID ~= "" and not seen[inst.TextureID] then
			seen[inst.TextureID] = true
			table.insert(ids, inst.TextureID)
		end
	end
	return here(ids)
end

local function line(at: number)
	local a, b = page()
	local c, d = sheets()
	local e, f = here(pages)
	local g, h = here(items)
	print(
		string.format(
			"[LoadProbe] %5.1f s: page %d/%d, map sheets %d/%d, pages %d/%d, icons %d/%d, queue %d",
			at,
			a,
			b,
			c,
			d,
			e,
			f,
			g,
			h,
			ContentProvider.RequestQueueSize
		)
	)
end

for _, at in { 0.5, 1, 1.5, 2, 3, 4, 5, 7, 10, 15, 20, 30, 45, 60 } do
	task.wait(math.max(0, at - (os.clock() - began)))
	line(os.clock() - began)
end
