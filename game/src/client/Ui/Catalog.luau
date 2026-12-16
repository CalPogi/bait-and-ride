--!strict
-- Buy-only shop cards for rods, bait and rides (board 4.8 – 4.10). Equipping happens in the Bag.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local Types = require(ReplicatedStorage.Shared.Types)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local W = require(script.Parent.Widgets)
local Board = require(script.Parent.Board)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local T = Theme.T

local Catalog = {}

local TIERS9 =
	{ "Common", "Common", "Uncommon", "Uncommon", "Rare", "Rare", "Epic", "Epic", "Legendary" }
local TIERS10 = {
	"Common",
	"Common",
	"Uncommon",
	"Uncommon",
	"Rare",
	"Rare",
	"Epic",
	"Epic",
	"Epic",
	"Legendary",
}
local TIERS8 =
	{ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Legendary", "Mythic", "Mythic" }

local function decode(v: unknown): { [string]: number }
	local out = {}
	if typeof(v) == "string" then
		for id, n in string.gmatch(v, "([%w%-]+):(%d+)") do
			out[id] = tonumber(n) :: number
		end
	end
	return out
end

-- Cell sizes: rods and bait fit five across (two rows of ten), rides four across (board 4.10).
Catalog.CELL = W.CARD
Catalog.CELL_WIDE = Vector2.new(250, W.CARD.Y)

-- Buy button on a board card: green pill with a coin when affordable, grey with a lock if not.
local function priceButton(price: number, afford: boolean, label: string?): GuiButton
	return Board.pill(if afford then "green" else "grey", label or Format.short(price))
end

local function ownedChip(text: string, action: Frame)
	Board.pill("owned", text).Parent = action
end

-- Fills a shop grid with board cards (Brain/Design/Shop board spec.md). Buy only.
function Catalog.fill(grid: Instance, kind: string, p: Profile)
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if kind == "Rods" then
		for i, rod in Gear.rods do
			local meta = `{Format.distance(rod.reachKm * 1000)} reach  |  `
				.. (if rod.luck > 0 then `+{math.floor(rod.luck * 100)}% luck` else "starter")
			local card, action = Board.card({
				tier = TIERS9[i],
				icon = rod.id,
				name = rod.name,
				meta = meta,
			})
			card.LayoutOrder = i
			card.Parent = grid
			if p.ownedRods[rod.id] then
				ownedChip("Owned", action)
			else
				local b = priceButton(rod.price, p.coins >= rod.price)
				b.Parent = action
				Kit.pressable(b, function()
					Actions.send(Remotes.Buy, "rod", rod.id)
				end)
			end
		end
		-- Fill the last cell of the second row like the board does.
		local soon = Board.soon("More rods arrive with each update.")
		soon.LayoutOrder = #Gear.rods + 1
		soon.Parent = grid
	elseif kind == "Bait" then
		local stock = decode(ReplicatedStorage:GetAttribute("BaitStock"))
		local bought = decode((Players.LocalPlayer :: Player):GetAttribute("BaitBought"))
		for i, bait in Gear.baits do
			local have = if bait.infinite then "∞" else tostring(p.bait[bait.id] or 0)
			local packs = math.max(0, (stock[bait.id] or 0) - (bought[bait.id] or 0))
			local meta = (
				if bait.luck > 0 then `+{math.floor(bait.luck * 100)}% luck` else "No bonus"
			) .. `  |  you have {have}`
			local card, action = Board.card({
				tier = TIERS10[i],
				icon = bait.id,
				name = bait.name,
				meta = meta,
			})
			card.LayoutOrder = i
			card.Parent = grid
			if bait.infinite then
				ownedChip("Free", action)
			else
				local price = bait.price * Gear.BAIT_PACK
				local can = packs > 0 and p.coins >= price
				local b = priceButton(
					price,
					can,
					if packs > 0 then `{Format.short(price)} ×10` else "Restocking"
				)
				b.Parent = action
				Kit.pressable(b, function()
					Actions.send(Remotes.Buy, "bait", bait.id, 1)
				end)
			end
		end
	else
		for i, ride in Gear.rides do
			local card, action = Board.card({
				tier = TIERS8[i],
				icon = ride.id,
				name = ride.name,
				meta = if i == 1
					then "Starter  |  ramp coins ×1"
					else `Ramp coins ×{ride.rampMult}`,
			})
			card.LayoutOrder = i
			card.Parent = grid
			if p.ownedRides[ride.id] then
				ownedChip("Owned", action)
			else
				local b = priceButton(ride.price, p.coins >= ride.price)
				b.Parent = action
				Kit.pressable(b, function()
					Actions.send(Remotes.Buy, "ride", ride.id)
				end)
			end
		end
	end
end
-- Tip bar under shop grids: starfish + one line, centred like the board.
Catalog.TIP_H = 52
-- The board's tip strip sits on the bottom beam: it hangs TIP_DROP below the content area, so a
-- page only reserves TIP_SPACE above it.
Catalog.TIP_DROP = 18
Catalog.TIP_SPACE = Catalog.TIP_H + 6 - Catalog.TIP_DROP
function Catalog.tip(text: string): Frame
	-- Light plank strip with rivets (board 4.7 / 4.11): icon + "Tip:" line in dark ink.
	-- Board: an orange starfish, a bold "Tip:" and the line, about 26 px.
	local f = W.tag("", Catalog.TIP_H, { Size = UDim2.new(1, -60, 0, Catalog.TIP_H) })
	local label = f:FindFirstChild("Label") :: TextLabel
	label:Destroy()
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = f,
	}, { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) })
	Kit.icon("bw-starfish", 44, { LayoutOrder = 1, ZIndex = 2, Parent = row })
	local line = Kit.text("<b>Tip:</b> " .. text, T.body + 1, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		RichText = true,
		LayoutOrder = 2,
		ZIndex = 2,
		Parent = row,
	})
	-- Long tips shrink to fit the strip instead of running past its end.
	local plain = string.gsub(line.Text, "<[^>]+>", "")
	local function fit()
		local ratio = f.AbsoluteSize.Y / Catalog.TIP_H
		if ratio <= 0 then
			return
		end
		local avail = f.AbsoluteSize.X / ratio - 44 - 8 - 48
		local size = T.body + 1
		while size > 14 do
			local w = TextService:GetTextSize(plain, size, line.Font, Vector2.new(4000, 100)).X
				* 1.04
			if w <= avail then
				break
			end
			size -= 1
		end
		line.TextSize = size
	end
	f:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)
	return f
end

return Catalog
