--!strict
-- Says where to fish: a small card over the water at the nearest throwing line the player may use (a part
-- tagged CastZone, whose +Z looks out to sea; on the islands only their own). It leaves once the player
-- stands on the line, where the HUD's text at the bottom of the screen explains the cast, and while a
-- line is out or a screen is open.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Floating = require(script.Parent.Parent.Ui.Floating)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Router = require(script.Parent.Parent.Ui.Router)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Parent.Ui.Theme)

local LOOK = 0.1 -- seconds between two looks at where the player stands
local FAR = 45 -- studs from the line where the card appears

local CastTip = {}

-- The point on the zone's line closest to the player, and how far away it is.
local function nearest(player: Player, from: Vector3): (BasePart?, Vector3, number)
	local best: BasePart?, spot, distance = nil, Vector3.zero, FAR
	for _, zone in CollectionService:GetTagged(CastZone.TAG) do
		if zone:IsA("BasePart") and CastZone.allows(player, zone) then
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
	local screen = player:WaitForChild("PlayerGui")
	local float = Floating.new("CastTip")
	local card = Kit.card({ AutomaticSize = Enum.AutomaticSize.XY, Parent = float.Holder })
	Kit.pad(16, 10).Parent = card
	Kit.list(Enum.FillDirection.Vertical, 2, Enum.HorizontalAlignment.Center).Parent = card
	Kit.text(
		"Fishing spot",
		20,
		{ TextColor3 = Theme.NAME, Font = Theme.DISPLAY, LayoutOrder = 1, Parent = card }
	)
	Kit.text("Walk to the edge to cast", 19, { LayoutOrder = 2, Parent = card })
	Kit.halo(card)

	local looked = 0
	local zone, spot, there = nil :: BasePart?, Vector3.zero, false
	RunService.RenderStepped:Connect(function()
		if State.phase ~= "Idle" or State.showing or Router.isOpen() then
			zone, looked = nil, 0
		elseif os.clock() - looked > LOOK then
			looked = os.clock()
			local char = player.Character
			zone = nil
			if char then
				zone, spot = nearest(player, char:GetPivot().Position)
			end
			there = zone ~= nil and CastZone.playerNear(player)
		end
		if not zone or there then
			float.Holder.Visible = false
			return
		end
		-- an interact card or the tutorial is already saying something
		local busy = screen:FindFirstChild("PromptBubble") or screen:FindFirstChild("Tutorial")
		if busy then
			float.Holder.Visible = false
			return
		end
		local at = spot + zone.CFrame.LookVector * -4 + Vector3.new(0, 1, 0)
		local camera = workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.zero
		local p = if camera then camera:WorldToViewportPoint(at) else Vector3.zero
		-- only where it belongs: held inside the screen edge it would lie over the buttons. On a phone (same
		-- test as Controllers/Hud) the menu and Run reach further in, and the card is wider for its screen.
		local phone = (UserInputService.TouchEnabled and view.X / view.Y >= 1.6) or view.Y < 480
		local left, right = if phone then 0.38 else 0.14, if phone then 0.7 else 0.86
		if
			p.Z <= 0
			or p.X < view.X * left
			or p.X > view.X * right
			or p.Y < view.Y * 0.24
			or p.Y > view.Y * 0.9
		then
			float.Holder.Visible = false
			return
		end
		float.place(at)
	end)
end

return CastTip
