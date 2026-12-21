--!strict
-- Talking to a stall keeper: their name on the sign, one line of chat on a paper card, and a
-- plank button for each thing they can do for you. args = { npc = key in shared/Data/Npcs }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Widgets = require(script.Parent.Parent.Ui.Widgets)
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)

local T = Theme.T
local S = Theme.S

local Screen = {}
Screen.title = "Hello!"
Screen.size = "small"

function Screen.build(ctx)
	local npc = Npcs[ctx.args and ctx.args.npc or ""]
	if not npc then
		ctx.close()
		return {}
	end
	ctx.setTitle(npc.name)

	Kit.list(Enum.FillDirection.Vertical, S.gap * 1.6, Enum.HorizontalAlignment.Center).Parent =
		ctx.body
	local card = Kit.card({
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		Parent = ctx.body,
	})
	Kit.pad(S.pad * 1.4, S.pad).Parent = card
	Kit.list(Enum.FillDirection.Vertical, 4).Parent = card
	Kit.text(npc.role, T.caption, { TextColor3 = Theme.INK2, LayoutOrder = 1, Parent = card })
	Kit.text(npc.lines[math.random(#npc.lines)], T.body, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		Parent = card,
	})

	for i, choice in npc.choices do
		local b = Widgets.button(choice.label, choice.style or "grey", 400, S.btn)
		b.LayoutOrder = 1 + i
		b.Parent = ctx.body
		Kit.pressable(b, function()
			if choice.screen then
				ctx.open(choice.screen, choice.args)
			else
				ctx.close()
			end
		end)
	end
	return {}
end

return Screen
