--!strict
-- The plaza's big leaderboards: writes the top names onto each board face. The map build tags the
-- face part "BoardFace" with attribute Board = heaviest | robux | tank; the rows come from the same
-- ReplicatedStorage "Leaderboards" JSON the full Top 100 screen reads.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Util.Format)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)

local ROWS = 5 -- few and big, so they read from across the plaza
local MEDALS = { Color3.fromHex("f5b02e"), Color3.fromHex("a9b4bf"), Color3.fromHex("c9824a") }

local WorldBoards = {}

local function score(board: string, value: number): string
	if board == "heaviest" then
		return Format.short(value) .. " kg"
	elseif board == "tank" then
		return Format.short(value) .. "/s"
	end
	return "R$ " .. Format.short(value)
end

local function render(part: Instance)
	local face = part:FindFirstChildOfClass("SurfaceGui")
	local list = face and face:FindFirstChild("Rows")
	local board = part:GetAttribute("Board")
	if not list or typeof(board) ~= "string" then
		return
	end
	list:ClearAllChildren()
	local raw = ReplicatedStorage:GetAttribute("Leaderboards")
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw :: any)
	end)
	local rows = if ok and typeof(data) == "table" then data[board] or {} else {}
	for i = 1, ROWS do
		local row = rows[i]
		local strip = Kit.make("Frame", {
			BackgroundColor3 = if i % 2 == 1
				then Color3.fromHex("fff3d6")
				else Color3.fromHex("f2dfb6"),
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0, (i - 1) / ROWS),
			Size = UDim2.fromScale(1, 1 / ROWS),
			Parent = list,
		})
		local function cell(
			text: string,
			x: number,
			y: number,
			w: number,
			h: number,
			align: Enum.TextXAlignment,
			color: Color3
		)
			Kit.make("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromScale(w, h),
				Font = Theme.DISPLAY,
				Text = text,
				TextColor3 = color,
				TextScaled = true,
				TextXAlignment = align,
				Parent = strip,
			})
		end
		cell(
			tostring(i),
			0.02,
			0.12,
			0.13,
			0.76,
			Enum.TextXAlignment.Center,
			MEDALS[i] or Theme.INK2
		)
		-- name over score, so a long name gets the full width
		local left = Enum.TextXAlignment.Left
		cell(if row then row.name else "—", 0.18, 0.02, 0.79, 0.52, left, Theme.INK)
		if row then
			cell(score(board, row.score), 0.18, 0.5, 0.79, 0.48, left, Theme.ORANGE2)
		end
	end
end

function WorldBoards.start()
	local function all()
		for _, part in CollectionService:GetTagged("BoardFace") do
			render(part)
		end
	end
	all()
	CollectionService:GetInstanceAddedSignal("BoardFace"):Connect(function(part)
		part:WaitForChild("SurfaceGui", 5)
		render(part)
	end)
	ReplicatedStorage:GetAttributeChangedSignal("Leaderboards"):Connect(all)
end

return WorldBoards
