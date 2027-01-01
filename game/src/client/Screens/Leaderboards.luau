--!strict
-- Leaderboards (design board 15.32): heaviest catch, richest tank, most Robux spent, one tab each. The server
-- publishes them as JSON in the ReplicatedStorage attribute "Leaderboards" (top 100, every 2 minutes). Opened
-- at the boards on the spawn plaza (Controllers/WorldPrompts). Only POOL rows exist; while scrolling they are
-- filled again with the players in view. Pieces: Ui/Glossy, in picture px.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Util.Format)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)

type Entry = { name: string, userId: number, score: number }
type Row = {
	frame: Frame,
	mine: GuiObject,
	medals: { GuiObject }, -- gold, silver, bronze
	rank: TextLabel,
	head: ImageLabel,
	name: TextLabel,
	score: TextLabel,
}

local Screen = {}
Screen.title = "Leaderboards"
Screen.canvas = true

local WHITE, INK, GOLD = "ffffff", Glossy.INK, "ffe14d"
local BOARDS: { { id: string, icon: string, tab: string, title: string, fmt: (number) -> string } } =
	{
		{
			id = "heaviest",
			icon = "blue-whale",
			tab = "Heaviest",
			title = "Heaviest catch",
			fmt = Format.weight,
		},
		{
			id = "tank",
			icon = "bw-ico-tank",
			tab = "Tank",
			title = "Richest tank",
			fmt = function(v: number)
				return Format.short(v) .. "/s"
			end,
		},
		{
			id = "robux",
			icon = "lb-crown",
			tab = "Robux",
			title = "Most Robux spent",
			fmt = function(v: number)
				return "R$ " .. Format.commas(v)
			end,
		},
	}
local TOP = 100
local X, Y, W, H = 396, 306, 964, 484
local ROW = 82 -- with the gap under it
local POOL = 8 -- 6 in view, one half out, one spare

local function rounded(f: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
end

local function makeRow(root: GuiObject): Row
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(W, ROW)
	f.Visible = false
	f.Parent = root
	local s = Canvas.on(f)
	Glossy.tile(s, "rank-row", 0, 0, W, ROW - 12, Glossy.paint.blue)
	local mine = Glossy.tile(s, "rank-row-you", 0, 0, W, ROW - 12, Glossy.paint.leaf)
	local medals = {}
	for i = 1, 3 do
		medals[i] = Canvas.fit(s, "lb-medal-" .. i, 56, 36, 70, 66)
	end
	local rank = Canvas.text(s, "", 56, 34, 38, WHITE, INK, 84)
	local head = Instance.new("ImageLabel")
	head.BackgroundColor3 = Color3.fromHex("a5ecff")
	head.BorderSizePixel = 0
	head.Position = UDim2.fromOffset(112, 6)
	head.Size = UDim2.fromOffset(58, 58)
	head.ZIndex = 30
	rounded(head)
	head.Parent = f
	return {
		frame = f,
		mine = mine,
		medals = medals,
		rank = rank,
		head = head,
		name = Canvas.text(s, "", 192, 34, 40, WHITE, INK, 470, "left"),
		score = Canvas.text(s, "", 820, 34, 40, GOLD, INK, 260),
	}
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local me = (Players.LocalPlayer :: Player).UserId
	local open = BOARDS[1]
	local data: { [string]: { Entry } } = {}
	local raw: string? = nil

	Glossy.window(s, Glossy.paint.yellow, "lb-trophy", "Top players", ctx.close)
	local _, tabHost = Canvas.group(s, 0, 0, 1600, 900)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)

	local function fill()
		host:ClearAllChildren()
		local hs = Canvas.on(host)
		Canvas.text(hs, open.title, X + 4, 262, 52, WHITE, INK, 560, "left")
		Canvas.text(hs, "New every 2 minutes", X + W - 150, 264, 30, WHITE, INK, 300)
		local entries = data[open.id] or {}
		local n = math.min(#entries, TOP)
		if n == 0 then
			Canvas.text(hs, "Nobody yet. Be the first!", X + W / 2, 510, 52, WHITE, INK, W)
			return
		end
		local list = Glossy.column(hs, X, Y, W, H, n * ROW - 12).root
		local rows = {}
		for i = 1, math.min(POOL, n) do
			rows[i] = makeRow(list)
		end
		local first = -1
		-- a column that scrolls is a little larger than its rows on every side (Glossy.column)
		local edge = if list:IsA("ScrollingFrame") then (list.Size.X.Offset - W) / 2 else 0
		local function sync()
			local at = 0
			if list:IsA("ScrollingFrame") then
				local tall = list.AbsoluteCanvasSize.Y
				if tall > 0 then
					at = list.CanvasPosition.Y / tall * (n * ROW - 12 + edge * 2) // ROW
				end
			end
			at = math.clamp(at, 0, math.max(0, n - POOL))
			if at == first then
				return
			end
			first = at
			for k, row in rows do
				local i = first + k
				local entry = entries[i]
				row.frame.Visible = true
				row.frame.Position = UDim2.fromOffset(edge, edge + (i - 1) * ROW)
				row.mine.Visible = entry.userId == me
				for m, medal in row.medals do
					medal.Visible = m == i
				end
				Canvas.setText(row.rank, tostring(i))
				row.head.Image = `rbxthumb://type=AvatarHeadShot&id={entry.userId}&w=150&h=150`
				Canvas.setText(row.name, if entry.userId == me then "You" else entry.name)
				Canvas.setText(row.score, open.fmt(entry.score))
			end
		end
		if list:IsA("ScrollingFrame") then
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(sync)
		end
		sync()
	end

	local function drawTabs()
		tabHost:ClearAllChildren()
		local ts = Canvas.on(tabHost)
		for i, b in BOARDS do
			local y = 234 + (i - 1) * 190
			Glossy.tab(ts, 204, y, 174, 176, b.icon, b.tab, b == open)
			Canvas.button(ts, 204, y, 174, 176, function()
				open = b
				drawTabs()
				fill()
			end)
		end
	end
	drawTabs()
	fill()

	local function refresh(_p: any?)
		local new = ReplicatedStorage:GetAttribute("Leaderboards")
		if typeof(new) ~= "string" or new == raw then
			return
		end
		raw = new
		local ok, got = pcall(HttpService.JSONDecode, HttpService, new)
		if ok then
			data = got
			fill()
		end
	end
	refresh()

	return { render = refresh, tick = refresh }
end

return Screen
