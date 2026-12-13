--!strict
-- Catch reveal (board 1.5): trading card for new species and Rare+ catches, with weigh-in,
-- value and Place / Sell / Keep. args = { item, value, isNew, isBest }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Actions = require(script.Parent.Parent.Actions)

local T, S = Theme.T, Theme.S

local Screen = {}
Screen.title = "Nice catch!"
Screen.size = "small"

local BTN_H = 60

function Screen.build(ctx)
	local args = ctx.args
	local item = args.item
	local species = Fish.byId[item.speciesId]
	ctx.setTitle(if args.isNew then "New species!" else string.upper(species.rarity) .. "!")
	local body = ctx.body
	local topH = -(BTN_H + 14)
	-- Photo card (left): cream print, tilted a touch, water picture, name + rarity under it.
	local card = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(4, 2),
		Size = UDim2.new(0, 214, 1, topH - 2),
		Rotation = -2,
		Parent = body,
	}, {
		Kit.corner(S.radiusSm),
		Kit.stroke(S.stroke),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("fffaf0"), Color3.fromHex("efdfbf")),
		}),
	})
	W.pins(card, 7, 9)
	local art = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(10, 12),
		Size = UDim2.new(1, -20, 1, -82),
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = card,
	}, {
		Kit.corner(8),
		Kit.stroke(2),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("63cbe0"), Color3.fromHex("1f8fb0")),
		}),
	})
	for k = 0, 3 do
		Kit.make("Frame", {
			BackgroundColor3 = if k % 2 == 1
				then Color3.fromHex("e58fb8")
				else Color3.fromHex("6cc28a"),
			BackgroundTransparency = 0.25,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(
				if k < 2 then 0 else 1,
				if k < 2 then 14 + k * 10 else -14 - (k - 2) * 10,
				1,
				8
			),
			Size = UDim2.fromOffset(8, 38 - (k % 2) * 10),
			Rotation = if k < 2 then -10 + k * 14 else 10 - (k - 2) * 14,
			ZIndex = 2,
			Parent = art,
		}, { Kit.round() })
	end
	Kit.icon(item.speciesId, 150, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.54),
		ZIndex = 3,
		Parent = art,
	})
	if item.sizeId ~= "Normal" then
		local tag = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			Position = UDim2.fromOffset(-2, 2),
			Size = UDim2.fromOffset(96, 32),
			Rotation = -8,
			ZIndex = 5,
			Parent = card,
		}, {
			Kit.corner(6),
			Kit.stroke(2.5),
			Kit.make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromHex("ffe17a"), Color3.fromHex("e8a418")),
			}),
		})
		Kit.title(string.upper(item.sizeId), T.body, nil, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 6,
			Parent = tag,
		})
	end
	if args.isNew then
		local rib = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, 6),
			Size = UDim2.fromOffset(76, 30),
			Rotation = 8,
			ZIndex = 5,
			Parent = card,
		}, {
			Kit.corner(6),
			Kit.stroke(2.5),
			Kit.make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromHex("ff6b5e"), Color3.fromHex("d8342c")),
			}),
		})
		Kit.title("NEW", T.body, nil, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 6,
			Parent = rib,
		})
	end
	Kit.text(species.name, T.title, {
		Font = Theme.DISPLAY,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -30),
		ZIndex = 2,
		Parent = card,
	})
	Kit.text(`{string.upper(species.rarity)}  ·  {species.zone}`, T.caption, {
		Font = Theme.BODY_HEAVY,
		TextColor3 = Theme.INK,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		ZIndex = 2,
		Parent = card,
	})

	-- Facts (right): dark wood label half + light wood value half.
	local facts = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(234, 6),
		Size = UDim2.new(1, -234, 1, topH - 6),
		Parent = body,
	}, {
		Kit.make("UIGridLayout", {
			CellSize = UDim2.new(1, 0, 1 / 3, -8),
			CellPadding = UDim2.fromOffset(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local function fact(
		order: number,
		label: string,
		iconId: string?,
		value: string,
		color: Color3?
	)
		local row =
			Kit.make("Frame", { BackgroundTransparency = 1, LayoutOrder = order, Parent = facts })
		local left = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(0.5, 4, 1, 0),
			Parent = row,
		})
		W.plank("grey", left, 56)
		local lr = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
			Parent = left,
		}, { Kit.list(Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Center) })
		if iconId then
			Kit.icon(iconId, 30, { LayoutOrder = 1, ZIndex = 2, Parent = lr })
		end
		Kit.title(label, T.label, nil, { LayoutOrder = 2, ZIndex = 2, Parent = lr })
		local val = W.tag("", 56, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromScale(0.5, 1),
			Parent = row,
		})
		local l = val:FindFirstChild("Label") :: TextLabel
		l.Text = value
		l.TextSize = T.title - 2
		l.TextColor3 = color or Theme.INK
		l.RichText = true
	end
	fact(
		1,
		"WEIGH-IN",
		nil,
		Format.weight(item.weightKg) .. (if args.isBest and not args.isNew then " ★" else "")
	)
	fact(2, "SELLS FOR", "bw-ico-coins", Format.short(args.value), Color3.fromHex("2f9a3c"))
	fact(3, "MUTATION", nil, item.mutation or "None")

	-- Buttons across the foot.
	local buttons = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, BTN_H),
		Parent = body,
	}, {
		Kit.make("UIGridLayout", {
			CellSize = UDim2.new(1 / 3, -10, 1, 0),
			CellPadding = UDim2.fromOffset(15, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local function big(text: string, style: string, order: number, onClick: () -> ())
		local b = W.button(text, style, 0, BTN_H)
		b.AutomaticSize = Enum.AutomaticSize.None
		b.LayoutOrder = order
		b.Parent = buttons
		local l = b:FindFirstChild("Label", true) :: TextLabel
		l.TextSize = T.display
		Kit.pressable(b, onClick)
	end
	big("Place", "orange", 1, function()
		Actions.send(Remotes.PlaceFish, item.uid)
		ctx.close()
	end)
	big("Sell", "green", 2, function()
		Actions.send(Remotes.SellFish, { item.uid })
		ctx.close()
	end)
	big("Keep", "grey", 3, function()
		ctx.close()
	end)
	return {}
end

return Screen
