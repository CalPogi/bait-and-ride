--!strict
-- The fish players carry around (attribute "Carrying", shared/CarryCode), drawn by every client for
-- everyone: a small one across both hands in front, a large one over the head, nose forward. The arms are
-- posed over the walking animation. Out of sight while its owner casts or rides.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarryCode = require(ReplicatedStorage.Shared.CarryCode)
local FishCarry = require(ReplicatedStorage.Shared.Data.FishCarry)
local FishSize = require(ReplicatedStorage.Shared.FishSize)
local FishModel = require(script.Parent.Parent.Fish.FishModel)
local State = require(script.Parent.Parent.State)

local NEAR, FAR = 70, 220 -- studs from the camera: moves its fins, is drawn at all
local ARMS =
	{ "RightUpperArm", "LeftUpperArm", "RightLowerArm", "LeftLowerArm", "RightHand", "LeftHand" }

local ARM = 1.9 -- studs from the shoulder to the hand
local UNDER = 0.35 -- how much of a fish fits between level hands and the chin

local Carry = {}

type Arm = { joint: any, turn: CFrame } -- a Motor6D or, on newer avatars, an AnimationConstraint
type Entry = {
	speciesId: string,
	kg: number,
	fish: FishModel.FishModel?,
	gone: number, -- how far it has "swum", for its fins
	root: BasePart,
	hands: { BasePart },
	head: BasePart?,
	arms: { Arm },
	posed: boolean,
	over: boolean,
	along: number, -- where the hands touch its belly, forward and up from its origin, in studs
	low: number,
	top: number, -- its back, up from its origin
	deep: number, -- half as thick as it is
}
local live: { [Player]: Entry } = {}

local function rest(e: Entry)
	if e.posed then
		e.posed = false
		for _, a in e.arms do
			a.joint.Transform = CFrame.identity
		end
	end
end

local function remove(player: Player)
	local e = live[player]
	if e then
		live[player] = nil
		rest(e)
		if e.fish then
			e.fish:destroy()
		end
	end
end

-- The joints that hold up the arms. Only R15 has them; other bodies carry the fish without a pose.
-- drop: how far under the shoulders the hands go, in studs, for one in front.
local function armsOf(character: Model, over: boolean, drop: number): { Arm }
	local down = math.deg(math.asin(math.clamp(drop / ARM, 0, 0.95)))
	local out: { Arm } = {}
	for _, name in ARMS do
		local part = character:FindFirstChild(name)
		for _, joint in if part then part:GetChildren() else {} do
			if joint:IsA("Motor6D") or joint:IsA("AnimationConstraint") then
				local side = if string.sub(name, 1, 5) == "Right" then 1 else -1
				local turn = CFrame.identity
				if string.find(name, "UpperArm") then
					turn = if over
						then CFrame.Angles(math.rad(168), 0, math.rad(8 * side))
						else CFrame.Angles(math.rad(84 - down), 0, math.rad(4 * side))
				elseif string.find(name, "LowerArm") and not over then
					turn = CFrame.Angles(math.rad(14), 0, 0)
				end
				table.insert(out, { joint = joint, turn = turn })
			end
		end
	end
	return out
end

local function build(player: Player)
	remove(player)
	local shown = CarryCode.read(player:GetAttribute(CarryCode.ATTRIBUTE))
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local rig = shown and FishModel.rig(shown.speciesId)
	if not (shown and rig and character and root and root:IsA("BasePart")) then
		return
	end
	local hands: { BasePart } = {}
	for _, name in { "RightHand", "LeftHand" } do
		local hand = character:FindFirstChild(name)
		if hand and hand:IsA("BasePart") then
			table.insert(hands, hand)
		end
	end
	local head = character:FindFirstChild("Head")
	live[player] = {
		speciesId = shown.speciesId,
		kg = shown.weightKg,
		fish = nil,
		gone = 0,
		root = root,
		hands = hands,
		head = if head and head:IsA("BasePart") then head else nil,
		arms = {},
		posed = false,
		over = false,
		along = 0,
		low = 0,
		top = 0,
		deep = 1,
	}
end

-- Made once its picture is here, so it is never grey.
local function dress(player: Player, e: Entry)
	if not FishModel.fetch(e.speciesId) then
		return
	end
	local fish = FishModel.new(e.speciesId, e.kg)
	local rig = FishModel.rig(e.speciesId)
	local character = e.root.Parent
	if not (fish and rig and character and character:IsA("Model")) then
		live[player] = nil -- no model for this one: don't try again every frame
		return
	end
	local low, high = rig.box[1], rig.box[2]
	local long = (high[1] - low[1]) * fish.scale
	local tall = (high[3] - low[3]) * fish.scale
	e.over = FishSize.overhead(long, tall)
	local touch = FishCarry[e.speciesId] or { (low[1] + high[1]) / 2, low[3] }
	e.along, e.low = touch[1] * fish.scale, touch[2] * fish.scale
	e.deep = math.max(-low[2], high[2]) * fish.scale
	e.top = high[3] * fish.scale
	e.arms = armsOf(character, e.over, e.top - e.low - UNDER)
	e.fish = fish
end

local function hidden(player: Player): boolean
	return player:GetAttribute("Riding") == true
		or (player == Players.LocalPlayer and State.showing)
end

local function hold(e: Entry): CFrame
	local look = e.root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local at = e.root.Position + (if e.over then Vector3.new(0, 2.9, 0) else look * 1.4)
	if #e.hands == 2 then
		at = (e.hands[1].Position + e.hands[2].Position) / 2
	end
	if e.over then
		return CFrame.lookAlong(at - look * e.along + Vector3.new(0, 0.1 - e.low, 0), look)
	end
	local across = look:Cross(Vector3.yAxis)
	at += look * (e.deep * 0.5 + 0.2) - across * e.along + Vector3.new(0, -0.05 - e.low, 0)
	local head = e.head
	if head then -- whatever the avatar's size: its back stays under the chin
		at = Vector3.new(at.X, math.min(at.Y, head.Position.Y - head.Size.Y / 2 - e.top), at.Z)
	end
	return CFrame.lookAlong(at, across)
end

local function watch(player: Player)
	player:GetAttributeChangedSignal(CarryCode.ATTRIBUTE):Connect(function()
		build(player)
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("LeftHand", 5)
		build(player)
	end)
	player.CharacterRemoving:Connect(function()
		remove(player)
	end)
	if player.Character then
		build(player)
	end
end

function Carry.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(remove)

	-- After the walking animation has set the joints, before they move the body.
	RunService.PreSimulation:Connect(function()
		for player, e in live do
			if e.fish and not hidden(player) then
				e.posed = true
				for _, a in e.arms do
					a.joint.Transform = a.turn
				end
			else
				rest(e)
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local t = os.clock()
		for player, e in live do
			if not e.root:IsDescendantOf(workspace) then
				remove(player)
				continue
			end
			local far = (e.root.Position - camera.CFrame.Position).Magnitude
			if hidden(player) or far > FAR then
				if e.fish and e.fish.model.Parent then
					e.fish.model.Parent = nil
				end
				continue
			end
			if not e.fish then
				dress(player, e)
			end
			local fish = e.fish
			if not fish then
				continue
			end
			if far < NEAR then
				e.gone += dt * 1.2
				fish:step(hold(e), e.gone, 0.6, 0, t)
			else
				fish:place(hold(e))
			end
			if not fish.model.Parent then
				fish.model.Parent = workspace
				fish:glow(true)
			end
		end
	end)
end

return Carry
