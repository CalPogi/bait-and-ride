--!strict
-- Redeemable codes (board 4.13). Codes are matched case-insensitively and each works once per player.
-- social marks the code that completes a Community Chest step (posted in Discord / on TikTok).
-- NOTE: replicated to clients, so codes are visible to exploiters; only put rewards here you'd
-- be fine giving everyone. Move to ServerStorage if that ever changes.

local Types = require(script.Parent.Parent.Types)

export type Code = { rewards: { Types.Reward }, social: string? }

local codes: { [string]: Code } = {
	BAITRIDE = {
		rewards = { { kind = "coins", amount = 1_000_000, label = "1M coins", icon = "coins" } },
	},
	DISCORD = {
		social = "discord",
		rewards = {
			{
				kind = "bait",
				id = "bait-golden-lure",
				amount = 3,
				label = "Golden Lure ×3",
				icon = "bait-golden-lure",
			},
		},
	},
	TIKTOK = {
		social = "tiktok",
		rewards = {
			{
				kind = "boost",
				id = "luck",
				amount = 30,
				label = "2× Luck · 30 min",
				icon = "boost-luck",
			},
		},
	},
}

return table.freeze(codes)
