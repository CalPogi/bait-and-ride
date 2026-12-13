--!strict
-- Claim your plot (board 4.1). Opens on join until the player has a plot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Actions = require(script.Parent.Parent.Actions)

local T = Theme.T

local Screen = {}
Screen.title = "Your Plot"
Screen.size = "small"

function Screen.build(ctx)
	local body = ctx.body
	local col = Kit.make(
		"Frame",
		{ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = body },
		{
			Kit.list(Enum.FillDirection.Vertical, 10, Enum.HorizontalAlignment.Center),
		}
	)
	local colLayout = col:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	colLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	Kit.title("This island is free!", T.display + 8, nil, { LayoutOrder = 1, Parent = col })
	local sub = W.tag("Claim it for your own aquarium house and dock.", 34, {
		Size = UDim2.new(1, -20, 0, 34),
		LayoutOrder = 2,
		Parent = col,
	})
	local subLabel = sub:FindFirstChild("Label") :: TextLabel
	subLabel.TextSize = T.label
	local perks = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 128),
		LayoutOrder = 3,
		Parent = col,
	}, {
		Kit.make("UIGridLayout", {
			CellSize = UDim2.new(1 / 3, -8, 1, 0),
			CellPadding = UDim2.fromOffset(12, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, perk in
		{
			{ "pass-tank-slots", "Aquarium" },
			{ "ui-cast", "Private dock" },
			{ "coins-pouch", "Idle coins" },
		}
	do
		local card = W.woodCard({ LayoutOrder = i, Parent = perks })
		Kit.icon(perk[1], 84, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			ZIndex = 2,
			Parent = card,
		})
		W.tag(perk[2], 30, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.new(1, -14, 0, 30),
			ZIndex = 3,
			Parent = card,
		})
	end
	local claim = W.button("Claim plot", "orange", 380, 66, "bw-ico-unlock")
	claim.LayoutOrder = 4
	claim.Parent = col
	local l = claim:FindFirstChild("Label", true) :: TextLabel
	l.TextSize = T.display
	Kit.pressable(claim, function()
		Actions.send(Remotes.ClaimPlot)
	end)
	local player = Players.LocalPlayer :: Player
	local conn
	conn = player:GetAttributeChangedSignal("Plot"):Connect(function()
		conn:Disconnect()
		ctx.close()
	end)
	return {}
end

return Screen
