--!strict
-- Running: hold Shift on a keyboard; tap the Run button (touch) or press the left stick (gamepad) to switch
-- it on and off. The round Run and Jump buttons are for touch screens only (Kiel, 2027-01-02); Jump is drawn
-- over Roblox's own button. Walking is a little quicker than Roblox's default too.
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

local FOV, FOV_RUN = 70, 78

local Run = {}

local held, toggled = false, false
local wide = false -- the view
local button: TextButton
local faces: { [string]: ImageLabel } = {} -- of the Run button: off and on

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
	if faces.on then
		faces.on.Visible, faces.off.Visible = on, not on
	end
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
	button = Kit.make("TextButton", {
		Name = "Run",
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Parent = hud,
	})
	local function touch(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	local function draw(on: GuiObject, d: number, icon: string, wide: number)
		for _, child in on:GetChildren() do
			if child:IsA("ImageLabel") then
				child:Destroy()
			end
		end
		local s = Canvas.on(on)
		local off = Canvas.fit(s, "v3-round", d / 2, d / 2, d, d)
		local lit = if icon == "v3-run"
			then Canvas.fit(s, "v3-round-on", d / 2, d / 2, d, d)
			else nil
		Canvas.fit(s, icon, d / 2, d / 2, d * wide, d * wide)
		if lit then
			faces = { off = off, on = lit }
			apply()
		end
	end
	local function placeButton()
		button.Visible = touch() and not State.showing
		if not touch() and toggled then
			toggle() -- its button is gone, so it could not be switched off
		end
		local size = hud.AbsoluteSize
		local small = math.min(size.X, size.Y) <= 500 -- Roblox's jump button is 70 px there, else 120
		local d = if small then 56 else 100
		button.Size = UDim2.fromOffset(d, d)
		button.Position = if small
			then UDim2.new(1, -112, 1, -107) -- up and left of it: beside it is the Bag
			else UDim2.new(1, -240, 1, -150)
		draw(button, d, "v3-run", 0.74)
	end
	-- Roblox makes its jump button again after every respawn
	local function dress(roblox: Instance)
		if roblox.Name ~= "JumpButton" or not roblox:IsA("ImageButton") then
			return
		end
		local function paint()
			local d = roblox.AbsoluteSize.X
			if d > 0 then
				roblox.ImageTransparency = 1
				draw(roblox, roblox.Size.X.Offset, "v3-jump", 0.6)
			end
		end
		roblox:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
		paint()
	end
	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.DescendantAdded:Connect(dress)
	for _, one in playerGui:GetDescendants() do
		dress(one)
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
		button.Visible = touch() and not on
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
