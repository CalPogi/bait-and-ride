--!strict
-- Talking to a stall keeper: a speech bubble floats in the world beside the keeper, their line types
-- itself out, and the choices sit right under it. The game stays visible and the player can walk off,
-- which ends the talk. Text and choices come from shared/Data/Npcs.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Router = require(script.Parent.Parent.Ui.Router)
local Theme = require(script.Parent.Parent.Ui.Theme)

local W = 330 -- bubble width in design px; scaled to the screen
local LEAVE = 20 -- studs from the keeper that end the talk
local LETTERS_PER_SECOND = 55

local Dialogue = {}

local gui: ScreenGui? = nil
local talking: BasePart? = nil

function Dialogue.close()
	local g = gui
	if not g then
		return
	end
	gui, talking = nil, nil
	g:Destroy()
	ProximityPromptService.Enabled = true
end

function Dialogue.open(key: string, root: BasePart)
	local npc = Npcs[key]
	if not npc then
		return
	end
	Dialogue.close()
	local player = Players.LocalPlayer :: Player
	local camera = workspace.CurrentCamera :: Camera
	local model = root.Parent
	local head = model and model:FindFirstChild("Head")
	local at = if head and head:IsA("BasePart") then head else root
	local scale = math.clamp(camera.ViewportSize.Y / 800, 0.7, 1.3)

	-- a ScreenGui that follows the keeper's head, so the bubble can be kept inside the screen edges
	local g = Kit.make("ScreenGui", {
		Name = "Dialogue",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 5, -- over the HUD, under the screens
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	gui, talking = g, root
	local column = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = g,
	}, {
		Kit.make("UIScale", { Scale = scale }),
		Kit.pad(4),
		Kit.list(Enum.FillDirection.Vertical, 8),
	})
	local bubble = Kit.card({
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		Parent = column,
	})
	Kit.pad(16, 12).Parent = bubble
	Kit.list(Enum.FillDirection.Vertical, 4).Parent = bubble
	Kit.text(
		npc.name,
		20,
		{ TextColor3 = Theme.NAME, Font = Theme.DISPLAY, LayoutOrder = 1, Parent = bubble }
	)
	local line = Kit.text(npc.lines[math.random(#npc.lines)], 19, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxVisibleGraphemes = 0,
		LayoutOrder = 2,
		Parent = bubble,
	})
	Kit.halo(bubble)

	local buttons: { TextButton } = {}
	for i, choice in npc.choices do
		local b = Kit.make("TextButton", {
			Text = choice.label,
			TextSize = 20,
			Font = Theme.DISPLAY,
			TextColor3 = Theme.INK,
			BackgroundColor3 = Theme.PAPER2,
			BackgroundTransparency = Theme.GLASS2,
			AutoButtonColor = true,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 44),
			LayoutOrder = 1 + i,
			Visible = false,
			Parent = column,
		}, { Kit.round(), Kit.stroke(3), Kit.pad(20, 0) })
		Kit.pressable(b, function()
			Dialogue.close()
			if choice.screen then
				Router.open(choice.screen, choice.args)
			end
		end)
		table.insert(buttons, b)
	end

	-- Beside the head, on whichever side of the screen has the room, never past an edge.
	local function place()
		local view = camera.ViewportSize
		local p = camera:WorldToViewportPoint(at.Position)
		local edge = camera:WorldToViewportPoint(at.Position + camera.CFrame.RightVector * 2)
		local size = column.AbsoluteSize
		local gap = math.abs(edge.X - p.X)
		local x = if p.X > view.X * 0.55 then p.X - gap - size.X else p.X + gap
		column.Visible = p.Z > 0
		column.Position = UDim2.fromOffset(
			math.clamp(x, 8, math.max(8, view.X - size.X - 8)),
			math.clamp(p.Y - 60 * scale, 8, math.max(8, view.Y - size.Y - 8))
		)
	end
	place()
	g.Parent = player:WaitForChild("PlayerGui")
	ProximityPromptService.Enabled = false -- the Talk prompt would cover the bubble

	task.spawn(function()
		local n = utf8.len(line.Text) or #line.Text
		local started = os.clock()
		while gui == g and line.MaxVisibleGraphemes < n do
			line.MaxVisibleGraphemes =
				math.min(n, math.floor((os.clock() - started) * LETTERS_PER_SECOND))
			task.wait()
		end
		if gui ~= g then
			return
		end
		for _, b in buttons do
			b.Visible = true
			Kit.pop(b)
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = buttons[1]
		end
	end)
	task.spawn(function()
		while gui == g do
			local char = player.Character
			if
				not char
				or not root:IsDescendantOf(workspace)
				or (char:GetPivot().Position - root.Position).Magnitude > LEAVE
				or Router.isOpen()
			then
				Dialogue.close()
				return
			end
			place()
			RunService.RenderStepped:Wait()
		end
	end)
end

function Dialogue.start()
	-- a keeper that streams out takes its bubble along
	CollectionService:GetInstanceRemovedSignal("Npc"):Connect(function(inst)
		if inst == talking then
			Dialogue.close()
		end
	end)
end

return Dialogue
