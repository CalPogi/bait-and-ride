--!strict
-- Every remote the game uses, by name. The server creates them in ReplicatedStorage.Remotes;
-- the client waits for them. Payloads are validated on the server in the owning system.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

-- Client → server requests
Remotes.CastStart = "CastStart"
Remotes.CastRelease = "CastRelease" -- (power: number)
Remotes.Hook = "Hook"
Remotes.Reel = "Reel"
Remotes.RideEnd = "RideEnd" -- (presses: buffer) the whole ride, see shared/Fight.pack
Remotes.Seen = "Seen" -- (what: string) a scene was watched, or the tutorial is done
Remotes.Carry = "Carry" -- (uid: string) picks that fish from the Bag up, or puts it away again
Remotes.SellFish = "SellFish" -- (uids: {string})
Remotes.SellFilter = "SellFilter" -- (filter: {rarities: {string}, sizes: {string}, keepBest: boolean})
Remotes.PlaceFish = "PlaceFish" -- (uid: string)
Remotes.UnplaceFish = "UnplaceFish" -- (uid: string)
Remotes.CollectTank = "CollectTank"
Remotes.Buy = "Buy" -- (kind: "rod" | "bait" | "ride", id: string, packs: number?)
Remotes.Equip = "Equip" -- (kind: "rod" | "bait" | "ride" | "style", id: string); a style worn already comes off
Remotes.Rebirth = "Rebirth"
Remotes.UpgradeTank = "UpgradeTank"
Remotes.ClaimDaily = "ClaimDaily"
Remotes.ClaimBounty = "ClaimBounty" -- (index: number)
Remotes.ClaimBountyChest = "ClaimBountyChest"
Remotes.RedeemCode = "RedeemCode" -- (code: string)
Remotes.ClaimSocial = "ClaimSocial" -- ("group")
Remotes.BuyStore = "BuyStore" -- (storeItemId: string)
Remotes.EquipPet = "EquipPet" -- (petId: string), toggles
Remotes.ClaimEvent = "ClaimEvent" -- (index: number) the weekend event's prizes up to this one
Remotes.Setting = "Setting" -- (name: string, value: number | boolean), see Types.Settings
Remotes.Draw = "Draw" -- (eggId: string, count: 1 | 10), paid in pearls; one that was won is used first

-- Server → client pushes
Remotes.Profile = "Profile" -- (profile snapshot)
Remotes.FishingState = "FishingState" -- (phase, data)
Remotes.Caught = "Caught" -- (item, value, isNew, isBest)
Remotes.Notice = "Notice" -- (text) short feedback such as "Bag full"
Remotes.DrawResult = "DrawResult" -- (eggId, { { pet, new } })

Remotes.ALL = table.freeze({
	"CastStart",
	"CastRelease",
	"Hook",
	"Reel",
	"RideEnd",
	"Seen",
	"Carry",
	"SellFish",
	"SellFilter",
	"PlaceFish",
	"UnplaceFish",
	"CollectTank",
	"Buy",
	"Equip",
	"Rebirth",
	"UpgradeTank",
	"ClaimDaily",
	"ClaimBounty",
	"ClaimBountyChest",
	"RedeemCode",
	"ClaimSocial",
	"BuyStore",
	"EquipPet",
	"ClaimEvent",
	"Setting",
	"Draw",
	"Profile",
	"FishingState",
	"Caught",
	"Notice",
	"DrawResult",
})

-- Client side: wait for a remote the server created.
function Remotes.get(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	return folder:WaitForChild(name) :: RemoteEvent
end

return table.freeze(Remotes)
