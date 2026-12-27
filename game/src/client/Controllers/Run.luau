--!strict
-- Running: hold Shift on a keyboard; tap the Run button (touch, mouse) or press the left stick
-- (gamepad) to switch it on and off. Walking is a little quicker than Roblox's default too.
-- The character belongs to its player, so the speed is set here; nothing in the game pays for distance.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Kit = require(script.Parent.Parent.Ui.Kit)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Parent.Ui.Theme)

local FOV, FOV_RUN = 70, 78

local Run = {}

local held, toggled = false, false
local wide = false
local button: TextButton

local function humanoid(): Humanoid?
	local char = (Players.LocalPlayer :: Player).Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function apply()
	local on = held or toggled
	local hum = humanoid()
	if hum then
		hum.WalkSpeed = if on then Config.RUN_SPEED else Config.WALK_SPEED
	end
	button.BackgroundColor3 = if on then Theme.ORANGE1 else Theme.PAPER
	button.BackgroundTransparency = if on then Theme.PRESSED else Theme.GLASS
end

local function toggle()
	toggled = not toggled
	apply()
end

local function action(context: Instance, name: string, key: Enum.KeyCode): InputAction
	local a = Kit.make("InputAction", { Name = name, Parent = context })
	Kit.make("InputBinding", { KeyCode = key, Parent = a })
	return a
end

function Run.start()
	local player = Players.LocalPlayer :: Player
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("Hud")
	button = Kit.make("TextButton", {
		Name = "Run",
		Text = "",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Size = UDim2.fromOffset(78, 58),
		BackgroundColor3 = Theme.PAPER,
		BackgroundTransparency = Theme.GLASS,
		Parent = hud,
	}, {
		Kit.corner(18),
		Kit.stroke(3),
		Kit.text("Run", 22, {
			Font = Theme.DISPLAY,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.36),
		}),
	})
	local hint = Kit.text("", 13, {
		TextColor3 = Theme.INK,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.76),
		Parent = button,
	})
	Kit.halo(button)
	Kit.pressable(button, toggle)
	local function relabel()
		local p = UserInputService.PreferredInput
		hint.Text = if p == Enum.PreferredInput.Touch
			then "tap"
			elseif p == Enum.PreferredInput.Gamepad then "L3"
			else "Shift"
	end
	relabel()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(relabel)

	local context = Kit.make("InputContext", { Name = "RunContext" })
	local hold = action(context, "RunHold", Enum.KeyCode.LeftShift)
	local press = action(context, "RunToggle", Enum.KeyCode.ButtonL3)
	context.Parent = player:WaitForChild("PlayerGui")
	hold.Pressed:Connect(function()
		held = true
		apply()
	end)
	hold.Released:Connect(function()
		held = false
		apply()
	end)
	press.Pressed:Connect(toggle)

	-- the catch fills the screen
	State.ShowChanged:Connect(function(on)
		button.Visible = not on
	end)

	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid")
		apply()
	end)
	apply()

	-- a slightly wider view while actually running
	RunService.Heartbeat:Connect(function()
		local hum = humanoid()
		local fast = (held or toggled) and hum ~= nil and hum.MoveDirection.Magnitude > 0.1
		local camera = workspace.CurrentCamera
		if fast ~= wide and camera and not State.showing then
			wide = fast
			TweenService
				:Create(camera, Theme.SLIDE, { FieldOfView = if fast then FOV_RUN else FOV })
				:Play()
		end
	end)
end

return Run
