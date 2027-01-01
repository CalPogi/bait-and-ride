--!strict
-- What a Store item costs this player. Roblox can set other prices for other regions, so the price is asked
-- for and never written into the page; the number in Data/Store shows until the answer is there.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StoreData = require(ReplicatedStorage.Shared.Data.Store)

local Prices = {}

local known: { [string]: number } = {}
local asked: { [string]: boolean } = {}

function Prices.of(item: StoreData.StoreItem): number
	return known[item.id] or item.robux
end

-- Asks for the prices that are not known yet and calls `done` if one differs from what was shown.
function Prices.load(items: { StoreData.StoreItem }, done: () -> ())
	for _, item in items do
		if item.robloxId == 0 or asked[item.id] then
			continue
		end
		asked[item.id] = true
		task.spawn(function()
			local kind = if item.kind == "pass"
				then Enum.InfoType.GamePass
				else Enum.InfoType.Product
			local ok, info = pcall(
				MarketplaceService.GetProductInfoAsync,
				MarketplaceService,
				item.robloxId,
				kind
			)
			local price = if ok and type(info) == "table" then info.PriceInRobux else nil
			if type(price) ~= "number" then
				asked[item.id] = nil -- try again the next time the page opens
				return
			end
			local before = Prices.of(item)
			known[item.id] = price
			if price ~= before then
				done()
			end
		end)
	end
end

return table.freeze(Prices)
