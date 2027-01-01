--!strict
-- Carrying a fish from the Bag in the hands, for show: it stays in the Bag, and everyone sees it through
-- the attribute (shared/CarryCode). It is put away as soon as the fish leaves the Bag. Not saved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarryCode = require(ReplicatedStorage.Shared.CarryCode)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local PlayerData = require(script.Parent.PlayerData)

local Carry = {}

local function inBag(player: Player, uid: string?): Types.FishItem?
	local profile = PlayerData.get(player)
	if profile and uid then
		for _, item in profile.bag do
			if item.uid == uid then
				return item
			end
		end
	end
	return nil
end

-- A uid picks that fish up; the one already carried, or anything else, puts it away.
local function onCarry(player: Player, raw: unknown)
	if not RateLimit.allow(player, "carry", 0.15) then
		return
	end
	local _, now = CarryCode.read(player:GetAttribute(CarryCode.ATTRIBUTE))
	local uid = Guard.str(raw, 12)
	local item = if uid ~= now then inBag(player, uid) else nil
	player:SetAttribute(CarryCode.ATTRIBUTE, if item then CarryCode.write(item) else nil)
end

function Carry.init()
	Net.on(Remotes.Carry, onCarry)
	PlayerData.changed:Connect(function(player: Player)
		local _, uid = CarryCode.read(player:GetAttribute(CarryCode.ATTRIBUTE))
		if uid and not inBag(player, uid) then
			player:SetAttribute(CarryCode.ATTRIBUTE, nil) -- sold, placed or lost in a rebirth
		end
	end)
end

return Carry
