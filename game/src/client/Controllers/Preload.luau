--!strict
-- Downloads the game's pictures in the order a player meets them. Roblox fetches whatever is on screen by
-- itself, but from the same queue: asking for everything at once on joining made the HUD, the map and the
-- tanks wait behind hundreds of pictures of pages nobody had opened. So:
--   1. the island picker, which opens on every visit, and the HUD
--   2. the map's texture sheets, which nearly every model shares
--   3. the fish in the player's own tank
--   4. art of the pages, then the item icons, a few at a time so the queue stays short: a page opened
--      meanwhile gets its own pictures next. Not on phones and tablets: there each page gets its pictures
--      when it is opened, which keeps the memory and the download small
-- Steps 1 and 2, and the shapes of the map around the player, are what the loading screen waits for
-- (src/first/Loading): how far they are goes into the PlayerGui attribute "LoadShare", 0 to 1.
-- A picture that failed is asked for once more at the end.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TankCode = require(game:GetService("ReplicatedStorage").Shared.TankCode)
local State = require(script.Parent.Parent.State)
local Smooth = require(script.Parent.Smooth)
local Icons = require(script.Parent.Parent.Ui.Icons)
local Layers = require(script.Parent.Parent.Ui.Layers)
local FishModel = require(script.Parent.Parent.Fish.FishModel)

local BATCH = 12 -- background pictures asked for at once
local PROFILE_WAIT = 10 -- seconds for the server to send the profile, which fills in the HUD

local Preload = {}

-- What the loading screen waits for, and how much of the bar each part is.
local PARTS = { picker = 0.25, interface = 0.25, sheets = 0.15, near = 0.35 }
local NEAR = 200 -- studs around the player whose shapes come first
local share = 0

local function done(part: number)
	share = math.min(1, share + part)
	if share > 0.999 then -- the parts add up with rounding
		share = 1
	end
	(Players.LocalPlayer :: Player):WaitForChild("PlayerGui"):SetAttribute("LoadShare", share)
end

local asked: { [string]: boolean } = {}
local failed: { string } = {}

-- Asks for the pictures not asked for before, all at once. Yields until they are here or have failed.
-- They go in as ImageLabels: given text ids, PreloadAsync returns at once and calls every one a failure
-- while it is still on its way.
local function fetch(ids: { string })
	local list = {}
	for _, id in ids do
		if id ~= "" and not asked[id] then
			asked[id] = true
			local label = Instance.new("ImageLabel")
			label.Image = id
			table.insert(list, label)
		end
	end
	if #list > 0 then
		ContentProvider:PreloadAsync(list, function(id: string, status: Enum.AssetFetchStatus)
			if
				status == Enum.AssetFetchStatus.Failure
				or status == Enum.AssetFetchStatus.TimedOut
			then
				table.insert(failed, id)
			end
		end)
	end
end

local function fetchSlowly(ids: { string })
	for i = 1, #ids, BATCH do
		fetch(table.move(ids, i, math.min(i + BATCH - 1, #ids), 1, {}))
	end
end

local function interface(): { string }
	local ids = {}
	for _, inst in (Players.LocalPlayer :: Player):WaitForChild("PlayerGui"):GetDescendants() do
		if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			table.insert(ids, inst.Image)
		end
	end
	return ids
end

local function mapSheets(): { string }
	local ids, seen = {}, {}
	local map = workspace:FindFirstChild("Map")
	for _, inst in if map then map:GetDescendants() else {} do
		if inst:IsA("MeshPart") and not seen[inst.TextureID] then
			seen[inst.TextureID] = true
			table.insert(ids, inst.TextureID)
		end
	end
	return ids
end

-- The shapes of the map around the player, one part for each, the nearest first.
local function near(): { Instance }
	local player = Players.LocalPlayer :: Player
	local began = os.clock()
	while not (player.Character and player.Character.PrimaryPart) and os.clock() - began < 3 do
		task.wait(0.1)
	end
	local root = player.Character and player.Character.PrimaryPart
	local eye = if root then root.Position else workspace.CurrentCamera.CFrame.Position
	local map = workspace:FindFirstChild("Map")
	local best: { [string]: MeshPart } = {}
	for _, inst in if map then map:GetDescendants() else {} do
		if inst:IsA("MeshPart") and (inst.Position - eye).Magnitude < NEAR then
			local other = best[inst.MeshId]
			if not other or (inst.Position - eye).Magnitude < (other.Position - eye).Magnitude then
				best[inst.MeshId] = inst
			end
		end
	end
	local list: { MeshPart } = {}
	for _, inst in best do
		table.insert(list, inst)
	end
	table.sort(list, function(a, b)
		return (a.Position - eye).Magnitude < (b.Position - eye).Magnitude
	end)
	return list :: any
end

-- All asked for at once: one batch after the other took 13 s for 195 shapes that were already on disk.
-- The batches are only there to move the bar.
local function fetchNear()
	local list = near()
	local waiting = 0
	for i = 1, #list, BATCH do
		local batch = table.move(list, i, math.min(i + BATCH - 1, #list), 1, {})
		waiting += 1
		task.spawn(function()
			ContentProvider:PreloadAsync(batch)
			waiting -= 1
			done(PARTS.near * #batch / #list)
		end)
	end
	if #list == 0 then
		done(PARTS.near)
	end
	while waiting > 0 do
		task.wait()
	end
end

-- The island picker's own art ("cl-") and the shared pieces Screens/Claim draws.
local function picker(): { string }
	local ids = {}
	for name, layer in Layers do
		if string.find(name, "^cl%-") then
			table.insert(ids, layer.id)
		end
	end
	for _, name in { "fx-glow", "fx-rays", "fx-glint", "close-button", "title-wave" } do
		table.insert(ids, Layers[name].id)
	end
	return ids
end

-- Before any controller starts: the picker opens as soon as the profile is here, so its art gets a head
-- start on everything else.
function Preload.init()
	task.spawn(function()
		fetch(picker())
		done(PARTS.picker)
	end)
	-- the fish card opens some seconds after the server names the fish: enough to have its picture ready
	State.Caught:Connect(function(item)
		local layer = Layers[item.speciesId]
		fetch({ if layer then layer.id else "", Icons[item.speciesId] or "" })
	end)
end

function Preload.start()
	local began = os.clock()
	local function mark(what: string)
		if RunService:IsStudio() then
			print(string.format("[Preload] %s ready after %.1f s", what, os.clock() - began))
		end
	end

	task.wait() -- the other controllers build the HUD in this frame
	task.spawn(fetch, interface())
	while not State.profile and os.clock() - began < PROFILE_WAIT do
		task.wait(0.1)
	end
	task.wait() -- drawn from the profile: gear, bait, the island picker
	fetch(interface())
	done(PARTS.interface)
	mark("interface")

	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	task.spawn(function()
		fetchNear()
		mark("map nearby")
	end)
	fetch(mapSheets())
	done(PARTS.sheets)
	mark("map sheets")

	local tank = (Players.LocalPlayer :: Player):GetAttribute(TankCode.ATTRIBUTE)
	for _, item in TankCode.read(tank) do
		FishModel.fetch(item.speciesId)
	end

	if not Smooth.small then
		local pages, icons = {}, {}
		for _, layer in Layers do
			table.insert(if layer.icon then icons else pages, layer.id)
		end
		for name, id in Icons do
			if not string.find(name, "^page%-ref") then -- boards for the Studio overlay
				table.insert(icons, id)
			end
		end
		fetchSlowly(pages)
		mark("pages")
		fetchSlowly(icons)
		mark("icons")
	end

	if #failed > 0 then
		warn(`[Preload] {#failed} pictures failed, asking again`)
		for _, id in failed do
			asked[id] = nil
		end
		fetchSlowly(table.clone(failed))
	end
end

return Preload
