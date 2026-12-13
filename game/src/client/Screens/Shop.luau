--!strict
-- Rod & Bait shop (board 4.8 / 4.9). Buy only; tabs Rods | Bait | Rides; wallet top-right.
-- Laid out in panel units measured off the board: Brain/Design/Shop board spec.md.
-- args.tab picks the tab. Surf.luau reuses this layout for rides.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Format = require(ReplicatedStorage.Shared.Util.Format)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Board = require(script.Parent.Parent.Ui.Board)
local Catalog = require(script.Parent.Parent.Ui.Catalog)

type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Rod & Bait"
Screen.fullPanel = true

local TAB_ICONS: { [string]: string } = {
	Rods = "bw-ico-rod",
	Bait = "bw-ico-bait",
	Rides = "bw-ico-surf",
}

-- Spec (panel units): tabs at 72,55; wallet 884,53; cards from 49,152 (226×259, gaps 12.5 × 8.5);
-- tip plank 125,691.
local GRID_X, GRID_Y = 49, 152
local GAP_X, GAP_Y = 12.5, 8.5

function Screen.layout(ctx, kinds: { string }, tip: string)
	local body = ctx.body
	local kind = if ctx.args and ctx.args.tab then ctx.args.tab else kinds[1]
	local profile: Profile? = nil

	local grid = Kit.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(GRID_X - 6, GRID_Y - 6),
		Size = UDim2.fromOffset(5 * Board.CARD.X + 4 * GAP_X + 12, 2 * Board.CARD.Y + GAP_Y + 12),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = body,
	}, {
		Kit.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(Board.CARD.X, Board.CARD.Y),
			CellPadding = UDim2.fromOffset(GAP_X, GAP_Y),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		-- room for ribbons and pills that reach a few units past the card
		Kit.make("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingTop = UDim.new(0, 6),
		}),
	})
	if #kinds > 1 then
		local items = {}
		for _, k in kinds do
			table.insert(items, { name = k, icon = TAB_ICONS[k] or "bw-ico-shop" })
		end
		local tabs, selectTab = Board.tabs(items, function(name)
			kind = name
			if profile then
				Catalog.fill(grid, kind, profile)
			end
		end)
		tabs.Position = UDim2.fromOffset(72, 55)
		tabs.Parent = body
		selectTab(kind)
	end
	local wallet, amount = Board.wallet()
	wallet.Position = UDim2.fromOffset(884, 53)
	wallet.Parent = body

	local tipBar = Board.tip(tip)
	tipBar.Position = UDim2.fromOffset(125, 691)
	tipBar.ZIndex = 3
	tipBar.Parent = body

	local function render(p: Profile)
		profile = p
		amount.Text = Format.short(p.coins)
		Catalog.fill(grid, kind, p)
	end
	local lastStock = nil
	local function tick()
		local s = ReplicatedStorage:GetAttribute("BaitStock")
		if kind == "Bait" and s ~= lastStock and profile then
			lastStock = s
			Catalog.fill(grid, kind, profile)
		end
	end
	return { render = render, tick = tick }
end

function Screen.build(ctx)
	return Screen.layout(
		ctx,
		{ "Rods", "Bait", "Rides" },
		"Buy here, <b>equip from your Bag.</b> Longer reach catches rarer fish!"
	)
end

return Screen
