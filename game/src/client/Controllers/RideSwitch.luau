--!strict
-- A test button under Run that switches between the two versions of the catch: both at once ("Ride: first")
-- or reel first, then steer ("Ride: two parts"). Only for the owner and in Studio; the server decides who
-- may (Systems/Fishing) and keeps the choice in the attribute "TwoPartRide". The new one is the default; button
-- and first version go once Kiel is happy with it.

local Players = game:GetService("Players")

local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

local Actions = require(script.Parent.Parent.Actions)
local Kit = require(script.Parent.Parent.Ui.Kit)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Parent.Ui.Theme)

local RideSwitch = {}

function RideSwitch.start()
	local player = Players.LocalPlayer :: Player
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("Hud")
	local button = Kit.make("TextButton", {
		Name = "RideSwitch",
		Text = "",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 68),
		Size = UDim2.fromOffset(118, 58),
		BackgroundColor3 = Theme.PAPER,
		BackgroundTransparency = Theme.GLASS,
		Visible = false,
		Parent = hud,
	}, {
		Kit.corner(18),
		Kit.stroke(3),
		Kit.text("Ride", 22, {
			Font = Theme.DISPLAY,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.34),
		}),
	})
	local which = Kit.text("", 15, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.74),
		Parent = button,
	})
	Kit.halo(button)
	local function update()
		local two = player:GetAttribute("TwoPartRide")
		button.Visible = two ~= nil and not State.showing
		which.Text = if two then "New: two parts" else "First version"
		button.BackgroundColor3 = if two then Theme.ORANGE1 else Theme.PAPER
		button.BackgroundTransparency = if two then Theme.PRESSED else Theme.GLASS
	end
	Kit.pressable(button, function()
		Actions.send(Remotes.RideSwitch)
	end)
	player:GetAttributeChangedSignal("TwoPartRide"):Connect(update)
	State.ShowChanged:Connect(update)
	update()
end

return RideSwitch
