--!strict
-- Opens one full-screen panel at a time (board section 4): the uploaded ui-panel frame (9-slice),
-- ribbon title, close button, blurred + dimmed game behind, HUD hidden. Screens live in
-- client/Screens; each returns { title, size?, build(ctx) -> { render?, tick?, refresh? } }.
-- A screen is rebuilt every time it opens, so it never shows stale state.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local State = require(script.Parent.Parent.State)

export type Screen = {
	render: ((profile: any) -> ())?,
	tick: (() -> ())?,
}

export type Ctx = {
	body: Frame,
	compact: boolean,
	args: any,
	close: () -> (),
	open: (name: string, args: any?) -> (),
	setTitle: (text: string) -> (),
}

export type ScreenModule = {
	title: string,
	size: string?, -- "full" (default) or "small"
	padTop: number?, -- content top inset (default PAD.top)
	-- true: the content area is the whole panel (0,0 – 1280×762), for screens laid out in panel
	-- units measured off their board (see Brain/Design/Shop board spec.md).
	fullPanel: boolean?,
	-- true: no Router frame, sign or close button. ctx.body is a 1672×941 canvas in board px (the size of
	-- the page-ref boards and the ui-match mocks); the screen draws everything with Ui/Canvas.
	canvas: boolean?,
	build: (ctx: Ctx) -> Screen,
}

-- One design size per panel kind on every device; the panel just scales. (A separate, shorter
-- "compact" size made screens overflow the frame on short windows.)
local SIZES = {
	full = Vector2.new(1280, 762),
	small = Vector2.new(660, 502),
}
-- Boardwalk frame (bw-panel, 1024×663): plank board with rope knots at the four corners only.
-- The slice sits exactly on the frame's inner edges (measured: x 56 / 968, y 68 / 609) so no
-- interior plank ends up in an edge slice (that showed as a seam). SliceScale per panel size keeps
-- the art near its native size, so the corner knots that reach past the slice barely stretch.
local SLICE = Rect.new(56, 68, 968, 609)
local SLICE_SCALE = { full = 0.8, small = 0.7 }
-- Content sits inside the plank frame and clear of the corner rope knots; the top leaves room
-- for the hanging title sign. Board 4.8 content runs from just under the top beam to just above
-- the bottom one (~686 of 762 px tall); at SliceScale 0.8 the beams are 45 / 54 / 43 px.
-- top: pages whose first row runs under the title sign start below it; pages with a tab row on
-- the left (Screen.padTop = Router.TABS_TOP) start right under the top beam, as on the board.
local PAD = { left = 58, top = 88, right = 58, bottom = 46 }
local SIGN_W = 500 -- bw-sign art is 723×392
local TITLE_SIZE = 78 -- board title text ≈ 2× the old 44
local TITLE_ICON = 88

-- Board PNGs (Brain/_attachments/page-ref-*.png) and where their outer frame sits, in board px.
-- That rect maps onto the 1280×762 panel (Studio overlay only).
local BOARD_FRAMES: { [string]: { size: Vector2, frame: Rect } } = {
	shop = { size = Vector2.new(1672, 941), frame = Rect.new(155, 93, 1515, 905) },
}

local Router = {}

local gui: ScreenGui? = nil
local dim: Frame
local host: Frame
local scaleObj: UIScale
local ribbonText: TextLabel
local titleIcon: ImageLabel
-- Icon on each screen's title sign (board section 4).
local TITLE_ICONS: { [string]: string } = {
	Shop = "bw-ico-shop",
	Surf = "bw-ico-surf",
	Store = "bw-ico-shop",
	Bag = "bw-ico-bag",
	Tank = "bw-ico-tank",
	Index = "bw-ico-index",
	Rebirth = "bw-ico-rebirth",
	Daily = "bw-ico-daily",
	Rewards = "bw-ico-rewards",
	Leaderboards = "bw-ico-trophy",
	Claim = "bw-ico-island",
	Spirits = "spirit-bubble-wisp",
	Draws = "bw-ico-draws",
}
local content: Frame
local blur: BlurEffect
local frameImg: ImageLabel? = nil
local current: { name: string, screen: Screen, size: string, canvas: boolean }? = nil
-- Canvas screens: one board-sized frame, scaled to fit the window (see ScreenModule.canvas).
local CANVAS = Vector2.new(1672, 941)
local canvasHost: Frame
local canvasScale: UIScale
local lastTick = 0

-- Title text as big as the board's, shrunk only when icon + text would overrun the sign plank.
local function fitTitle()
	local maxW = SIGN_W * 0.8 - (if titleIcon.Visible then TITLE_ICON + 8 else 0)
	local size = TITLE_SIZE
	while size > 40 do
		local w =
			TextService:GetTextSize(ribbonText.Text, size, Theme.DISPLAY, Vector2.new(4000, 400)).X
		if w <= maxW then
			break
		end
		size -= 2
	end
	ribbonText.TextSize = size
	local stroke = ribbonText:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = math.max(2, size / 9)
	end
end

local function hud(): ScreenGui?
	local pg = (Players.LocalPlayer :: Player):FindFirstChild("PlayerGui")
	return pg and pg:FindFirstChild("Hud") :: ScreenGui?
end

-- Short screens (phones) give the panel almost all the room; elsewhere it leaves a margin of
-- game around it, like the board mockups (about 80% of the screen).
local function isCompact(): boolean
	return (gui :: ScreenGui).AbsoluteSize.Y < 520
end

local function layout()
	if not current or not gui then
		return
	end
	local size = gui.AbsoluteSize
	if current.canvas then
		-- The board hangs from the very top of the screen, so the title sign's ropes run off the edge
		-- like on the mocks (their cut ends sit up to 3 px down the canvas). Roblox's buttons stay clear
		-- of it, top-left; the size still leaves a strip as high as the top bar free below.
		local top = GuiService.TopbarInset.Height
		canvasScale.Scale = math.min(size.X / CANVAS.X, (size.Y - top) / CANVAS.Y)
		canvasHost.Position = UDim2.new(0.5, 0, 0, -5 * canvasScale.Scale)
		return
	end
	local design = SIZES[current.size]
	local fit = if isCompact() then 0.97 else 0.9
	-- Scale is set by the full panel so small dialogs use the same text and button sizes.
	local full = SIZES.full
	local s = math.min(size.X * fit / full.X, size.Y * fit / full.Y, 1.25)
	host.Size = UDim2.fromOffset(design.X, design.Y)
	if frameImg then
		frameImg.SliceScale = SLICE_SCALE[current.size] or SLICE_SCALE.full
	end
	scaleObj.Scale = s
end

local function ensureGui()
	if gui then
		return
	end
	local g = Kit.make("ScreenGui", {
		Name = "Screens",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui"),
	})
	gui = g
	dim = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(8, 24, 40),
		BackgroundTransparency = 0.45,
		Size = UDim2.fromScale(1, 1),
		Active = true, -- swallow clicks so the game behind doesn't cast
		Visible = false,
		Parent = g,
	})
	host = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Parent = dim,
	})
	scaleObj = Kit.make("UIScale", { Parent = host })
	canvasHost = Kit.make("Frame", {
		Name = "Canvas",
		BackgroundTransparency = 1,
		-- held by its top edge: scaled from the middle, the opening pop pulled the rope ends into view
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(CANVAS.X, CANVAS.Y),
		Visible = false,
		Parent = dim,
	})
	canvasScale = Kit.make("UIScale", { Parent = canvasHost })
	local frameArt = Icons["bw-panel"] or Icons["ui-panel"]
	if frameArt then
		local img = Kit.make("ImageLabel", {
			Image = frameArt,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = SLICE,
			SliceScale = SLICE_SCALE.full,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = host,
		})
		frameImg = img
		Kit.retryImage(img)
	else
		Kit.make("Frame", {
			BackgroundColor3 = Color3.fromHex("fff8e6"),
			Size = UDim2.fromScale(1, 1),
			Parent = host,
		}, { Kit.corner(28), Kit.stroke(10, Color3.fromHex("22b3c8")) })
	end
	content = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PAD.left, PAD.top),
		Size = UDim2.new(1, -(PAD.left + PAD.right), 1, -(PAD.top + PAD.bottom)),
		ZIndex = 2,
		Parent = host,
	})
	-- Title: a wooden sign hanging from two ropes (bw-sign, 723×392; the plank body is the lower
	-- ~60%, its middle at 70% of the height). The body sits on the panel's top edge and the ropes
	-- run up off the panel.
	local ribbon = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.7),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(SIGN_W, math.floor(SIGN_W * 392 / 723)),
		ZIndex = 5,
		Parent = host,
	})
	ribbon.Name = "TitleSign"
	local signArt = Icons["bw-sign"] or Icons["ui-ribbon"]
	if signArt then
		local r = Kit.make("ImageLabel", {
			Image = signArt,
			ScaleType = Enum.ScaleType.Fit,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 5,
			Parent = ribbon,
		})
		Kit.retryImage(r)
		-- The art's ropes stop at its top edge; carry them on up off the screen with copies of one
		-- twist of rope (x 100–148, y 20–51 in the 723×392 art, the twist repeats every ~31 px).
		if signArt == Icons["bw-sign"] then
			local k = SIGN_W / 723
			local segW, segH = 48 * k, 31 * k
			for _, cx in { 124, 599 } do
				for n = 1, 40 do
					Kit.make("ImageLabel", {
						Image = signArt,
						ImageRectOffset = Vector2.new(100, 20),
						ImageRectSize = Vector2.new(48, 31),
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.fromOffset(cx * k, math.floor(-n * segH + 1)),
						Size = UDim2.fromOffset(segW, math.ceil(segH) + 1),
						ZIndex = 4,
						Parent = ribbon,
					})
				end
			end
		end
	end
	-- Icon + title on the sign body, as on the board (e.g. shop stall + "Rod & Bait").
	local titleRow = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.66),
		ZIndex = 6,
		Parent = ribbon,
	}, { Kit.list(Enum.FillDirection.Horizontal, 8) })
	-- Blue wave under the title, as on every board sign.
	if Icons["bw-wave"] then
		local wave = Kit.make("ImageLabel", {
			Image = Icons["bw-wave"],
			ScaleType = Enum.ScaleType.Fit,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.54, 0.875),
			Size = UDim2.fromOffset(190, 40),
			ZIndex = 6,
			Parent = ribbon,
		})
		Kit.retryImage(wave)
	end
	titleIcon = Kit.make("ImageLabel", {
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(TITLE_ICON, TITLE_ICON),
		LayoutOrder = 1,
		ZIndex = 6,
		Parent = titleRow,
	})
	ribbonText = Kit.title("", TITLE_SIZE, nil, {
		LayoutOrder = 2,
		ZIndex = 6,
		Parent = titleRow,
	})
	-- Close button: buoy-red X in a rope ring (bw-close).
	local closeArt = Icons["bw-close"] or Icons["ui-close"]
	local close = Kit.make("ImageButton", {
		Image = closeArt or "",
		BackgroundTransparency = if closeArt then 1 else 0,
		BackgroundColor3 = Theme.RED,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -34, 0, 20),
		Size = UDim2.fromOffset(104, 104),
		ZIndex = 6,
		Parent = host,
	})
	Kit.pressable(close :: any, function()
		Router.close()
	end)
	-- Studio-only test hook: lets automated playtests open screens through this same router.
	if RunService:IsStudio() then
		local hook = Instance.new("BindableFunction")
		hook.Name = "TestOpen"
		hook.OnInvoke = function(name: string, args: any?)
			if name == "" then
				Router.close()
			else
				Router.open(name, args)
			end
			return true
		end
		hook.Parent = g
		-- Onion skin: draws a board PNG over the open panel at the measured board → panel mapping,
		-- so a page can be checked against its board. TestOverlay:Invoke("shop", 0.5); "" removes it.
		local overlay = Instance.new("BindableFunction")
		overlay.Name = "TestOverlay"
		overlay.OnInvoke = function(board: string, transparency: number?)
			local old = host:FindFirstChild("BoardOverlay")
				or canvasHost:FindFirstChild("BoardOverlay")
			if old then
				old:Destroy()
			end
			-- canvas screens: the board (or any uploaded layer, e.g. a mock) covers the canvas 1:1
			if current and current.canvas then
				local cid = Icons["page-ref-" .. board] or Icons[board]
				if not cid then
					return false
				end
				local img = Kit.make("ImageLabel", {
					Image = cid,
					ImageTransparency = transparency or 0.5,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(CANVAS.X, CANVAS.Y),
					ZIndex = 1000,
					Parent = canvasHost,
				})
				img.Name = "BoardOverlay"
				return true
			end
			local spec = BOARD_FRAMES[board]
			local id = Icons["page-ref-" .. board]
			if not spec or not id then
				return false
			end
			local f = spec.frame
			local kx, ky = 1280 / (f.Max.X - f.Min.X), 762 / (f.Max.Y - f.Min.Y)
			local img = Kit.make("ImageLabel", {
				Image = id,
				ImageTransparency = transparency or 0.5,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(-f.Min.X * kx, -f.Min.Y * ky),
				Size = UDim2.fromOffset(spec.size.X * kx, spec.size.Y * ky),
				ZIndex = 50,
				Parent = host,
			})
			img.Name = "BoardOverlay"
			return true
		end
		overlay.Parent = g
	end
	blur = Instance.new("BlurEffect")
	blur.Size = 0
	blur.Name = "ScreensBlur"
	blur.Parent = Lighting
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape and current then
			Router.close()
		end
	end)
	State.ProfileChanged:Connect(function(profile)
		local c = current
		if c and c.screen.render then
			c.screen.render(profile)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local c = current
		local t = os.clock()
		if c and c.screen.tick and t - lastTick > 0.25 then
			lastTick = t
			c.screen.tick()
		end
	end)
end

local function loadModule(name: string): ScreenModule?
	local folder = script.Parent.Parent:FindFirstChild("Screens")
	local m = folder and folder:FindFirstChild(name)
	if not m or not m:IsA("ModuleScript") then
		warn("[Router] no screen named " .. name)
		return nil
	end
	return require(m) :: any
end

function Router.isOpen(name: string?): boolean
	if not current then
		return false
	end
	return name == nil or current.name == name
end

function Router.open(name: string, args: any?)
	ensureGui()
	local mod = loadModule(name)
	if not mod then
		return
	end
	for _, c in content:GetChildren() do
		c:Destroy()
	end
	for _, c in canvasHost:GetChildren() do
		if c ~= canvasScale then
			c:Destroy()
		end
	end
	local isCanvas = mod.canvas == true
	host.Visible = not isCanvas
	canvasHost.Visible = isCanvas
	local size = mod.size or "full"
	if mod.fullPanel then
		content.Position = UDim2.fromOffset(0, 0)
		content.Size = UDim2.fromScale(1, 1)
	else
		local top = mod.padTop or PAD.top
		content.Position = UDim2.fromOffset(PAD.left, top)
		content.Size = UDim2.new(1, -(PAD.left + PAD.right), 1, -(top + PAD.bottom))
	end
	ribbonText.Text = mod.title
	local iconId = TITLE_ICONS[name]
	titleIcon.Image = if iconId then Icons[iconId] or "" else ""
	titleIcon.Visible = iconId ~= nil and Icons[iconId] ~= nil
	fitTitle()
	local ctx: Ctx = {
		body = if isCanvas then canvasHost else content,
		compact = false, -- every panel uses the one design size now
		args = args,
		close = Router.close,
		open = Router.open,
		setTitle = function(text: string)
			ribbonText.Text = text
			fitTitle()
		end,
	}
	local ok, screen = pcall(mod.build, ctx)
	if not ok then
		warn(`[Router] {name} failed to build: {screen}`)
		return
	end
	current = {
		name = name,
		screen = screen :: Screen,
		size = size,
		canvas = isCanvas,
	}
	layout()
	local wasOpen = dim.Visible
	dim.Visible = true
	local h = hud()
	if h then
		h.Enabled = false
	end
	TweenService:Create(blur, Theme.SLIDE, { Size = 14 }):Play()
	if not wasOpen then
		local so = if isCanvas then canvasScale else scaleObj
		local target = so.Scale
		so.Scale = target * 0.85
		local pop = TweenService:Create(so, Theme.POP, { Scale = target })
		pop.Completed:Once(layout) -- the window may have changed size during the pop
		pop:Play()
	end
	local profile = State.profile
	if profile and (screen :: Screen).render then
		(screen :: any).render(profile)
	end
end

function Router.close()
	if not current or not gui then
		return
	end
	current = nil
	dim.Visible = false
	for _, c in content:GetChildren() do
		c:Destroy()
	end
	for _, c in canvasHost:GetChildren() do
		if c ~= canvasScale then
			c:Destroy()
		end
	end
	local h = hud()
	if h then
		h.Enabled = true
	end
	TweenService:Create(blur, Theme.FAST, { Size = 0 }):Play()
end

return Router
