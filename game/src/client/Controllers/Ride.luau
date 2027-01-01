--!strict
-- Runs a catch on the player's screen: starts the show when they begin to cast, passes on what the server
-- says, reads the steering and the reel, and gives the camera and the character back at the end.
-- What is seen is in Ride/Show, the rules are in shared/Fight, and the server has the last word.
--
-- The character itself is hidden and moved along with the ride, so other players and streaming follow.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Catch = require(ReplicatedStorage.Shared.Catch)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)

local Actions = require(script.Parent.Parent.Actions)
local Fight = require(ReplicatedStorage.Shared.Fight)
local Pilot = require(script.Parent.Parent.Ride.Pilot)
local RideHud = require(script.Parent.Parent.Ride.RideHud)
local Show = require(script.Parent.Parent.Ride.Show)
local State = require(script.Parent.Parent.State)

local STEP = "BaitAndRideShow"
local FADE_IN, FADE_OUT = 0.22, 0.35
local ANSWER = 10 -- seconds to wait for the server after a ride

type Body = {
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	home: CFrame,
	view: CFrame,
	jump: number,
	jumpPower: number,
	parts: { any },
}

local Ride = {}
-- The tutorial stops the ride to explain something: it may set this to hold the clock.
Ride.beforeStep = nil :: ((dt: number) -> ())?

local player = Players.LocalPlayer :: Player
local body: Body? = nil
local landing: { any }? = nil -- the catch, waiting for its card
local ending: number? = nil -- when the fade to the dock began
local clearing: number? = nil -- when the fade back began
local asked: number? = nil -- when the ride was sent to the server
local wasReeling = false
local pilot: any = nil
local fingers: { InputObject } = {} -- on the screen, the last one last

-- How far from the lane's zero the middle of a throwing line lies. Ride/Show and shared/Fight count from there.
local LINE_AT = 249

-- The lane straight out from the throwing line the player stands at: -Z out to sea. An island may reach
-- farther out than another: its lane starts with its dock, and the sea stays the same length for everyone.
local function laneOf(pos: Vector3): CFrame
	local best, distance = nil :: BasePart?, math.huge
	for _, zone in game:GetService("CollectionService"):GetTagged(CastZone.TAG) do
		if zone:IsA("BasePart") and CastZone.allows(player, zone) then
			local d = (zone.Position - pos).Magnitude
			if d < distance then
				best, distance = zone, d
			end
		end
	end
	local out = if best then best.Position else pos
	local flat = Vector3.new(out.X, 0, out.Z)
	local way = if flat.Magnitude > 1 then flat.Unit else -Vector3.zAxis
	local zero = if best then way * (flat.Magnitude - LINE_AT) else Vector3.zero
	return CFrame.lookAt(zero, zero + way)
end

-- -1 left to 1 right: the keys, the half of the screen that is pressed (the last finger wins), or the
-- stick of a gamepad. There is no thumbstick on the screen during a catch.
local function steer(): number
	local x = 0
	if
		UserInputService:IsKeyDown(Enum.KeyCode.D)
		or UserInputService:IsKeyDown(Enum.KeyCode.Right)
	then
		x += 1
	end
	if
		UserInputService:IsKeyDown(Enum.KeyCode.A)
		or UserInputService:IsKeyDown(Enum.KeyCode.Left)
	then
		x -= 1
	end
	local camera = workspace.CurrentCamera
	if x ~= 0 or not camera then
		return x
	end
	local middle = camera.ViewportSize.X / 2
	local finger = fingers[#fingers]
	if finger then
		return if finger.Position.X < middle then -1 else 1
	end
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		return if UserInputService:GetMouseLocation().X < middle then -1 else 1
	end
	for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if input.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(input.Position.X) > 0.15 then
			return math.clamp(input.Position.X * 1.15, -1, 1)
		end
	end
	return 0
end

-- Any press, for "Pull!".
local function pressing(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.Space)
		or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
		or #fingers > 0
end

Ride.steer = steer

local function hide(b: Body, on: boolean)
	for _, p in b.parts do
		p.LocalTransparencyModifier = if on then 1 else 0
	end
end

-- Back on the dock, behind the fade.
local function giveBack()
	RunService:UnbindFromRenderStep(STEP)
	Show.stop()
	local b = body
	body = nil
	local camera = workspace.CurrentCamera
	if b then
		hide(b, false)
		if b.root.Parent then
			b.root.CFrame = b.home
			b.root.AssemblyLinearVelocity = Vector3.zero
			b.root.AssemblyAngularVelocity = Vector3.zero
		end
		b.humanoid.JumpHeight, b.humanoid.JumpPower = b.jump, b.jumpPower
		b.humanoid.PlatformStand = false
		b.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		if camera then
			camera.CFrame = b.view
		end
	end
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
	ContextActionService:UnbindAction(STEP)
	ProximityPromptService.Enabled = true
	GuiService.TouchControlsEnabled = true
	table.clear(fingers)
end

-- Fades to the dock, then shows the card of the fish that was caught.
local function finish()
	if not ending then
		ending = os.clock()
	end
end

local function atDock()
	giveBack()
	RideHud.open(false)
	RideHud.fadeOnly(1)
	ending, asked = nil, nil
	clearing = os.clock()
	State.setShowing(false)
	local item = landing
	landing = nil
	if item then
		State.land(item[1], item[2], item[3], item[4])
	end
end

local function frame(dt: number)
	local b = body
	if not b then
		return
	end
	local e = ending
	if e then
		local k = (os.clock() - e) / FADE_IN
		if k >= 1 then
			atDock()
			return
		end
	end
	local before = Ride.beforeStep
	if before then
		before(dt)
	end
	local side, pulling = steer(), pressing()
	if RunService:IsStudio() and player:GetAttribute("TestPilot") then
		local f = Show.fight()
		if side ~= 0 and f and #f.log > 0 then
			player:SetAttribute("TestPilot", nil) -- somebody is really playing: they steer
		elseif f and #f.log > 0 and not f.over then
			pilot = pilot or Pilot.new(Fight, { seed = 7, late = 0.16, dodge = 0.65 })
			side, pulling = (pilot :: any)(f)
			local m = f.log[#f.log] -- "worn" and "away" lose the fish while reeling, to see how that looks
			local how = player:GetAttribute("TestPilot")
			if m.part == "reel" and how == "worn" then
				side = m.side
			elseif m.part == "reel" and how == "away" then
				side = 0
			end
		else
			pilot = nil
			pulling = os.clock() % 0.5 < 0.25 -- answers every "Pull!"
		end
	end
	Show.step(dt, side, pulling, pulling and not wasReeling)
	wasReeling = pulling
	if e then
		RideHud.sheet("fade", (os.clock() - e) / FADE_IN)
	end
	hide(b, true)
	b.humanoid.PlatformStand = true
	b.root.CFrame = Show.where() or b.home
	b.root.AssemblyLinearVelocity = Vector3.zero
	b.root.AssemblyAngularVelocity = Vector3.zero
	if asked and os.clock() - asked > ANSWER and not landing then
		asked = nil
		Show.lost("away")
	end
end

local function begin()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = workspace.CurrentCamera
	if body or not (character and humanoid and camera and root and root:IsA("BasePart")) then
		return
	end
	local p = State.profile
	Show.lane = laneOf(root.Position)
	Show.profile = p
	if p then
		for name in p.seen do
			Show.seen[name] = true
		end
	end
	local stand = root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0)
	-- the player looks out over the water from now on
	local _, yaw = Show.lane:ToEulerAnglesYXZ()
	local home = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	if not Show.begin(character, stand) then
		Actions.reel()
		return
	end
	local parts: { any } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			table.insert(parts, d)
		end
	end
	body = {
		character = character,
		root = root,
		humanoid = humanoid,
		home = home,
		view = camera.CFrame,
		jump = humanoid.JumpHeight,
		jumpPower = humanoid.JumpPower,
		parts = parts,
	}
	humanoid.JumpHeight, humanoid.JumpPower = 0, 0 -- also takes the jump button off a phone's screen
	ProximityPromptService.Enabled = false
	GuiService.TouchControlsEnabled = false -- no thumbstick: the halves of the screen steer
	landing, ending, clearing, asked, wasReeling = nil, nil, nil, nil, true
	table.clear(fingers)
	RideHud.sheet("fade", 0)
	State.setShowing(true)
	ContextActionService:BindAction(STEP, function(_, state)
		if state == Enum.UserInputState.Begin then
			Show.skip()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonY)
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 10, frame)
	-- a full bag, or a step off the line: the server never starts the cast, thrown already or not
	local mine = body
	task.delay(2, function()
		if body == mine and State.phase == "Idle" and Show.fight() == nil then
			Actions.reel()
			finish()
		end
	end)
end

local function onPhase(phase: Types.FishingPhase, data: { [string]: any })
	if not body then
		-- hooked, but the character was reset meanwhile: give the fish up, or the server waits for the ride
		if phase == "Towing" then
			Actions.send(Remotes.RideEnd, Fight.pack({ 0, Fight.code(0, false) }))
		end
		return
	end
	if phase == "Waiting" then
		Show.landed(data.distanceM or 0, data.perfect == true)
	elseif phase == "Bite" then
		Show.bite()
	elseif phase == "Towing" then
		Show.towing(data.level, data.seed, data.tire, data.rarity)
	elseif phase == "Idle" then
		if data.lost then
			asked = nil
			Show.lost(data.lost)
		elseif Show.fight() == nil then
			finish() -- reeled in, or missed the bite
		end
	end
end

function Ride.start()
	State.listen()
	-- the jump home after a catch loads the map back in, and Roblox's box for that flashed behind the fish card
	GuiService:SetGameplayPausedNotificationEnabled(false)
	RideHud.build(Show.skip)
	Show.onSeen = function(name)
		Actions.send(Remotes.Seen, name)
	end
	Show.onRideEnd = function(presses)
		asked = os.clock()
		Actions.send(Remotes.RideEnd, presses)
	end
	Show.onCard = finish
	Show.onLost = finish

	Actions.Charging:Connect(begin)
	Actions.Threw:Connect(function(power: number)
		if body then
			local p = State.profile
			local rod = p and Gear.rodById[p.rodId]
			local distance, perfect = Catch.distance(power, if rod then rod.reachKm else 1)
			Show.letgo(power, distance, perfect)
		end
	end)
	Actions.Hooked:Connect(function()
		if body then
			Show.hook()
		end
	end)
	State.PhaseChanged:Connect(onPhase)
	State.Notice:Connect(function()
		if body and State.phase == "Idle" and Show.now() == "charge" then
			finish()
		end
	end)
	State.Caught:Connect(function(item, value, isNew, isBest)
		if body then
			landing = { item, value, isNew, isBest }
			asked = nil
			Show.caught(item, isBest == true and not isNew)
		else
			State.land(item, value, isNew, isBest)
		end
	end)
	player.CharacterRemoving:Connect(function()
		if body then
			Show.quit()
			Actions.reel() -- a line still in the water; the server ignores it after a hook
			atDock()
		end
	end)
	-- Roblox does not point the camera at a new character while the ride has the camera: a reset during a
	-- cast left it at the dock.
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		local camera = workspace.CurrentCamera
		if humanoid and camera and player.Character == character and not body then
			camera.CameraSubject = humanoid :: Humanoid
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.Touch and body and not processed then
			table.insert(fingers, input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local i = table.find(fingers, input)
		if i then
			table.remove(fingers, i)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local c = clearing
		if c then
			local k = (os.clock() - c) / FADE_OUT
			RideHud.fadeOnly(1 - k)
			if k >= 1 then
				clearing = nil
			end
		end
	end)
end

return Ride
