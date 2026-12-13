--!strict
-- Full-screen draw reveal (Brain/Design/Draws.md, reference: gacha wish screens such as Genshin's).
-- No panel frame: a night sky over the sea.
--   1. A shooting star crosses the sky in the colour of the best rarity in the pull (the tell).
--   2. A flash, then each prize on its own: glow burst, big art, name, rarity stars, NEW / refund.
--      Tap to go on; Skip jumps to the end.
--   3. Ten-pulls end on a row of tall cards, best first, with OK and Again.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local W = require(script.Parent.Widgets)

local T, S = Theme.T, Theme.S

export type Item = {
	name: string,
	icon: string,
	rarity: string,
	label: string?, -- perk / stat / amount line
	new: boolean,
	refund: number,
}

local RANK: { [string]: number } = {
	Common = 1,
	Uncommon = 2,
	Rare = 3,
	Epic = 4,
	Legendary = 5,
	Mythic = 6,
}

local SKY_TOP = Color3.fromRGB(14, 24, 48)
local SKY_BOT = Color3.fromRGB(29, 62, 92)
local CARD_W, CARD_H = 124, 380

local DrawReveal = {}

local current: ScreenGui? = nil

local function tween(obj: Instance, info: TweenInfo, props: { [string]: any }): Tween
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function stars(rarity: string, size: number, color: Color3): TextLabel
	local label = Kit.text(string.rep("★", RANK[rarity] or 1), size, {
		Font = Theme.BODY_HEAVY,
		TextColor3 = color,
	})
	Kit.make("UIStroke", { Thickness = 2, Color = Theme.LINE, Parent = label })
	return label
end

-- Night sky with twinkling stars and a sea glow along the bottom.
local function sky(parent: Instance)
	local bg = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = parent,
	}, {
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(SKY_TOP, SKY_BOT) }),
	})
	Kit.make("Frame", {
		BackgroundColor3 = Theme.TEAL1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.3),
		Parent = bg,
	}, {
		Kit.make("UIGradient", {
			Rotation = -90,
			Transparency = NumberSequence.new(0.7, 1),
		}),
	})
	local rng = Random.new(7)
	for _ = 1, 46 do
		local size = rng:NextInteger(2, 5)
		local dot = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = rng:NextNumber(0.1, 0.6),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber(0, 0.72)),
			Size = UDim2.fromOffset(size, size),
			Parent = bg,
		}, { Kit.round() })
		local info = TweenInfo.new(
			rng:NextNumber(0.8, 2.2),
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true,
			rng:NextNumber(0, 1.5)
		)
		tween(dot, info, { BackgroundTransparency = 0.9 })
	end
	return bg
end

-- Soft round glow (radial look from a circle with a transparency gradient).
-- UIGradient is linear only, so the radial falloff is faked with stacked translucent circles:
-- the centre gets every layer and the rim only the outermost one. Resize the returned holder.
local GLOW_LAYERS = 14
local function glow(parent: Instance, color: Color3, size: number, z: number): Frame
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
		Parent = parent,
	})
	for i = 1, GLOW_LAYERS do
		local f = i / GLOW_LAYERS
		Kit.make("Frame", {
			BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), (1 - f) * 0.6),
			BackgroundTransparency = 0.91,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(f, f),
			ZIndex = z,
			Parent = holder,
		}, { Kit.round() })
	end
	return holder
end

-- Rotating light rays behind the art (Epic and up).
local function rays(parent: Instance, color: Color3, z: number): Frame
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(760, 760),
		ZIndex = z,
		Parent = parent,
	})
	for i = 0, 7 do
		Kit.make("Frame", {
			BackgroundColor3 = color,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, 46, 1, 0),
			Rotation = i * 22.5,
			ZIndex = z,
			Parent = holder,
		}, {
			Kit.make("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0.3),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	tween(
		holder,
		TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	return holder
end

local function shootingStar(stage: Frame, color: Color3): number
	local streak = Kit.make("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(-0.05, 0.08),
		Size = UDim2.fromOffset(420, 8),
		Rotation = 24,
		ZIndex = 5,
		Parent = stage,
	}, {
		Kit.round(),
		Kit.make("UIGradient", { Transparency = NumberSequence.new(1, 0) }),
	})
	local head = glow(streak, color, 70, 6)
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(1, 0.5)
	Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(16, 16),
		ZIndex = 7,
		Parent = streak,
	}, { Kit.round() })
	local fly = 1.1
	tween(streak, TweenInfo.new(fly, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.fromScale(0.62, 0.62),
	})
	task.delay(fly, function()
		streak:Destroy()
	end)
	return fly
end

local function flash(stage: Frame, color: Color3)
	local f = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1):Lerp(color, 0.25),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 50,
		Parent = stage,
	})
	tween(
		f,
		TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 1 }
	)
	task.delay(0.55, function()
		f:Destroy()
	end)
end

-- One prize, full screen.
local function single(stage: Frame, item: Item): Frame
	local colors = W.tierColors(item.rarity)
	local rank = RANK[item.rarity] or 1
	local page = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 10,
		Parent = stage,
	})
	local center = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(10, 10),
		ZIndex = 10,
		Parent = page,
	})
	if rank >= 4 then
		rays(center, colors[1], 10)
	end
	local g = glow(center, colors[1], 120, 11)
	tween(g, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(560, 560),
	})
	local art = Kit.icon(item.icon, 330, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 12,
		Parent = center,
	})
	local scale = Kit.make("UIScale", { Scale = 0.2, Parent = art })
	tween(
		scale,
		TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)
	-- Gentle bob once it lands.
	task.delay(0.6, function()
		if art.Parent then
			tween(
				art,
				TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = UDim2.new(0.5, 0, 0.5, -12) }
			)
		end
	end)

	-- Name block, low on the screen.
	local info = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(900, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 12,
		Parent = page,
	}, { Kit.list(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Center) })
	if item.new then
		W.pill("NEW", Theme.GOLD, Color3.fromHex("4a3200"), {
			TextSize = T.label,
			Size = UDim2.fromOffset(0, 32),
			LayoutOrder = 0,
			ZIndex = 12,
			Parent = info,
		})
	end
	Kit.title(item.name, T.hero, nil, { LayoutOrder = 1, ZIndex = 12, Parent = info })
	local st = stars(item.rarity, T.display, colors[1])
	st.LayoutOrder = 2
	st.ZIndex = 12
	st.Parent = info
	local sub = if item.refund > 0
		then `Already yours · +{item.refund} pearls`
		else `{item.rarity}{if item.label
				and not string.find(item.name, item.label, 1, true)
			then "  ·  " .. item.label
			else ""}`
	Kit.title(sub, T.title, if item.refund > 0 then Color3.fromHex("ffd1e6") else nil, {
		LayoutOrder = 3,
		ZIndex = 12,
		Parent = info,
	})
	-- Text rises in after the art.
	local infoScale = Kit.make("UIScale", { Scale = 0.6, Parent = info })
	tween(
		infoScale,
		TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.25),
		{
			Scale = 1,
		}
	)
	return page
end

-- Tall result card for the ten-pull row.
local function tallCard(item: Item): Frame
	local colors = W.tierColors(item.rarity)
	local card = Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
	}, {
		Kit.corner(16),
		Kit.stroke(S.stroke),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(colors[1], colors[2]:Lerp(SKY_TOP, 0.35)),
		}),
	})
	-- Light band behind the art.
	Kit.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(CARD_W - 6, 120),
		BackgroundTransparency = 0.55,
		Parent = card,
	}, {
		Kit.make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	Kit.icon(item.icon, CARD_W - 8, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		ZIndex = 2,
		Parent = card,
	})
	if item.new then
		W.pill("NEW", Theme.GOLD, Color3.fromHex("4a3200"), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 10),
			ZIndex = 3,
			Parent = card,
		})
	end
	local st = stars(item.rarity, T.label, Theme.PAPER)
	st.AnchorPoint = Vector2.new(0.5, 1)
	st.Position = UDim2.new(0.5, 0, 1, -62)
	st.ZIndex = 3
	st.Parent = card
	local name = Kit.title(item.name, T.label, nil, {
		AutomaticSize = Enum.AutomaticSize.None,
		TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -10, 0, 52),
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 3,
		Parent = card,
	})
	name.TextScaled = false
	if item.refund > 0 then
		local chip = W.pill(`+{item.refund} pearls`, Theme.PEARL, Theme.PAPER, {
			TextSize = T.label,
			Size = UDim2.fromOffset(0, 30),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 1, 18),
			ZIndex = 4,
			Parent = card,
		})
		chip.Font = Theme.DISPLAY
	end
	return card
end

function DrawReveal.close()
	if current then
		current:Destroy()
		current = nil
	end
end

-- items: in draw order. onAgain: draw the same count again (nil hides the button).
function DrawReveal.play(items: { Item }, againText: string?, onAgain: (() -> ())?)
	DrawReveal.close()
	if #items == 0 then
		return
	end
	local player = Players.LocalPlayer :: Player
	local gui = Kit.make("ScreenGui", {
		Name = "DrawReveal",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 30,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	current = gui
	sky(gui)
	-- Design stage, scaled to fit like the HUD (1600×900).
	local stage = Kit.make("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Theme.DESIGN_W, Theme.DESIGN_H),
		Parent = gui,
	})
	local uiScale = Kit.make("UIScale", { Parent = stage })
	local function fit()
		local s = gui.AbsoluteSize
		uiScale.Scale = math.min(s.X / Theme.DESIGN_W, s.Y / Theme.DESIGN_H)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local best = items[1]
	for _, it in items do
		if (RANK[it.rarity] or 0) > (RANK[best.rarity] or 0) then
			best = it
		end
	end
	local bestColor = W.tierColors(best.rarity)[1]

	-- Tap anywhere to go on.
	local tap = Kit.make("TextButton", {
		Name = "Tap",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 40,
		Parent = stage,
	})
	local skip = W.button("Skip", "grey", 150, S.btnHero)
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -40, 0, 36)
	skip.ZIndex = 45
	skip.Parent = stage

	local step = 0 -- 0 = star, 1..n = singles, n+1 = summary
	local page: Frame? = nil
	local busyUntil = os.clock() + shootingStar(stage, bestColor)

	local function finishRow()
		if page then
			page:Destroy()
		end
		skip.Visible = false
		tap.Visible = false
		local sorted = table.clone(items)
		table.sort(sorted, function(a, b)
			return (RANK[a.rarity] or 0) > (RANK[b.rarity] or 0)
		end)
		local endPage = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 10,
			Parent = stage,
		})
		page = endPage
		if #items > 1 then
			local row = Kit.make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.47),
				Size = UDim2.fromOffset(0, CARD_H),
				AutomaticSize = Enum.AutomaticSize.X,
				ZIndex = 10,
				Parent = endPage,
			}, { Kit.list(Enum.FillDirection.Horizontal, 14, Enum.HorizontalAlignment.Center) })
			for i, it in sorted do
				local slot = Kit.make("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(CARD_W, CARD_H),
					LayoutOrder = i,
					ZIndex = 10,
					Parent = row,
				})
				local card = tallCard(it)
				card.Position = UDim2.fromOffset(160, 0)
				card.Visible = false
				card.Parent = slot
				task.delay(0.07 * i, function()
					if card.Parent then
						card.Visible = true
						tween(card, Theme.SLIDE, { Position = UDim2.fromOffset(0, 0) })
					end
				end)
			end
		end
		local buttons = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -48),
			Size = UDim2.fromOffset(0, S.btnHero + 8),
			AutomaticSize = Enum.AutomaticSize.X,
			ZIndex = 20,
			Parent = endPage,
		}, { Kit.list(Enum.FillDirection.Horizontal, 18, Enum.HorizontalAlignment.Center) })
		local ok = W.button("OK", "green", 240, S.btnHero + 8)
		ok.LayoutOrder = 1
		ok.Parent = buttons
		Kit.pressable(ok, DrawReveal.close)
		if onAgain then
			local again = W.button(againText or "Again", "orange", nil, S.btnHero + 8, "pearl")
			again.LayoutOrder = 2
			again.Parent = buttons
			Kit.pressable(again, onAgain)
		end
	end

	local function advance()
		if os.clock() < busyUntil then
			return
		end
		step += 1
		if step > #items then
			finishRow()
			return
		end
		if step == 1 then
			flash(stage, bestColor)
		end
		if page then
			page:Destroy()
		end
		page = single(stage, items[step])
		busyUntil = os.clock() + 0.45
		-- A single draw keeps its big reveal and puts the buttons under it.
		if #items == 1 then
			task.delay(0.5, function()
				if gui.Parent and page then
					local keep = page
					page = nil
					finishRow()
					if keep then
						keep.Parent = page
					end
				end
			end)
		end
	end

	Kit.pressable(tap :: any, advance)
	Kit.pressable(skip, function()
		busyUntil = 0
		step = #items
		advance()
	end)
	-- The star leads straight into the first reveal.
	task.delay(busyUntil - os.clock(), function()
		if gui.Parent and step == 0 then
			advance()
		end
	end)
end

return DrawReveal
