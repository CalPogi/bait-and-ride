--!strict
-- Pets (Brain/Design/Pets.md): takes them along or leaves them home; they hatch on Draws (DrawSystem). Bonuses are
-- read from the profile by Economy and Fishing through Pets.perk, so nothing else needs to listen here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local PlayerData = require(script.Parent.PlayerData)
local Fishing = require(script.Parent.Fishing)

local PetSystem = {}

-- Everyone's clients draw the pets from this attribute ("fox,duck").
local function publish(player: Player)
	local profile = PlayerData.get(player)
	local out = if profile then table.concat(profile.petsOut, ",") else ""
	if player:GetAttribute("Pets") ~= out then
		player:SetAttribute("Pets", out)
	end
end

-- Toggles: along → home; otherwise it comes along, in place of the first one when there is no room.
local function onEquip(player: Player, raw: unknown)
	if not RateLimit.allow(player, "petEquip", 0.25) then
		return
	end
	local id = Guard.str(raw, 40)
	local profile = PlayerData.get(player)
	if not id or not Pets.byId[id] or not profile or not profile.pets[id] then
		return
	end
	-- Bonuses count at the cast, the hook and the end of the ride: a swap in between would use one place for
	-- several pets.
	if Fishing.phase(player) ~= "Idle" then
		Net.notice(player, "Finish this catch first, then change pets.")
		return
	end
	PlayerData.settleTank(player) -- bank income at the old rate first
	PlayerData.update(player, function(p)
		local at = table.find(p.petsOut, id)
		if at then
			table.remove(p.petsOut, at)
			return
		end
		if #p.petsOut >= Pets.slots(p.rebirths) then
			table.remove(p.petsOut, 1)
		end
		table.insert(p.petsOut, id)
	end)
end

function PetSystem.init()
	Net.on(Remotes.EquipPet, onEquip)
	PlayerData.loaded:Connect(publish)
	PlayerData.changed:Connect(publish)
end

return PetSystem
