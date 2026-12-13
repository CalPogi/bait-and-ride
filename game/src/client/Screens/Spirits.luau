--!strict
-- Spirits (Brain/Design/Spirits.md): the seven companions, each with one perk. Buy-only with
-- pearls; owned ones show "Owned" and open the Bag's Spirits tab, where they are equipped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Catalog = require(script.Parent.Parent.Ui.Catalog)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local T, S = Theme.T, Theme.S

local Screen = {}
Screen.title = "Spirits"
Screen.padTop = 62 -- tab row on the left starts right under the top beam (board 4.8)

function Screen.build(ctx)
	local body = ctx.body
	local bar = Kit.make(
		"Frame",
		{ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, W.TAB_H), Parent = body }
	)
	local slotsText = Kit.text("", T.body, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Parent = bar,
	})
	local wallet, amount = W.wallet("pearl")
	wallet.AnchorPoint = Vector2.new(1, 0)
	wallet.Position = UDim2.fromScale(1, 0)
	wallet.Parent = bar

	local host = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, W.TAB_H + 8),
		Size = UDim2.new(1, 0, 1, -(W.TAB_H + 8) - Catalog.TIP_SPACE),
		Parent = body,
	})
	local grid = W.grid(Catalog.CELL_WIDE, 16, 2)
	grid.Parent = host
	local tipBar = Catalog.tip(
		"Spirits float beside you and each gives one perk. <b>Buy them with pearls</b> from the Store or your rewards."
	)
	tipBar.AnchorPoint = Vector2.new(0.5, 1)
	tipBar.Position = UDim2.new(0.5, 0, 1, Catalog.TIP_DROP)
	tipBar.Parent = body

	local function render(p: Profile)
		amount.Text = Format.short(p.pearls)
		local slots = Spirits.slots(p.rebirths)
		slotsText.Text = `Equipped {#p.spiritsEquipped} / {slots}  ·  equip them in your Bag`
		for _, c in grid:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, s in Spirits.list do
			local owned = p.spirits[s.id] == true
			local equipped = table.find(p.spiritsEquipped, s.id) ~= nil
			local card, slot = W.card({
				tier = s.rarity,
				icon = s.id,
				name = s.name,
				meta = s.text,
				pill = if equipped then "EQUIPPED" else nil,
				pillColor = Color3.fromHex("7ee87f"),
			})
			card.LayoutOrder = i
			card.Parent = grid
			if owned then
				W.fill(W.owned("Owned", nil, S.btnSm + 4), slot)
				card.Activated:Connect(function()
					ctx.open("Bag", { tab = "Spirits" })
				end)
			else
				local b
				local afford = p.pearls >= s.pearls
				b = W.button(
					tostring(s.pearls),
					if afford then "green" else "locked",
					nil,
					S.btnSm + 4,
					"pearl"
				)
				Kit.pressable(b, function()
					Actions.send(Remotes.BuySpirit, s.id)
				end)
				W.fill(b, slot)
			end
		end
	end

	return { render = render }
end

return Screen
