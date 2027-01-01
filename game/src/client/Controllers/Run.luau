--!strict
-- Running: hold Shift on a keyboard; tap the Run button (touch, mouse) or press the left stick
-- (gamepad) to switch it on and off. Walking is a little quicker than Roblox's default too.
-- The character belongs to its player, so the speed is set here; nothing in the game pays for distance.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Kit = require(script.Parent.Parent.Ui.Kit)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Parent.Ui.Theme)

local BLUE = Color3.fromHex("2f93f5")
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
	button.BackgroundColor3 = if on then Theme.ORANGE2 else BLUE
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
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("Hud") :: ScreenGui
	-- a round blue button left of Roblox's jump button; without one (keyboard) it is in the corner
	button = Kit.make("TextButton", {
		Name = "Run",
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = BLUE,
		AutoButtonColor = false,
		Parent = hud,
	}, {
		Kit.corner(100),
		Kit.stroke(3, Color3.fromHex("14284f")),
	})
	local icon = if Canvas.has("v3-run") then "v3-run" else nil
	local word = Kit.title("Run", 22, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = icon == nil,
		Parent = button,
	})
	local function placeButton()
		local size = hud.AbsoluteSize
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local small = math.min(size.X, size.Y) <= 500 -- the jump button is 70 px there, else 120
		local d = if touch then (if small then 56 else 100) else 72
		button.Size = UDim2.fromOffset(d, d)
		button.Position = if not touch
			then UDim2.new(1, -56, 1, -56)
			elseif small then UDim2.new(1, -112, 1, -107) -- up and left of it: beside it is the Bag
			else UDim2.new(1, -240, 1, -150)
		word.TextSize = d * 0.34
		local old = button:FindFirstChild("Icon")
		if old then
			old:Destroy()
		end
		if icon then
			Canvas.fit(Canvas.on(button), icon, d / 2, d / 2, d * 0.72, d * 0.72).Name = "Icon"
		end
	end
	placeButton()
	hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeButton)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placeButton)
	Kit.pressable(button, toggle)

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
