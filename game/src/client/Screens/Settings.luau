--!strict
-- Settings (design board 15.8): two sliders and two switches. Pieces: Ui/Glossy, in picture px.

local UserInputService = game:GetService("UserInputService")

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)
local Settings = require(script.Parent.Parent.Controllers.Settings)

type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Settings"
Screen.canvas = true

local WHITE, INK = "ffffff", Glossy.INK
local X, Y, W, ROW = 222, 236, 1164, 126
local SLIDE_X, SLIDE_W = 700, 470

local function row(s: Surface, i: number, label: string): number
	local y = Y + (i - 1) * (ROW + 14)
	Glossy.slab(s, "row", X, y, W, ROW, Glossy.paint.blue, 22, 5)
	Canvas.text(s, label, X + 48, y + 62, 54, WHITE, INK, 420, "left")
	return y + 62
end

local function slider(s: Surface, i: number, label: string, name: string)
	local cy = row(s, i, label)
	local _, host = Canvas.group(s, SLIDE_X - 40, cy - 50, SLIDE_W + 240, 100)
	local function draw()
		host:ClearAllChildren()
		local hs = Canvas.on(host, SLIDE_X - 40, cy - 50)
		local part = (Settings.now :: any)[name]
		Glossy.bar(hs, SLIDE_X, cy - 18, SLIDE_W, 36, part, "", true)
		Glossy.slab(
			hs,
			"knob",
			SLIDE_X + SLIDE_W * part - 30,
			cy - 30,
			60,
			60,
			Glossy.paint.white,
			30,
			5
		)
		Canvas.text(
			hs,
			`{math.round(part * 100)}%`,
			SLIDE_X + SLIDE_W + 108,
			cy,
			46,
			WHITE,
			INK,
			150
		)
	end
	draw()
	local touch = Canvas.button(s, SLIDE_X - 30, cy - 50, SLIDE_W + 60, 100, function() end)
	local moved: RBXScriptConnection? = nil
	local function follow(at: Vector3, keep: boolean)
		-- the button is 30 px wider than the bar at each end
		local part = (at.X - touch.AbsolutePosition.X) / touch.AbsoluteSize.X * (SLIDE_W + 60)
		part = math.clamp((part - 30) / SLIDE_W, 0, 1)
		Settings.set(name, math.round(part * 20) / 20, keep)
		draw()
	end
	local function stop(at: Vector3?)
		if moved then
			moved:Disconnect()
			moved = nil
			if at then
				follow(at, true)
			else
				Settings.set(name, (Settings.now :: any)[name], true)
			end
		end
	end
	local held: InputObject? = nil
	local function presses(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end
	touch.InputBegan:Connect(function(input)
		if moved or not presses(input) then
			return
		end
		held = input
		moved = UserInputService.InputChanged:Connect(function(other)
			if other == held or other.UserInputType == Enum.UserInputType.MouseMovement then
				follow(other.Position, false)
			end
		end)
		follow(input.Position, false)
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if moved and presses(input) then
			stop(input.Position)
		end
	end)
	touch.Destroying:Connect(function() -- closed with the finger still down
		ended:Disconnect()
		stop(nil)
	end)
end

local function switch(s: Surface, i: number, label: string, name: string)
	local cy = row(s, i, label)
	local _, host = Canvas.group(s, 1080, cy - 50, 290, 100)
	local function draw()
		host:ClearAllChildren()
		local on = (Settings.now :: any)[name]
		local hs = Canvas.on(host, 1080, cy - 50)
		Glossy.button(
			hs,
			1092,
			cy - 42,
			264,
			84,
			if on then "green" else "red",
			if on then "On" else "Off",
			function()
				Settings.set(name, not on, true)
				draw()
			end
		)
	end
	draw()
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	Glossy.window(s, Glossy.paint.steel, "v3-gear", "Settings", ctx.close)
	slider(s, 1, "Music", "music")
	slider(s, 2, "Sounds", "sounds")
	switch(s, 3, "Low graphics", "lowGraphics")
	switch(s, 4, "Camera shake", "shake")
	return {}
end

return Screen
