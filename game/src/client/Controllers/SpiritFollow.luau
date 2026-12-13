--!strict
-- Draws each player's equipped spirits as stickers floating by their shoulder (everyone sees
-- everyone's). Reads the "Spirits" player attribute the server publishes ("id,id").
-- One BillboardGui per spirit, bobbing on RenderStepped; rebuilt when the attribute or the
-- character changes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Icons = require(script.Parent.Parent.Ui.Icons)

local SpiritFollow = {}

type Entry = { board: BillboardGui, phase: number, side: number }
local live: { [Player]: { Entry } } = {}

local function clear(player: Player)
	for _, e in live[player] or {} do
		e.board:Destroy()
	end
	live[player] = nil
end

local function build(player: Player)
	clear(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local raw = player:GetAttribute("Spirits")
	if not head or not head:IsA("BasePart") or typeof(raw) ~= "string" or raw == "" then
		return
	end
	local entries: { Entry } = {}
	for i, id in string.split(raw, ",") do
		local image = Icons[id]
		if image then
			local board = Instance.new("BillboardGui")
			board.Name = "Spirit_" .. id
			board.Size = UDim2.fromOffset(64, 64)
			board.LightInfluence = 0
			board.MaxDistance = 120
			board.Adornee = head
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			img.Image = image
			img.ScaleType = Enum.ScaleType.Fit
			img.Parent = board
			board.Parent = head
			table.insert(
				entries,
				{ board = board, phase = i * 1.7, side = if i == 1 then 1 else -1 }
			)
		end
	end
	live[player] = entries
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Spirits"):Connect(function()
		build(player)
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 10)
		build(player)
	end)
	if player.Character then
		build(player)
	end
end

function SpiritFollow.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(clear)
	-- Gentle bob and sway beside the shoulder.
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, entries in live do
			for _, e in entries do
				local bob = math.sin(t * 2 + e.phase) * 0.25
				e.board.StudsOffset = Vector3.new(2.4 * e.side, 0.6 + bob, 0)
			end
		end
	end)
end

return SpiritFollow
