--!strict
-- Small UI kit: builds the chunky outlined style of the mockups from plain Instances.

local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local Audio = require(script.Parent.Parent.Audio)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)

local Kit = {}

type Props = { [string]: any }

function Kit.make(className: string, props: Props?, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = nil
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
		-- A UIGradient multiplies the background colour; Roblox's default grey would dull it.
		if
			child:IsA("UIGradient")
			and inst:IsA("GuiObject")
			and (props == nil or props.BackgroundColor3 == nil)
		then
			inst.BackgroundColor3 = Color3.new(1, 1, 1)
		end
	end
	inst.Parent = parent
	return inst
end

function Kit.corner(radius: number): UICorner
	return Kit.make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Kit.round(): UICorner
	return Kit.make("UICorner", { CornerRadius = UDim.new(1, 0) })
end

function Kit.stroke(thickness: number, color: Color3?): UIStroke
	return Kit.make("UIStroke", {
		Thickness = thickness,
		Color = color or Theme.LINE,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Kit.gradient(top: Color3, bottom: Color3): UIGradient
	return Kit.make("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = 90,
	})
end

function Kit.pad(x: number, y: number?): UIPadding
	local yy = y or x
	return Kit.make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, yy),
		PaddingBottom = UDim.new(0, yy),
	})
end

-- A bold check mark drawn from two rounded bars. The "✓" character isn't in FredokaOne or Gotham,
-- so Roblox draws it in a thin fallback font that looks out of place next to bold labels.
function Kit.check(size: number, color: Color3, props: Props?): Frame
	local p: Props = {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
	}
	for k, v in props or {} do
		p[k] = v
	end
	local holder = Kit.make("Frame", p)
	local thick = math.max(2, math.floor(size * 0.18 + 0.5))
	-- (centre x, centre y, length) as fractions of size, plus rotation in degrees
	for _, bar in { { 0.29, 0.66, 0.40, 45 }, { 0.62, 0.52, 0.80, -50 } } do
		Kit.make("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(bar[1], bar[2]),
			Size = UDim2.new(bar[3], thick * 0.5, 0, thick),
			Rotation = bar[4],
			Parent = holder,
		}, { Kit.make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	return holder
end

function Kit.list(
	dir: Enum.FillDirection,
	gap: number,
	align: Enum.HorizontalAlignment?
): UIListLayout
	return Kit.make("UIListLayout", {
		FillDirection = dir,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		-- Rows centre their items vertically; columns stack from the top.
		VerticalAlignment = if dir == Enum.FillDirection.Vertical
			then Enum.VerticalAlignment.Top
			else Enum.VerticalAlignment.Center,
	})
end

-- Rounded see-through cream card with the dark outline, for anything floating over the world.
function Kit.card(props: Props): Frame
	local radius = props.Radius or 20
	local clean = table.clone(props)
	clean.Radius = nil -- our option, not a Frame property
	local f = Kit.make("Frame", clean, { Kit.corner(radius), Kit.stroke(3) })
	if props.BackgroundColor3 == nil then
		f.BackgroundColor3 = Theme.PAPER
	end
	if props.BackgroundTransparency == nil then
		f.BackgroundTransparency = Theme.GLASS
	end
	return f
end

-- Plain text. size is in design pixels.
function Kit.text(text: string, size: number, props: Props?): TextLabel
	local p: Props = {
		Text = text,
		TextSize = size,
		Font = Theme.BODY,
		TextColor3 = Theme.INK,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
	}
	for k, v in props or {} do
		p[k] = v
	end
	return Kit.make("TextLabel", p)
end

-- Display text: white (or coloured) chunky font with a thick dark outline ("gt" in the mockups).
function Kit.title(text: string, size: number, color: Color3?, props: Props?): TextLabel
	local label = Kit.text(text, size, props)
	label.Font = Theme.DISPLAY
	label.TextColor3 = color or Theme.PAPER
	Kit.make("UIStroke", {
		Thickness = math.max(2, size / 9),
		Color = Theme.LINE,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = label,
	})
	return label
end

-- A thin cream edge around the plain text on a see-through card, so it reads over dark wood and rock.
-- Call it once the card's text exists. Outlined titles and labels with their own fill are left alone.
function Kit.halo(card: Instance)
	for _, d in card:GetDescendants() do
		if
			d:IsA("TextLabel")
			and d.BackgroundTransparency == 1
			and not d:FindFirstChildWhichIsA("UIStroke")
		then
			Kit.make("UIStroke", {
				Thickness = 2,
				Color = Theme.PAPER,
				Transparency = 0.15,
				LineJoinMode = Enum.LineJoinMode.Round,
				Parent = d,
			})
		end
	end
end

local FALLBACK_COLORS = {
	rod = Color3.fromRGB(120, 168, 214),
	bait = Color3.fromRGB(255, 176, 102),
	ride = Color3.fromRGB(110, 210, 200),
	ui = Color3.fromRGB(150, 200, 255),
	wx = Color3.fromRGB(255, 214, 120),
}

-- A failed image fetch (flaky connection) leaves an ImageLabel blank for the whole session.
-- Re-assign the image a few times, backing off, until it reports loaded. One that is still on its way is
-- left alone: blanking it would only make a slow picture flicker or start over.
function Kit.retryImage(image: ImageLabel | ImageButton)
	task.spawn(function()
		local delay = 2
		for _ = 1, 5 do
			task.wait(delay)
			if image.IsLoaded or not image.Parent then
				return
			end
			local asset = image.Image
			if
				asset ~= ""
				and ContentProvider:GetAssetFetchStatus(asset) ~= Enum.AssetFetchStatus.Loading
			then
				image.Image = ""
				image.Image = asset
			end
			delay *= 2
		end
	end)
end

-- Icon by id; draws a placeholder until the PNG has been uploaded (see Icons.luau).
function Kit.icon(id: string, size: number, props: Props?): GuiObject
	local asset = Icons[id]
	local base: Props = {
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	}
	for k, v in props or {} do
		base[k] = v
	end
	if asset then
		base.Image = asset
		base.ScaleType = Enum.ScaleType.Fit
		local image = Kit.make("ImageLabel", base)
		Kit.retryImage(image)
		return image
	end
	local prefix = string.match(id, "^(%a+)%-") or ""
	base.BackgroundTransparency = 0
	base.BackgroundColor3 = FALLBACK_COLORS[prefix] or Color3.fromRGB(120, 205, 235)
	local words = string.split(string.gsub(id, "^%a+%-", ""), "-")
	local initials = ""
	for i = 1, math.min(2, #words) do
		initials ..= string.upper(string.sub(words[i], 1, 1))
	end
	local frame = Kit.make("Frame", base, { Kit.corner(math.floor(size * 0.3)) })
	local label = Kit.title(initials, math.floor(size * 0.42), nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	label.Parent = frame
	return frame
end

-- Press feedback: a quick scale pop. Returns the button for chaining.
function Kit.pressable(button: GuiButton, onActivated: () -> ()): GuiButton
	local scale = button:FindFirstChildOfClass("UIScale")
		or Kit.make("UIScale", { Parent = button })
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, Theme.FAST, { Scale = 0.92 }):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, Theme.POP, { Scale = 1 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, Theme.POP, { Scale = 1 }):Play()
	end)
	button.Activated:Connect(function()
		Audio.play("click")
		onActivated()
	end)
	return button
end

function Kit.pop(gui: GuiObject)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	scale.Scale = 0.6
	TweenService:Create(scale, Theme.POP, { Scale = 1 }):Play()
end

return table.freeze(Kit)
