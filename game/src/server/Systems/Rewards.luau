--!strict
-- Group rewards and codes (board 4.13).
-- * Join the Group: verified with Player:IsInGroup (needs Config.GROUP_ID set).
-- * Discord / TikTok: can't be verified from Roblox, so those steps are completed by redeeming
--   the code posted there.
-- * Likes and favorites are NOT rewarded: Roblox doesn't let games pay for ratings/favorites,
--   so the client only prompts the player to favorite.
-- Community Chest: all three steps done → chest reward, once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Codes = require(ReplicatedStorage.Shared.Data.Codes)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local Grant = require(script.Parent.Parent.Grant)
local PlayerData = require(script.Parent.PlayerData)

type Profile = Types.PlayerProfile

local GROUP_REWARD: Types.Reward = {
	kind = "bait",
	id = "bait-golden-lure",
	amount = 2,
	label = "Golden Lure ×2",
	icon = "bait-golden-lure",
}
local CHEST_REWARDS: { Types.Reward } = {
	{ kind = "bait", id = "bait-jig", amount = 10, label = "Glow Jig ×10", icon = "bait-jig" },
	{ kind = "coins", amount = 10_000_000, label = "10M", icon = "coins" },
}
local STEPS = { "group", "discord", "tiktok" }

local Rewards = {}
Rewards.GROUP_REWARD = GROUP_REWARD
Rewards.CHEST_REWARDS = CHEST_REWARDS
Rewards.STEPS = STEPS

local function maybeOpenChest(player: Player, profile: Profile)
	if profile.social.chest then
		return
	end
	for _, step in STEPS do
		if not profile.social[step] then
			return
		end
	end
	profile.social.chest = true
	for _, r in CHEST_REWARDS do
		Grant.give(profile, r)
	end
	Net.notice(player, "Community Chest opened!")
end

local function onRedeemCode(player: Player, raw: unknown)
	if not RateLimit.allow(player, "code", 1.5) then
		return
	end
	local text = Guard.str(raw, 32)
	if not text then
		return
	end
	local key = string.upper((string.gsub(text, "%s", "")))
	local code = Codes[key]
	if not code then
		Net.notice(player, "That code doesn't exist")
		return
	end
	PlayerData.update(player, function(profile)
		if profile.codes[key] then
			Net.notice(player, "You already used that code")
			return
		end
		profile.codes[key] = true
		local labels = {}
		for _, r in code.rewards do
			Grant.give(profile, r)
			table.insert(labels, r.label)
		end
		if code.social then
			profile.social[code.social] = true
		end
		Net.notice(player, `Code redeemed: {table.concat(labels, ", ")}`)
		maybeOpenChest(player, profile)
	end)
end

local function onClaimSocial(player: Player, raw: unknown)
	local which = Guard.oneOf(raw, { "group" })
	if not which or not RateLimit.allow(player, "social", 2) then
		return
	end
	if Config.GROUP_ID == 0 then
		Net.notice(player, "The group isn't set up yet")
		return
	end
	local ok, inGroup = pcall(player.IsInGroup, player, Config.GROUP_ID)
	if not ok or not inGroup then
		Net.notice(player, "Join the group first, then claim")
		return
	end
	PlayerData.update(player, function(profile)
		if profile.social.group then
			return
		end
		profile.social.group = true
		Grant.give(profile, GROUP_REWARD)
		Net.notice(player, "Thanks for joining! " .. GROUP_REWARD.label)
		maybeOpenChest(player, profile)
	end)
end

function Rewards.init()
	Net.on(Remotes.RedeemCode, onRedeemCode)
	Net.on(Remotes.ClaimSocial, onClaimSocial)
end

return Rewards
