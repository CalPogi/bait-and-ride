--!strict
-- Leaderboards (board 4.14): Heaviest Catch, Robux Spent, Richest Tank. Data comes from the server
-- as JSON in the ReplicatedStorage attribute "Leaderboards" (top 100 each, refreshed every 2 minutes).
-- Opened from the leaderboard boards at the spawn plaza (parts tagged "Leaderboard"), see WorldPrompts.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Format = require(ReplicatedStorage.Shared.Util.Format)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)

type Profile = Types.PlayerProfile

local T = Theme.T

local BOARDS = {
	{
		id = "heaviest",
		title = "Heaviest Catch",
		icon = "bw-ico-trophy",
		c1 = "ffd36b",
		c2 = "e8a018",
		fmt = function(v: number)
			return Format.weight(v)
		end,
	},
	{
		id = "robux",
		title = "Robux Spent",
		icon = "pass-vip",
		c1 = "ff8ec4",
		c2 = "e0457f",
		fmt = function(v: number)
			return "R$ " .. Format.commas(v)
		end,
	},
	{
		id = "tank",
		title = "Richest Tank",
		icon = "bw-ico-tank",
		c1 = "6fdcea",
		c2 = "149bb5",
		fmt = function(v: number)
			return Format.short(v) .. "/s"
		end,
	},
}

local Screen = {}
Screen.title = "Leaderboards"

local MEDALS = {
	{ "ffe58a", "e09a12" },
	{ "f1f3f6", "a3acb6" },
	{ "f6b98a", "c8662a" },
}
local ROW_H = 40
local TOP = 100

-- Rank medal: gold / silver / bronze for the top three, a cream disc after that.
local function medal(rank: number, parent: Instance)
	local m = MEDALS[rank]
	local f = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 3,
		Parent = parent,
	}, {
		Kit.round(),
		Kit.stroke(2.5, if m then Theme.LINE else Color3.fromHex("b99a70")),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = if m
				then ColorSequence.new(Color3.fromHex(m[1]), Color3.fromHex(m[2]))
				else ColorSequence.new(Color3.fromHex("fffaf0"), Color3.fromHex("eadbbd")),
		}),
	})
	local props = {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		ZIndex = 4,
		Parent = f,
	}
	if m then
		Kit.title(tostring(rank), T.body, nil, props)
	else
		local t = Kit.text(tostring(rank), T.body, props)
		t.Font = Theme.DISPLAY
	end
end

function Screen.build(ctx)
	local body = ctx.body
	local note = W.tag("Top 100 across all servers, updates every 2 minutes.", 40, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(660, 40),
		Parent = body,
	})
	local noteLabel = note:FindFirstChild("Label") :: TextLabel
	noteLabel.TextSize = T.body
	local host = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 1, -54),
		Parent = body,
	}, {
		Kit.make("UIGridLayout", {
			CellSize = UDim2.new(1 / 3, -11, 1, 0),
			CellPadding = UDim2.fromOffset(16, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local last: string? = nil

	local function render(_p: Profile?)
		local raw = ReplicatedStorage:GetAttribute("Leaderboards")
		-- Only rebuild when the data changes: 300 rows are too many to redo on every profile
		-- change, and a rebuild would reset the scroll position.
		if typeof(raw) ~= "string" or raw == last then
			return
		end
		last = raw
		local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
		if not ok then
			return
		end
		for _, c in host:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local me = (Players.LocalPlayer :: Player).UserId
		for order, board in BOARDS do
			local col = Kit.make(
				"Frame",
				{ BackgroundTransparency = 1, LayoutOrder = order, Parent = host }
			)
			local box = W.woodCard({
				Position = UDim2.fromOffset(4, 30),
				Size = UDim2.new(1, -8, 1, -30),
				Parent = col,
			})
			-- Coloured header plank across the top of the column.
			local head = Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.new(1, 0, 0, 58),
				ZIndex = 3,
				Parent = col,
			}, {
				Kit.corner(12),
				Kit.stroke(3),
				Kit.make("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(Color3.fromHex(board.c1), Color3.fromHex(board.c2)),
				}),
			})
			W.pins(head, 9, 9)
			local hr = Kit.make("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 4,
				Parent = head,
			}, { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) })
			Kit.icon(board.icon, 46, { LayoutOrder = 1, ZIndex = 4, Parent = hr })
			Kit.title(board.title, T.title, nil, { LayoutOrder = 2, ZIndex = 4, Parent = hr })
			local rows = Kit.make("ScrollingFrame", {
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(8, 38),
				Size = UDim2.new(1, -16, 1, -46),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = 8,
				ScrollBarImageColor3 = Theme.LINE,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
				ZIndex = 2,
				Parent = box,
			}, {
				Kit.list(Enum.FillDirection.Vertical, 2),
				Kit.make("UIPadding", { PaddingRight = UDim.new(0, 6) }),
			})
			local entries = data[board.id] or {}
			if #entries == 0 then
				Kit.text("No scores yet", T.body, {
					Font = Theme.DISPLAY,
					TextColor3 = Theme.INK2,
					ZIndex = 2,
					Parent = rows,
				})
			end
			local shown = math.min(#entries, TOP)
			for i, e in entries do
				if i > TOP then
					break
				end
				local isMe = e.userId == me
				local r = Kit.make("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = if isMe then 0 else 1,
					Size = UDim2.new(1, 0, 0, ROW_H),
					LayoutOrder = i,
					ZIndex = 2,
					Parent = rows,
				}, { Kit.round() })
				if isMe then
					Kit.make("UIGradient", {
						Rotation = 90,
						Color = ColorSequence.new(
							Color3.fromHex("b9f07a"),
							Color3.fromHex("6cc63a")
						),
						Parent = r,
					})
					Kit.stroke(2.5, Color3.fromHex("3f8a2a")).Parent = r
				elseif i < shown then
					Kit.make("Frame", {
						BackgroundColor3 = Color3.fromHex("e2cfa8"),
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 44, 1, 1),
						Size = UDim2.new(1, -48, 0, 2),
						ZIndex = 2,
						Parent = r,
					})
				end
				medal(i, r)
				Kit.make("ImageLabel", {
					Image = `rbxthumb://type=AvatarHeadShot&id={e.userId}&w=48&h=48`,
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 44, 0.5, 0),
					Size = UDim2.fromOffset(36, 36),
					ZIndex = 3,
					Parent = r,
				}, { Kit.round() })
				local nameProps = {
					AutomaticSize = Enum.AutomaticSize.None,
					Size = UDim2.new(1, -86 - 110, 1, 0),
					Position = UDim2.fromOffset(86, 0),
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 3,
					Parent = r,
				}
				if isMe then
					Kit.title("You", T.body + 2, nil, nameProps)
				else
					local n = Kit.text(e.name, T.body - 1, nameProps)
					n.Font = Theme.DISPLAY
				end
				local val = Kit.make("Frame", {
					BackgroundColor3 = Color3.fromHex("f6e8ca"),
					BackgroundTransparency = if isMe then 0.35 else 0,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -4, 0.5, 0),
					Size = UDim2.fromOffset(106, 30),
					ZIndex = 3,
					Parent = r,
				}, { Kit.round() })
				local v = Kit.text(board.fmt(e.score), T.label, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					ZIndex = 4,
					Parent = val,
				})
				v.Font = Theme.DISPLAY
			end
		end
	end

	local function tick()
		render(nil)
	end

	return { render = render, tick = tick }
end

return Screen
