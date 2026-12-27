--!strict
-- Other players on a ride: the server marks them (attribute "Riding") and their character is moved along
-- the lane by their own screen; here they get a board under their feet and a wake, so it looks like riding.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Riders = {}

type Entry = { board: Model, root: BasePart, drop: number, wake: Trail }
local live: { [Player]: Entry } = {}

local function slab(size: Vector3, color: string, y: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = Color3.fromHex(color)
	p.CFrame = CFrame.new(0, y, 0)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = parent
	return p
end

local function remove(player: Player)
	local e = live[player]
	if e then
		e.board:Destroy()
		live[player] = nil
	end
end

local function add(player: Player)
	remove(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if player == Players.LocalPlayer or not root or not root:IsA("BasePart") then
		return
	end
	local board = Instance.new("Model")
	board.Name = "Board"
	local base = slab(Vector3.new(2.25, 0.36, 6.7), "f2822a", 0, board)
	slab(Vector3.new(2.12, 0.36, 6.5), "ffc42e", 0.05, board)
	slab(Vector3.new(1.72, 0.32, 5.5), "fff6da", 0.095, board)
	board.PrimaryPart = base
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(-0.8, 0, 2), Vector3.new(0.8, 0, 2)
	a.Parent, b.Parent = base, base
	local wake = Instance.new("Trail")
	wake.Attachment0, wake.Attachment1 = a, b
	wake.Lifetime = 1.2
	wake.LightInfluence = 0
	wake.Transparency = NumberSequence.new(0.2, 1)
	wake.WidthScale = NumberSequence.new(1, 4)
	wake.Enabled = false
	wake.Parent = base
	board.Parent = workspace
	live[player] = { board = board, root = root, drop = 3, wake = wake }
end

local function watch(player: Player)
	local function update()
		if player:GetAttribute("Riding") then
			add(player)
		else
			remove(player)
		end
	end
	player:GetAttributeChangedSignal("Riding"):Connect(update)
	player.CharacterRemoving:Connect(function()
		remove(player)
	end)
	update()
end

function Riders.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(remove)
	RunService.RenderStepped:Connect(function()
		for player, e in live do
			local root = e.root
			if not root:IsDescendantOf(workspace) then
				remove(player)
				continue
			end
			local at = root.Position
			-- still on the dock: the fish has only just been hooked
			local out = Vector3.new(at.X, 0, at.Z).Magnitude > 252
			e.board:PivotTo(
				if out then root.CFrame * CFrame.new(0, -e.drop, 0) else CFrame.new(0, -300, 0)
			)
			e.wake.Enabled = out and at.Y < 5
		end
	end)
end

return Riders
