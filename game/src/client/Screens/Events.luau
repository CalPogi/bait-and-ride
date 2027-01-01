--!strict
-- Events (design board 15.34), after Genshin's Events Overview: the whole screen is the open event's picture, the
-- list of events hangs at the left, name, time, prizes and the button stand at the right. The last one in the list
-- is the rare skies. Points and prizes: server/Systems/EventSystem. Pieces: Ui/Glossy, in picture px.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EventData = require(ReplicatedStorage.Shared.Data.Events)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Weather = require(ReplicatedStorage.Shared.Data.Weather)
local Format = require(ReplicatedStorage.Shared.Util.Format)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Actions = require(script.Parent.Parent.Actions)

type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Events"
Screen.canvas = true

local WHITE, INK, GOLD, NIGHT = "ffffff", Glossy.INK, "ffe14d", "0b1a3c"
local SKIES = "rare-skies"
local HX, HY = 650, 480 -- the middle of the hero
local X, W = 920, 620 -- the words and the prizes
local LX, LW, ROW = 40, 330, 104 -- the list

local function calm(): boolean
	return (GuiService :: any).ReducedMotionEnabled == true
end

local function span(sec: number): string
	local hours = math.max(0, sec) // 3600
	if hours >= 24 then
		return `{hours // 24}d {hours % 24}h`
	elseif hours >= 1 then
		return `{hours}h {sec % 3600 // 60}m`
	end
	return Format.clock(math.max(0, sec))
end

local function panel(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	color: string,
	clear: number,
	radius: number
): Frame
	local _, f = Canvas.group(s, x, y, w, h, {
		BackgroundTransparency = clear,
		BackgroundColor3 = Color3.fromHex(color),
	})
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = f
	return f
end

-- The picture: background over the whole window, light turning behind the hero, the hero bobbing on the water.
local function scene(s: Surface, id: string, color: string)
	-- a little larger than the page, for windows that are wider or higher than it
	local bg = Canvas.img(s, `event-{id}-bg`, -200, -112, 2000, 1125)
	if not calm() then
		Canvas.loop(
			bg,
			TweenInfo.new(14, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = bg.Position + UDim2.fromOffset(-50, 0) }
		)
	end
	if id == SKIES then
		return
	end
	local rays = Canvas.img(s, "fx-rays", HX - 620, HY - 620, 1240, 1240)
	rays.ImageColor3 = Color3.fromHex(color)
	rays.ImageTransparency = 0.55
	local hero = Canvas.fit(s, `event-{id}`, HX, HY, 540, 620)
	if calm() then
		return
	end
	Canvas.loop(rays, TweenInfo.new(60, Enum.EasingStyle.Linear), { Rotation = 360 })
	Canvas.loop(
		hero,
		TweenInfo.new(2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = hero.Position + UDim2.fromOffset(0, 18) }
	)
end

-- One prize: picture on its rarity's colour, name on a white foot, the points under it.
local function prize(
	s: Surface,
	x: number,
	y: number,
	w: number,
	h: number,
	p: EventData.Prize,
	state: string, -- "got", "ready" or ""
	claim: () -> ()
)
	local look = Glossy.rarity[p.tier]
	Glossy.tile(s, "prize-" .. look.paint, x, y, w, h, Glossy.paint[look.paint])
	local glow = Canvas.img(s, "fx-glow", x + 6, y + 2, w - 12, h - 50)
	glow.ImageTransparency = 0.35
	Canvas.fit(s, p.icon, x + w / 2, y + (h - 44) / 2 + 2, w - 24, h - 66)
	panel(s, x + 5, y + h - 48, w - 10, 43, WHITE, 0.06, 15)
	Canvas.text(s, p.label, x + w / 2, y + h - 27, 28, INK, nil, w - 20)
	if state == "got" then
		panel(s, x, y, w, h, NIGHT, 0.4, 20)
		Canvas.fit(s, "check", x + w / 2, y + h / 2 - 10, 84, 84)
	elseif state == "ready" then
		Glossy.ribbon(s, x + 4, y + 6, "Take it!")
		Canvas.button(s, x, y, w, h, claim)
	end
	Canvas.text(s, tostring(p.at), x + w / 2, y + h + 22, 32, WHITE, INK, w)
end

function Screen.build(ctx)
	local _, back = Canvas.group(Glossy.on(ctx.body, true), 0, 0, 1600, 900)
	local _, front = Canvas.group(Glossy.on(ctx.body, true), 0, 0, 1600, 900)
	local _, top = Canvas.group(Glossy.on(ctx.body, true), 0, 0, 1600, 900)
	local mine = { start = 0, points = 0, claimed = 0 }
	local open = (ctx.args and ctx.args.tab) or "" -- "" is the weekend's own
	local timer: (() -> ())? = nil
	local pictured, shown = "", ""

	local function eventPage(s: Surface, at: number)
		local event, start, ends = EventData.at(workspace:GetServerTimeNow(), at)
		Canvas.text(s, event.name, X, 196, 88, WHITE, INK, W, "left")
		Canvas.text(s, event.effect, X + 2, 268, 42, GOLD, INK, W, "left")
		panel(s, X, 300, 400, 52, NIGHT, 0.3, 26)
		local words = Canvas.text(s, "", X + 200, 325, 32, WHITE, INK, 380)
		timer = function()
			local now = workspace:GetServerTimeNow()
			local on = now >= start
			local left = span(if on then ends - now else start - now)
			Canvas.setText(words, `{if on then "Ends" else "Starts"} in {left}`)
		end
		local on = workspace:GetServerTimeNow() >= start
		local points = if on and mine.start == start then mine.points else 0
		-- four in a square, the big one beside them
		local w, h, gap = 176, 156, 12
		for i, p in event.prizes do
			local big = i == #event.prizes
			local state = if not on or points < p.at
				then ""
				elseif i <= mine.claimed then "got"
				else "ready"
			prize(
				s,
				if big then X + 2 * (w + gap) else X + (i - 1) % 2 * (w + gap),
				if big then 376 else 376 + (i - 1) // 2 * (h + 52),
				if big then 232 else w,
				if big then h * 2 + 52 else h,
				p,
				state,
				function()
					Actions.send(Remotes.ClaimEvent, i)
				end
			)
		end
		if on then
			local goal = event.prizes[#event.prizes].at
			Glossy.bar(s, X + 2, 802, 386, 50, points / goal, `{event.task}: {points} / {goal}`)
			Glossy.button(s, X + 404, 786, 204, 84, "green", "Go fish!", ctx.close)
		else
			Canvas.text(s, `{event.task} to win these`, X + W / 2, 826, 42, WHITE, INK, W)
		end
	end

	local function skyPage(s: Surface)
		timer = nil
		Canvas.text(s, "Rare Skies", X - 300, 176, 88, WHITE, INK, 0, "left")
		Canvas.text(s, "They come by surprise. Be online!", X - 298, 248, 42, GOLD, INK, 0, "left")
		local sky = ReplicatedStorage:GetAttribute("Weather")
		local i, w, h = 0, 448, 250
		for _, weather in Weather.list do
			if not weather.event then
				continue
			end
			local x, y = X - 300 + i % 2 * (w + 16), 300 + i // 2 * (h + 16)
			i += 1
			panel(s, x, y, w, h, NIGHT, 0.25, 26)
			Canvas.fit(s, "wx-" .. weather.id, x + 112, y + 124, 196, 190)
			Canvas.text(s, weather.name, x + 222, y + 46, 42, WHITE, INK, w - 236, "left")
			for l, line in Canvas.wrap(weather.effect, 30, w - 240) do
				Canvas.text(s, line, x + 222, y + 62 + l * 34, 30, GOLD, INK, 0, "left")
			end
			-- the rare fish it can bring up
			for n, id in weather.fish or {} do
				if n <= 2 and Fish.byId[id] then
					Canvas.fit(s, id, x + 268 + (n - 1) * 100, y + 196, 96, 80)
				end
			end
			if sky == weather.id then
				Glossy.ribbon(s, x + 6, y + 6, "On now!")
			end
		end
	end

	local function fill()
		local now = workspace:GetServerTimeNow()
		local entries = {}
		for i = 0, #EventData.list - 1 do
			local event, start = EventData.at(now, i)
			local when = if i == 0
				then (if now >= start then "On now!" else "This weekend")
				elseif i == 1 then "Next weekend"
				else `In {i} weeks`
			table.insert(entries, { event.id, event.icon, event.name, when, event.color })
		end
		table.insert(entries, { SKIES, "wx-aurora", "Rare Skies", "Any time", "8fffe0" })
		local at = 1
		for i, e in entries do
			if e[1] == open then
				at = i
			end
		end
		local key = entries[at][1]
		if key ~= pictured then
			pictured = key
			back:ClearAllChildren()
			scene(Canvas.on(back), key, entries[at][5])
		end

		top:ClearAllChildren()
		local ts = Canvas.on(top)
		panel(ts, -400, -20, 2400, 106, NIGHT, 0.35, 0)
		Canvas.fit(ts, "lb-trophy", 250, 42, 84, 84)
		Canvas.text(ts, "Events", 312, 42, 62, WHITE, INK, 0, "left")
		Glossy.slab(ts, "close", 1480, 8, 92, 72, Glossy.paint.red, 20, 7)
		Canvas.text(ts, "X", 1526, 41, 54, WHITE, INK)
		Canvas.button(ts, 1470, 0, 112, 90, ctx.close)
		panel(ts, LX, 100, LW, #entries * ROW + 100, NIGHT, 0.3, 30)
		for i, e in entries do
			local y = 116 + (i - 1) * ROW
			local on = i == at
			if on then
				Glossy.slab(
					ts,
					"list-open",
					LX - 14,
					y,
					LW + 28,
					ROW - 8,
					Glossy.paint.yellow,
					26,
					7
				)
				Canvas.fit(ts, "rw-star", LX + LW + 16, y + 44, 60, 60)
			end
			Canvas.fit(ts, e[2], LX + 50, y + 46, 84, 78)
			Canvas.text(ts, e[3], LX + 102, y + 32, 36, WHITE, INK, LW - 120, "left")
			Canvas.text(
				ts,
				e[4],
				LX + 103,
				y + 68,
				27,
				if on then WHITE else "9fd4ff",
				INK,
				0,
				"left"
			)
			Canvas.button(ts, LX, y, LW, ROW - 8, function()
				open = e[1]
				fill()
			end)
		end
		Canvas.text(
			ts,
			"New one every weekend",
			LX + LW / 2,
			#entries * ROW + 148,
			27,
			WHITE,
			INK,
			LW - 30
		)

		front:ClearAllChildren()
		local fs = Canvas.on(front)
		if key == SKIES then
			skyPage(fs)
		else
			eventPage(fs, at - 1)
		end
	end

	local function tick(_p: any?)
		-- redone when an event starts or ends, or the sky changes
		local now = workspace:GetServerTimeNow()
		local event, start = EventData.at(now)
		local key = `{event.id} {now >= start} {ReplicatedStorage:GetAttribute("Weather")}`
		if key ~= shown then
			shown = key
			fill()
		end
		if timer then
			timer()
		end
	end

	return {
		render = function(p: Types.PlayerProfile)
			mine, shown = p.event, ""
			tick()
		end,
		tick = tick,
	}
end

return Screen
