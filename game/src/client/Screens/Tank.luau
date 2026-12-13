--!strict
-- Aquarium (board 4.5): glass tank jars with wooden lids and name tags, two rivet-board header
-- cards (income + Place best, bank + Collect), and slots that unlock by rebirth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local T = Theme.T
local BOWL = Color3.fromHex("4c8e9a")
local HEAD_H = 96
local CELL = Vector2.new(165, 214)
local LID_H = 26
local CHIP_H = 30 -- room under a filled jar for the weight / income chips
local MAX_TILES = 12

local Screen = {}
Screen.title = "Aquarium"

-- Outline of a fishbowl with a plus in it (empty jar).
local function bowl(parent: Instance)
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromOffset(78, 64),
		ZIndex = 3,
		Parent = parent,
	})
	Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.7,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(78, 56),
		ZIndex = 3,
		Parent = holder,
	}, { Kit.corner(26), Kit.stroke(3.5, BOWL) })
	Kit.make("Frame", {
		BackgroundColor3 = Color3.fromHex("cbeff6"),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(44, 12),
		ZIndex = 4,
		Parent = holder,
	}, { Kit.corner(5), Kit.stroke(3.5, BOWL) })
	Kit.text("+", 40, {
		Font = Theme.DISPLAY,
		TextColor3 = BOWL,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 6),
		ZIndex = 5,
		Parent = holder,
	})
end

-- Coloured chip under a fish jar: icon + value.
local function chip(
	text: string,
	iconId: string?,
	top: Color3,
	bottom: Color3,
	parent: Instance,
	order: number
)
	local c = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 26),
		LayoutOrder = order,
		Parent = parent,
	}, {
		Kit.round(),
		Kit.stroke(2),
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 9) }),
		Kit.list(Enum.FillDirection.Horizontal, 3),
	})
	if iconId then
		Kit.icon(iconId, 20, { LayoutOrder = 1, Parent = c })
	end
	Kit.title(text, T.caption, nil, { LayoutOrder = 2, Parent = c })
	return c
end

function Screen.build(ctx)
	local body = ctx.body
	local profile: Profile? = nil
	local selected: string? = nil

	-- Header: two rivet cards, income + Place best on the left, bank + Collect on the right.
	local function headCard(
		anchorX: number,
		iconId: string,
		label: string
	): (Frame, TextLabel, TextLabel)
		local card = W.woodCard({
			AnchorPoint = Vector2.new(anchorX, 0),
			Position = UDim2.fromScale(anchorX, 0),
			Size = UDim2.new(0.5, -8, 0, HEAD_H),
			Parent = body,
		})
		Kit.icon(iconId, 78, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 16, 0.5, 0),
			Parent = card,
		})
		local small = Kit.text(label, T.title - 2, {
			Font = Theme.DISPLAY,
			TextColor3 = Theme.INK,
			Position = UDim2.fromOffset(104, 12),
			Parent = card,
		})
		local big = Kit.title("", T.display, Theme.CASH, {
			Position = UDim2.fromOffset(104, 42),
			Parent = card,
		})
		return card, small, big
	end
	local leftCard, earnsText, incomeText = headCard(0, "bw-ico-coins", "Tank earns")
	local rightCard, _, bankText = headCard(1, "treasure-chest", "In the tank now")
	local placeBest = W.button("Place best", "teal", 170, Theme.S.btnHero)
	placeBest.AnchorPoint = Vector2.new(1, 0.5)
	placeBest.Position = UDim2.new(1, -18, 0.5, 0)
	placeBest.Parent = leftCard
	local collect = W.button("Collect", "orange", 160, Theme.S.btnHero)
	collect.AnchorPoint = Vector2.new(1, 0.5)
	collect.Position = UDim2.new(1, -18, 0.5, 0)
	collect.Parent = rightCard
	Kit.pressable(collect, function()
		Actions.send(Remotes.CollectTank)
	end)
	Kit.pressable(placeBest, function()
		local p = profile
		if not p then
			return
		end
		local free = p.tankSlots - #p.tank
		local bag = table.clone(p.bag)
		table.sort(bag, function(a, b)
			return Economy.tankIncome(p, a) > Economy.tankIncome(p, b)
		end)
		for i = 1, math.min(free, #bag) do
			task.delay((i - 1) * 0.2, Actions.send, Remotes.PlaceFish, bag[i].uid)
		end
	end)

	local gridHost = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-8, HEAD_H + 4),
		Size = UDim2.new(1, 16, 1, -(HEAD_H + 4)),
		Parent = body,
	})

	local function cell(order: number, grid: Instance): TextButton
		return Kit.make("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Parent = grid,
		})
	end

	-- Jar filling a cell down to `bottomGap`, with a name tag across its foot.
	local function jarIn(
		c: GuiObject,
		bottomGap: number,
		tagText: string,
		grey: boolean?
	): (Frame, Frame, Frame)
		local root, glass = W.jar(LID_H, grey)
		root.Size = UDim2.new(1, 0, 1, -bottomGap - 14)
		root.Parent = c
		local tag = W.tag(tagText, 34, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -bottomGap),
			Size = UDim2.new(1, -14, 0, 34),
			ZIndex = 4,
			Parent = c,
		})
		return root, glass, tag
	end

	local function render(p: Profile)
		profile = p
		local now = workspace:GetServerTimeNow()
		incomeText.Text = `+{Format.short(Economy.tankIncomeTotal(p))} coins/s`
		earnsText.Text = `Tank earns  ·  {#p.tank}/{p.tankSlots}`
		bankText.Text = `{Format.short(Economy.tankBankAt(p, now))} coins`
		for _, c in gridHost:GetChildren() do
			c:Destroy()
		end
		local grid = W.grid(CELL, 14)
		grid.Parent = gridHost
		for i, item in p.tank do
			local species = Fish.byId[item.speciesId]
			local colors = W.tierColors(species.rarity)
			local c = cell(i, grid)
			local root, glass = jarIn(c, CHIP_H, species.name)
			-- The rarity ribbon is this jar's lid.
			local lid = root:FindFirstChild("Lid") :: Frame
			lid:ClearAllChildren()
			local ribbon = Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				Position = UDim2.fromOffset(2, 0),
				Size = UDim2.new(1, -4, 1, 0),
				ZIndex = 3,
				Parent = lid,
			}, {
				Kit.corner(6),
				Kit.stroke(2),
				Kit.make("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(colors[1], colors[1]:Lerp(colors[2], 0.55)),
				}),
			})
			W.pins(ribbon, 6, 8)
			Kit.title(string.upper(species.rarity), T.caption, nil, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 4,
				Parent = ribbon,
			})
			local glassStroke = glass:FindFirstChildOfClass("UIStroke") :: UIStroke
			if item.uid == selected then
				glassStroke.Color = Theme.GOLD
				glassStroke.Thickness = 5
			end
			Kit.icon(item.speciesId, 112, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.46),
				ZIndex = 3,
				Parent = glass,
			})
			if item.sizeId ~= "Normal" then
				local sz = W.tag(string.upper(item.sizeId), 24, {
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -6, 1, -26),
					Size = UDim2.fromOffset(74, 24),
					ZIndex = 4,
					Parent = glass,
				})
				local l = sz:FindFirstChild("Label") :: TextLabel
				l.TextSize = T.caption - 2
				l.Position = UDim2.fromOffset(10, 0)
				l.Size = UDim2.new(1, -20, 1, 0)
			end
			local under = Kit.make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.new(1, 0, 0, 26),
				Parent = c,
			}, { Kit.list(Enum.FillDirection.Horizontal, 3, Enum.HorizontalAlignment.Center) })
			if item.uid == selected then
				local remove = W.button("Take out", "grey", nil, 30)
				remove.Parent = under
				Kit.pressable(remove, function()
					Actions.send(Remotes.UnplaceFish, item.uid)
					selected = nil
				end)
			else
				chip(
					Format.weight(item.weightKg),
					nil,
					Color3.fromHex("49c2d6"),
					Color3.fromHex("1f8fa8"),
					under,
					1
				)
				chip(
					"+" .. Format.short(Economy.tankIncome(p, item)) .. "/s",
					"bw-ico-coin",
					Color3.fromHex("7fd36b"),
					Color3.fromHex("3a9a3c"),
					under,
					2
				)
			end
			c.Activated:Connect(function()
				selected = if selected == item.uid then nil else item.uid
				render(p)
			end)
		end
		-- Empty jars
		for i = #p.tank + 1, p.tankSlots do
			local c = cell(i, grid)
			local _, glass = jarIn(c, CHIP_H, "Empty slot")
			bowl(glass)
			c.Activated:Connect(function()
				ctx.open("Bag", { tab = "Fish" })
			end)
		end
		-- Rebirth-gated slots: the next one has a button; later ones just say what they need.
		local bought = p.tankSlots - Rebirth.BASE_TANK_SLOTS
		local order = p.tankSlots
		for u = bought + 1, #Rebirth.slotUnlocks do
			if order >= MAX_TILES then
				break
			end
			order += 1
			local unlock = Rebirth.slotUnlocks[u]
			local isNext = u == bought + 1
			local open = p.rebirths >= unlock.rebirth
			local c = cell(order, grid)
			local _, glass = jarIn(c, if isNext then 54 else CHIP_H, unlock.slot, not open)
			Kit.icon(if open then "bw-ico-unlock" else "bw-ico-lock", 64, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.42),
				ZIndex = 3,
				Parent = glass,
			})
			if isNext then
				Kit.text(
					if open
						then `Rebirth {unlock.rebirth} ✓`
						else `Needs Rebirth {unlock.rebirth}`,
					T.caption,
					{
						Font = Theme.BODY_HEAVY,
						TextColor3 = Theme.INK,
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -32),
						Parent = c,
					}
				)
				local btn = if open
					then W.button(
						"Buy " .. Format.short(unlock.price),
						if p.coins >= unlock.price then "green" else "locked",
						150,
						30
					)
					else W.button("Rebirth", "purple", 150, 30)
				btn.AnchorPoint = Vector2.new(0.5, 1)
				btn.Position = UDim2.fromScale(0.5, 1)
				btn.Parent = c
				Kit.pressable(btn, function()
					if open then
						Actions.send(Remotes.BuySlot)
					else
						ctx.open("Rebirth")
					end
				end)
			else
				Kit.text(`Needs Rebirth {unlock.rebirth}`, T.caption, {
					Font = Theme.BODY_HEAVY,
					TextColor3 = Theme.INK2,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -4),
					Parent = c,
				})
			end
		end
	end

	local function tick()
		local p = profile
		if p then
			bankText.Text =
				`{Format.short(Economy.tankBankAt(p, workspace:GetServerTimeNow()))} coins`
		end
	end

	return { render = render, tick = tick }
end

return Screen
