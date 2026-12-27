--!strict
-- Spirits (Brain/Design/Spirits.md): equip / unequip (they are won in Draws). Perks are read from the
-- profile by Economy and Fishing through Spirits.perk, so nothing else needs to listen here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local PlayerData = require(script.Parent.PlayerData)

local SpiritSystem = {}

-- Everyone's clients draw the floating spirits from this attribute ("id,id").
local function publish(player: Player)
	local profile = PlayerData.get(player)
	player:SetAttribute(
		"Spirits",
		if profile then table.concat(profile.spiritsEquipped, ",") else ""
	)
end

-- Equip toggles: equipped → unequipped; otherwise equips, replacing the oldest when slots are full.
local function onEquip(player: Player, raw: unknown)
	if not RateLimit.allow(player, "spiritEquip", 0.25) then
		return
	end
	local id = Guard.str(raw, 40)
	local profile = PlayerData.get(player)
	if not id or not Spirits.byId[id] or not profile or not profile.spirits[id] then
		return
	end
	PlayerData.update(player, function(p)
		local at = table.find(p.spiritsEquipped, id)
		if at then
			table.remove(p.spiritsEquipped, at)
			return
		end
		if #p.spiritsEquipped >= Spirits.slots(p.rebirths) then
			table.remove(p.spiritsEquipped, 1)
		end
		table.insert(p.spiritsEquipped, id)
	end)
	publish(player)
end

function SpiritSystem.init()
	Net.on(Remotes.EquipSpirit, onEquip)
	PlayerData.loaded:Connect(function(player: Player)
		publish(player)
	end)
end

return SpiritSystem
