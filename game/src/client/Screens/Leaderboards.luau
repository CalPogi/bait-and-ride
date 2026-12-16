--!strict
-- Leaderboards (board 4.14): Heaviest Catch, Robux Spent, Richest Tank. Data comes from the server
-- as JSON in the ReplicatedStorage attribute "Leaderboards" (top 100 each, refreshed every 2 minutes).
-- Opened from the leaderboard boards at the spawn plaza (parts tagged "Leaderboard"), see WorldPrompts.
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-leaderboards.ps1, in board px. Each board's
-- rows scroll in their own ScrollingFrame (the mock's ten rows, 50.2 px each); only POOL row frames per
-- board exist and are rebound to the rows in view while scrolling.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Util.Format)

local Canvas = require(script.Parent.Parent.Ui.Canvas)

local BOARDS = {
	{
		id = "heaviest",
		head = "lb-head-gold",
		icon = "lb-trophy",
		title = "Heaviest Catch",
		stroke = "7a4a00",
		fmt = function(v: number)
			return Format.weight(v)
		end,
	},
	{
		id = "robux",
		head = "lb-head-pink",
		icon = "lb-crown",
		title = "Robux Spent",
		stroke = "8a1f4f",
		fmt = function(v: number)
			return "R$ " .. Format.commas(v)
		end,
	},
	{
		id = "tank",
		head = "lb-head-teal",
		icon = "lb-bowl",
		title = "Richest Tank",
		stroke = "0b4a52",
		fmt = function(v: number)
			return Format.short(v) .. "/s"
		end,
	},
}

local TOP = 100
local ROW_H = 50.2
local VIS = 10 -- rows in view
local WIN_H = VIS * ROW_H -- 502: board y 331..833
local LIST_Y = 331
local POOL = 13 -- row frames per board (10 in view + 1 partial + spare)
local TRACK_TOP, TRAVEL = 360, 444 -- thumb travel between the arrows: top edge 360..804
local NAME_W, MIN_NAME = 135, 14

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local BROWN = "3e2818"

type Entry = { name: string, userId: number, score: number }
type Row = {
	frame: Frame,
	you: ImageLabel,
	div: Frame,
	medals: { ImageLabel }, -- gold, silver, bronze, plain
	rank: TextLabel,
	rankStroke: UIStroke,
	rankY: number,
	head: ImageLabel,
	pill: ImageLabel,
	pillYou: ImageLabel,
	name: TextLabel,
	nameYou: TextLabel,
	val: TextLabel,
}
type Col = {
	list: ScrollingFrame,
	rows: { Row },
	entries: { Entry },
	first: number, -- index before the first pooled row
	fmt: (number) -> string,
	empty: TextLabel,
	track: ImageLabel,
	thumb: ImageLabel,
	thumbX: number,
	thumbH: number,
}

local Screen = {}
Screen.title = "Leaderboards"
Screen.canvas = true

-- Roblox names run to 20 characters: they shrink to MIN_NAME, then get an ellipsis.
local function fitName(t: string): string
	if Canvas.textW(t, MIN_NAME) <= NAME_W then
		return t
	end
	while #t > 1 and Canvas.textW(t .. "…", MIN_NAME) > NAME_W do
		t = string.sub(t, 1, -2)
	end
	return t .. "…"
end

-- One row frame of the pool, drawn once as row 0 of the list (mock row r = 0) at the mock's numbers.
local function makeRow(list: ScrollingFrame, bx: number): Row
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.fromOffset(353, ROW_H)
	f.Visible = false
	f.Parent = list
	local s = Canvas.on(f, bx + 14, LIST_Y)
	local cy = LIST_Y + ROW_H / 2
	local mx = bx + 46

	local you = Canvas.capped(s, "lb-row-you", bx + 20, cy - 24, 347, 48)
	local div = Instance.new("Frame")
	div.BackgroundColor3 = Color3.fromHex("e2cfa8")
	div.BorderSizePixel = 0
	div.Position = UDim2.fromOffset(bx + 70 - s.ox, cy + ROW_H / 2 - 1 - s.oy)
	div.Size = UDim2.fromOffset(295, 2)
	s.z += 1
	div.ZIndex = s.z
	div.Parent = f

	local medals = {}
	for k = 1, 3 do
		local m = "lb-medal-" .. k
		medals[k] = Canvas.fitOpaque(s, m, mx, cy + 2.7, 50 * Canvas.aspect(m), 50)
	end
	medals[4] = Canvas.fitOpaque(s, "lb-medal-n", mx, cy, 42, 42)
	local rank = Canvas.text(s, "1", mx, cy, 25, WHITE, BROWN)

	local head = Instance.new("ImageLabel")
	head.BackgroundTransparency = 1
	head.BorderSizePixel = 0
	head.Position = UDim2.fromOffset(bx + 98 - 21 - s.ox, cy - 21 - s.oy)
	head.Size = UDim2.fromOffset(42, 42)
	s.z += 1
	head.ZIndex = s.z
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = head
	head.Parent = f

	local name = Canvas.text(s, "", bx + 126, cy, 24, INK, nil, NAME_W, "left")
	local nameYou = Canvas.text(s, "You", bx + 126, cy, 28, WHITE, "2f6a12", 0, "left")
	local pill = Canvas.capped(s, "lb-pill", bx + 269, cy - 17, 96, 34)
	local pillYou = Canvas.capped(s, "lb-pill-you", bx + 269, cy - 17, 96, 34)
	local val = Canvas.text(s, "", bx + 317, cy, 22, INK, nil, 84)

	return {
		frame = f,
		you = you,
		div = div,
		medals = medals,
		rank = rank,
		rankStroke = rank:FindFirstChildOfClass("UIStroke") :: UIStroke,
		rankY = rank.Position.Y.Offset,
		head = head,
		pill = pill,
		pillYou = pillYou,
		name = name,
		nameYou = nameYou,
		val = val,
	}
end

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local myId = (Players.LocalPlayer :: Player).UserId

	-- panel, title, close
	Canvas.opaque(s, "shop-panel", 118, 95, 1432, 818)
	Canvas.img(s, "title-sign", 834 - 254.5, 3, 509, 170)
	Canvas.pill(s, "lb-trophy", 80, 71, "Leaderboards", 58, BROWN, 834, 96, 12)
	-- the title block is centred on 834, so its text ends 46 px right of it, like Index's wave
	Canvas.img(s, "title-wave", 834 + 46 - 80, 126, 160, 24)
	Canvas.fit(s, "close-button", 1494, 128, 128, 128)
	Canvas.button(s, 1430, 64, 128, 128, ctx.close)

	Canvas.capped(s, "lb-note", 439, 185, 790, 48)
	Canvas.text(
		s,
		"Top 100 across all servers, updates every 2 minutes.",
		834,
		209,
		25,
		INK,
		nil,
		700
	)

	local titles = {}
	for _, d in BOARDS do
		table.insert(titles, d.title)
	end
	local titleSize = Canvas.rowSize(titles, 34, 250)

	local cols: { Col } = {}
	local function bindRow(c: Col, row: Row, e: Entry, i: number)
		local me = e.userId == myId
		local nxt = c.entries[i + 1]
		local top = i <= 3
		row.frame.Position = UDim2.fromOffset(0, (i - 1) * ROW_H)
		row.you.Visible = me
		row.pill.Visible = not me
		row.pillYou.Visible = me
		row.div.Visible = not me and nxt ~= nil and nxt.userId ~= myId
		for k, m in row.medals do
			m.Visible = k == math.min(i, 4)
		end
		row.rank:SetAttribute(
			"size",
			if top then 25 elseif i < 10 then 23 elseif i < 100 then 20 else 15
		)
		row.rank.TextColor3 = if top then WHITE else Color3.fromHex(INK)
		row.rankStroke.Enabled = top
		Canvas.setText(row.rank, tostring(i))
		row.rank.Position =
			UDim2.fromOffset(row.rank.Position.X.Offset, row.rankY + (if top then 0 else 1))
		row.head.Image = `rbxthumb://type=AvatarHeadShot&id={e.userId}&w=150&h=150`
		row.name.Visible = not me
		row.nameYou.Visible = me
		if not me then
			Canvas.setText(row.name, fitName(e.name))
		end
		Canvas.setText(row.val, c.fmt(e.score))
	end

	-- Moves the thumb with the scroll and rebinds the pool when the first row in view changed.
	local function sync(c: Col)
		local list = c.list
		local range = math.max(list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y, 1)
		local f = math.clamp(list.CanvasPosition.Y / range, 0, 1)
		local n = #c.entries
		local first = math.clamp(
			math.floor(f * math.max(n * ROW_H - WIN_H, 0) / ROW_H),
			0,
			math.max(n - POOL, 0)
		)
		if first ~= c.first then
			c.first = first
			for k, row in c.rows do
				local e = c.entries[first + k]
				row.frame.Visible = e ~= nil
				if e then
					bindRow(c, row, e, first + k)
				end
			end
		end
		c.thumb.Position = UDim2.fromOffset(c.thumbX, TRACK_TOP + f * (TRAVEL - c.thumbH))
	end

	for b, d in BOARDS do
		local bx = 193 + (b - 1) * 431
		Canvas.opaque(s, "lb-box", bx, 305, 417, 546)
		-- header: icon + title centred as one block on the plank
		Canvas.opaque(s, d.head, bx, 245, 417, 78)
		local iw = 56 * Canvas.aspect(d.icon)
		local x0 = bx + 208.5 - (iw + 10 + Canvas.textW(d.title, titleSize)) / 2
		Canvas.fitOpaque(s, d.icon, x0 + iw / 2, 287, iw, 56)
		Canvas.text(s, d.title, x0 + iw + 10, 288, titleSize, WHITE, d.stroke, 0, "left")

		local list = Instance.new("ScrollingFrame")
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.ScrollBarThickness = 0
		list.ScrollingDirection = Enum.ScrollingDirection.Y
		list.Position = UDim2.fromOffset(bx + 14, LIST_Y)
		list.Size = UDim2.fromOffset(353, WIN_H)
		s.z += 1
		list.ZIndex = s.z
		list.Parent = ctx.body
		local rows = {}
		for k = 1, POOL do
			rows[k] = makeRow(list, bx)
		end
		local empty = Canvas.text(s, "No scores yet", bx + 190.5, 580, 26, INK, nil, 300)
		empty.Visible = false
		cols[b] = {
			list = list,
			rows = rows,
			entries = {},
			first = -1,
			fmt = d.fmt,
			empty = empty,
			thumbX = bx + 371 + 4.5,
			thumbH = 60,
		} :: any -- track and thumb are drawn after all boards, like the mock
	end

	-- scrollbars: the mock's track over the ten rows; the thumb sits at the top at rest
	for b, c in cols do
		local sx = 193 + (b - 1) * 431 + 371
		c.track = Canvas.opaque(s, "scroll-track", sx, 333, 26, 498)
		c.thumb = Canvas.stacked(s, "scroll-thumb", sx + 4.5, TRACK_TOP, 17, 60, 36, 36)
		c.list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			sync(c)
		end)
		c.list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
			sync(c)
		end)
	end

	local last: string? = nil
	-- Only redone when the data string changes; the scroll position stays.
	local function refresh(_p: any?)
		local raw = ReplicatedStorage:GetAttribute("Leaderboards")
		if typeof(raw) ~= "string" or raw == last then
			return
		end
		last = raw
		local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
		if not ok then
			return
		end
		for b, c in cols do
			local src = data[BOARDS[b].id] or {}
			local n = math.min(#src, TOP)
			c.entries = table.move(src, 1, n, 1, {})
			c.list.CanvasSize = UDim2.fromOffset(0, math.max(WIN_H, n * ROW_H))
			c.empty.Visible = n == 0
			c.track.Visible = n > VIS
			c.thumb.Visible = n > VIS
			c.thumbH = math.max(60, TRAVEL * VIS / math.max(n, VIS))
			c.thumb.Size = UDim2.fromOffset(17, c.thumbH)
			c.first = -1
			sync(c)
		end
	end
	refresh()

	return { render = refresh, tick = refresh }
end

return Screen
