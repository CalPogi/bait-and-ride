--!strict
-- Downloads the game's pictures in the order a player meets them. Roblox fetches whatever is on screen by
-- itself, but from the same queue: asking for everything at once on joining made the HUD, the map and the
-- tanks wait behind hundreds of pictures of pages nobody had opened. So:
--   1. the island picker, which opens on every visit, and the HUD
--   2. the map's texture sheets, which nearly every model shares
--   3. the fish in the player's own tank
--   4. art of the pages, then the item icons, a few at a time so the queue stays short: a page opened
--      meanwhile gets its own pictures next
-- A picture that failed is asked for once more at the end.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TankCode = require(game:GetService("ReplicatedStorage").Shared.TankCode)
local State = require(script.Parent.Parent.State)
local Icons = require(script.Parent.Parent.Ui.Icons)
local Layers = require(script.Parent.Parent.Ui.Layers)
local FishModel = require(script.Parent.Parent.Fish.FishModel)

local BATCH = 12 -- background pictures asked for at once
local PROFILE_WAIT = 10 -- seconds for the server to send the profile, which fills in the HUD

local Preload = {}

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
	task.spawn(fetch, picker())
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
	mark("interface")

	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	fetch(mapSheets())
	mark("map sheets")

	local tank = (Players.LocalPlayer :: Player):GetAttribute(TankCode.ATTRIBUTE)
	for _, item in TankCode.read(tank) do
		FishModel.fetch(item.speciesId)
	end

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

	if #failed > 0 then
		warn(`[Preload] {#failed} pictures failed, asking again`)
		for _, id in failed do
			asked[id] = nil
		end
		fetchSlowly(table.clone(failed))
	end
end

return Preload
