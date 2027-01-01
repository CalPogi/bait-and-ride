--!strict
-- A small piece of UI that follows a point in the world, always inside the screen edges and facing the
-- player at a readable size: the interact prompt (Controllers/PromptBubbles) and the casting tip
-- (Controllers/CastTip). Same cream card look as the keepers' speech bubble (Controllers/Dialogue).

local Players = game:GetService("Players")

local Kit = require(script.Parent.Kit)

local Floating = {}

export type Floating = { Gui: ScreenGui, Holder: Frame, place: (at: Vector3) -> () }

-- Parent the content to Holder; call place every frame with the point the holder's bottom centre sits on.
function Floating.new(name: string): Floating
	local gui = Kit.make("ScreenGui", {
		Name = name,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 4, -- over the HUD, under the speech bubble and the screens
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local scale = Kit.make("UIScale", {})
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Visible = false,
		Parent = gui,
	}, { scale, Kit.pad(4) })
	gui.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")

	local function place(at: Vector3)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local view = camera.ViewportSize
		scale.Scale = math.clamp(view.Y / 800, 0.7, 1.3)
		local p = camera:WorldToViewportPoint(at)
		local size = holder.AbsoluteSize
		holder.Visible = p.Z > 0
		holder.Position = UDim2.fromOffset(
			math.clamp(p.X - size.X / 2, 8, math.max(8, view.X - size.X - 8)),
			math.clamp(p.Y - size.Y, 8, math.max(8, view.Y - size.Y - 8))
		)
	end
	return { Gui = gui, Holder = holder, place = place }
end

return Floating
