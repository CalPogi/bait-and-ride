--!strict
-- Says where to fish and how: a small card over the water at the nearest throwing line (a part tagged
-- CastZone, whose +Z looks out to sea). From a distance it names the spot; on the line it explains the
-- cast. It leaves while a line is out or a screen is open.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Floating = require(script.Parent.Parent.Ui.Floating)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Router = require(script.Parent.Parent.Ui.Router)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Parent.Ui.Theme)

local FAR = 45 -- studs from the line where the card appears

local CastTip = {}

-- The point on the zone's line closest to the player, and how far away it is.
local function nearest(from: Vector3): (BasePart?, Vector3, number)
	local best: BasePart?, spot, distance = nil, Vector3.zero, FAR
	for _, zone in CollectionService:GetTagged(CastZone.TAG) do
		if zone:IsA("BasePart") then
			local p = zone.CFrame:PointToObjectSpace(from)
			local half = zone.Size.X / 2
			local on = zone.CFrame * Vector3.new(math.clamp(p.X, -half, half), 0, 0)
			local d = (on - from).Magnitude
			if d < distance then
				best, spot, distance = zone, on, d
			end
		end
	end
	return best, spot, distance
end

function CastTip.start()
	local player = Players.LocalPlayer :: Player
	local float = Floating.new("CastTip")
	local card = Kit.card({ AutomaticSize = Enum.AutomaticSize.XY, Parent = float.Holder })
	Kit.pad(16, 10).Parent = card
	Kit.list(Enum.FillDirection.Vertical, 2, Enum.HorizontalAlignment.Center).Parent = card
	local title = Kit.text(
		"",
		20,
		{ TextColor3 = Theme.ORANGE2, Font = Theme.DISPLAY, LayoutOrder = 1, Parent = card }
	)
	local line = Kit.text("", 19, { LayoutOrder = 2, Parent = card })

	RunService.RenderStepped:Connect(function()
		local char = player.Character
		local zone, spot = nil :: BasePart?, Vector3.zero
		if char and State.phase == "Idle" and not Router.isOpen() then
			zone, spot = nearest(char:GetPivot().Position)
		end
		if not zone then
			float.Holder.Visible = false
			return
		end
		if CastZone.playerNear(player) then
			title.Text = "Ready to fish"
			line.Text = "Hold the hook button, then let go to cast"
		else
			title.Text = "Fishing spot"
			line.Text = "Walk to the edge to cast"
		end
		float.place(spot + zone.CFrame.LookVector * -5 + Vector3.new(0, 6, 0))
	end)
end

return CastTip
