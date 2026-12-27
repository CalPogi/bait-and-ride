--!strict
-- A new player's first catch, one card at a time: claim the island, walk to the line, cast, hook, ride,
-- place the fish. Every step is finished by doing it. During the first ride the clock stops while a card
-- explains something, and runs on as soon as the player does it. "Skip" ends it for good; the server keeps
-- that it was seen (profile.seen.tutorial). No arrows: a ring of light marks the spot to walk to.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Fight = require(ReplicatedStorage.Shared.Fight)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Actions = require(script.Parent.Parent.Actions)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Ride = require(script.Parent.Ride)
local Router = require(script.Parent.Parent.Ui.Router)
local Show = require(script.Parent.Parent.Ride.Show)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Parent.Ui.Theme)

local Tutorial = {}

local player = Players.LocalPlayer :: Player
local running = false
local gui: ScreenGui
local card: any
local ui: { [string]: any } = {}
local onButton: () -> () = function() end
local shownText = ""
local marker: Part? = nil

-- What the ride has explained so far, and what is on the card right now.
local told: { [string]: boolean } = {}
type Lesson = { title: string, text: string, done: () -> boolean, least: number }
local lesson: Lesson? = nil
local lessonAt = 0

local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
local function pad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

local function say(title: string?, text: string?, button: string?)
	if not title then
		card.Visible = false
		shownText = ""
		return
	end
	local key = title .. (text or "")
	ui.title.Text = title
	ui.text.Text = text or ""
	ui.button.Visible = button ~= nil
	ui.buttonText.Text = button or ""
	card.Visible = true
	if key ~= shownText then
		shownText = key
		Kit.pop(card)
	end
end

-- Turns the camera so that the player sees where to go.
local function face(at: Vector3)
	local camera, character = workspace.CurrentCamera, player.Character
	if camera and character then
		local from = character:GetPivot().Position
		local way = (at - from) * Vector3.new(1, 0, 1)
		if way.Magnitude > 1 then
			camera.CFrame = CFrame.lookAt(from - way.Unit * 12 + Vector3.new(0, 6, 0), from)
		end
	end
end

-- During the ride the card stands to the right, so it hides nothing that it talks about.
local function place(riding: boolean)
	card.AnchorPoint = if riding then Vector2.new(1, 0.5) else Vector2.new(0.5, 0)
	card.Position = if riding then UDim2.new(1, -24, 0.5, 0) else UDim2.fromScale(0.5, 0.25)
	card.Size = UDim2.fromOffset(if riding then 470 else 620, 0)
end

local function mark(at: Vector3?)
	if not at then
		if marker then
			marker:Destroy()
			marker = nil
		end
		return
	end
	local p = marker
	if not p then
		p = Kit.make("Part", {
			Name = "TutorialSpot",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(14, 7, 7),
			Color = Theme.GOLD,
			Material = Enum.Material.Neon,
			Transparency = 0.75,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = workspace,
		})
		marker = p
		face(at)
	end
	local q = p :: Part
	local wide = 6.5 + 0.8 * math.sin(os.clock() * 3)
	q.Size = Vector3.new(14, wide, wide)
	q.CFrame = CFrame.new(at + Vector3.new(0, 6, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	-- never a yellow screen when the camera passes through it
	local camera = workspace.CurrentCamera
	local off = if camera then camera.CFrame.Position - at else Vector3.one * 99
	q.LocalTransparencyModifier = 1
		- math.clamp((off * Vector3.new(1, 0, 1)).Magnitude / 6 - 1, 0, 1)
end

-- The nearest throwing line of the player's own.
local function line(from: Vector3): Vector3?
	local best, distance = nil :: Vector3?, math.huge
	for _, zone in CollectionService:GetTagged(CastZone.TAG) do
		if zone:IsA("BasePart") and CastZone.allows(player, zone) then
			local d = (zone.Position - from).Magnitude
			if d < distance then
				best, distance = zone.Position, d
			end
		end
	end
	return best
end

local function stop()
	if not running then
		return
	end
	running = false
	lesson = nil
	Ride.beforeStep = nil
	Show.hold = false
	mark(nil)
	gui:Destroy()
	Actions.send(Remotes.Seen, "tutorial")
end

-- ---- the first ride ----
local function teach(name: string, title: string, text: string, done: () -> boolean, least: number?)
	if told[name] or lesson then
		return
	end
	told[name] = true
	lesson = { title = title, text = text, done = done, least = least or 0.7 }
	lessonAt = os.clock()
	Show.hold = true
	place(true)
	say(title, text)
end

local function words(keys: string, stick: string, finger: string): string
	return if touch() then finger elseif pad() then stick else keys
end

local function duringRide()
	local l = lesson
	if l then
		if os.clock() - lessonAt > l.least and l.done() then
			lesson = nil
			Show.hold = false
			say(nil)
		end
		return
	end
	local stage, e, since = Show.now()
	if stage == "pull" then
		place(true)
		say(
			"Almost yours!",
			`When you see "Pull!", {words("press Space", "press R2", "tap the right side")}`
		)
		return
	elseif stage ~= "ride" or not e then
		say(nil)
		return
	end
	local f = Show.fight() :: Fight.Fight
	if since > 0.5 then
		teach(
			"reel",
			"Reel it in",
			words(
				"Hold Space, or the left mouse button, to reel.",
				"Hold R2 to reel.",
				"Hold the right side of the screen to reel."
			),
			Ride.reeling
		)
	end
	if not told.reel then
		return -- first things first
	end
	if e.part ~= "drag" and e.reel and e.T >= e.low and e.T <= e.high then
		teach(
			"gold",
			"Keep it in the gold",
			if e.part == "reel"
				then "While the line is in the gold, the fish comes closer to your island."
				else "While the line is in the gold, the fish gets tired. Its strength is the bar at the top.",
			function()
				return true
			end,
			3
		)
	end
	if e.part ~= "drag" and told.gold and e.T > e.high then
		teach(
			"red",
			"Too tight!",
			"Let go for a moment. If the line stays in the red, it snaps.",
			function()
				return not Ride.reeling()
			end
		)
	end
	if e.part == "reel" then
		if e.dashRun then
			teach(
				"run",
				"It is running!",
				"Let go until it calms down, then reel again.",
				function()
					return not Ride.reeling()
				end
			)
		end
		return -- the water comes later
	end
	if e.part == "drag" then
		teach(
			"drag",
			"Now it drags you!",
			words(
				"Only steer now, with A and D. Every hit takes a heart. Lose all three and it gets away.",
				"Only steer now, with the stick. Every hit takes a heart. Lose all three and it gets away.",
				"Only steer now, with the thumbstick. Every hit takes a heart. Lose all three and it gets away."
			),
			function()
				return math.abs(Ride.steer()) > 0.3
			end,
			1.5
		)
	elseif e.dashDir ~= 0 and not e.f then
		local way = if e.dashDir < 0 then "left" else "right"
		teach(
			"dash",
			`It is pulling {way}!`,
			words(
				`Hold {if e.dashDir < 0 then "A" else "D"} to steer {way} with it.`,
				`Push the stick {way} to steer with it.`,
				`Push the thumbstick {way} to steer with it.`
			),
			function()
				return Ride.steer() * e.dashDir > 0.3
			end
		)
	end
	for _, o in f.blocks do
		local ahead = o.r - e.r
		if
			ahead > 45
			and ahead < 95
			and not o.hit
			and math.abs(Fight.blockX(o, f.t) - e.x) < o.half + 2
		then
			teach(
				"block",
				"Look out!",
				words(
					"Steer around it with A and D.",
					"Steer around it with the stick.",
					"Steer around it with the thumbstick."
				),
				function()
					return math.abs(Ride.steer()) > 0.3
				end
			)
		end
	end
	for _, q in f.ramps do
		local ahead = q.base - e.r
		if ahead > 60 and ahead < 120 then
			teach(
				"ramp",
				"A ramp!",
				if e.part == "drag"
					then "Steer onto it. A jump pays coins."
					else "Steer onto it. A jump pays coins, and reeling in the air tires the fish faster.",
				function()
					return true
				end,
				3.2
			)
		end
	end
end

-- ---- on the dock ----
local caughtOne = false
local lostOne = false

local function onDock()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if Router.isOpen() or not root or not root:IsA("BasePart") then
		say(nil)
		mark(nil)
		return
	end
	place(false)
	local p = State.profile
	-- whoever sold that first fish needs another one for the tank
	if caughtOne and p and #p.tank + #p.bag > 0 then
		mark(nil)
		if #p.tank > 0 then
			say(
				"You are ready!",
				"Your fish earns coins while you play. Sell the rest, buy better rods, and cast further for rarer fish.",
				"Let's go"
			)
			ui.skip.Visible = false
			onButton = stop
		else
			say(
				"Put it in your aquarium",
				"A fish in your tank earns coins every second.",
				"Open my tank"
			)
			onButton = function()
				Router.open("Tank")
			end
		end
		return
	end
	if not player:GetAttribute("Plot") then
		say("Welcome to Bait & Ride!", "First you need an island. It is free.", "Pick my island")
		onButton = function()
			Router.open("Claim")
		end
		mark(nil)
		return
	end
	if not CastZone.playerNear(player) then
		local at = line(root.Position)
		mark(at)
		say("Go to your fishing spot", "Walk to the golden light at the end of your dock.")
		return
	end
	mark(nil)
	say(
		if lostOne then "So close! Try again" else "Cast your line",
		words(
			"Hold the left mouse button. Let go when the bar is in the gold.",
			"Hold R2. Let go when the bar is in the gold.",
			"Hold the text at the bottom. Let go when the bar is in the gold."
		)
	)
end

local function build()
	gui = Kit.make("ScreenGui", {
		Name = "Tutorial",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	})
	local scale = Kit.make("UIScale", { Parent = holder })
	local function fit()
		local size = gui.AbsoluteSize
		scale.Scale = math.clamp(size.Y / 900, 0.55, 1.4)
		holder.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	card = Kit.card({
		Size = UDim2.fromOffset(620, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.25),
		Radius = 24,
		Visible = false,
		Parent = holder,
	})
	Kit.pad(28, 20).Parent = card
	Kit.list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Center).Parent = card
	ui.title = Kit.text("", 38, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.NAME,
		LayoutOrder = 1,
		Parent = card,
	})
	ui.text = Kit.text("", 25, {
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = 2,
		Parent = card,
	})
	local button = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.ORANGE1,
		Size = UDim2.fromOffset(280, 62),
		LayoutOrder = 3,
		Parent = card,
	}, { Kit.corner(20), Kit.stroke(3), Kit.make("UIScale", {}) })
	ui.buttonText = Kit.title("", 30, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = button,
	})
	ui.button = button
	Kit.pressable(button, function()
		onButton()
	end)
	local skip = Kit.make("TextButton", {
		Text = "Skip tutorial",
		Font = Theme.BODY_HEAVY,
		TextSize = 20,
		TextColor3 = Theme.INK,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(190, 36),
		LayoutOrder = 4,
		Parent = card,
	}, { Kit.make("UIScale", {}) })
	Kit.pressable(skip, stop)
	ui.skip = skip
	Kit.halo(card)
end

local function run()
	if running then
		return
	end
	running = true
	build()
	Ride.beforeStep = function()
		if running then
			duringRide()
		end
	end
	State.Landed:Connect(function()
		caughtOne = true
	end)
	State.PhaseChanged:Connect(function(_, data)
		if data.lost then
			lostOne = true
		end
	end)
	State.ShowChanged:Connect(function()
		if running then
			lesson = nil
			Show.hold = false
			mark(nil)
			say(nil)
		end
	end)
	local last = 0
	RunService.Heartbeat:Connect(function()
		if not running or State.showing or os.clock() - last < 0.05 then
			return
		end
		last = os.clock()
		onDock()
	end)
end

function Tutorial.start()
	State.listen()
	local function check()
		local p = State.profile
		if p and not p.seen.tutorial then
			run()
		end
		return p ~= nil
	end
	if not check() then
		State.ProfileChanged:Once(function()
			check()
		end)
	end
end

-- Studio tests and a later "How to play" button.
Tutorial.run = run

return Tutorial
