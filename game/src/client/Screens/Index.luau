--!strict
-- Fish Index (board 4.6): every species by rarity, silhouettes until caught, catch counts.
-- Tabs: Base / Fjord / Trench (updates show "coming soon").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Format = require(ReplicatedStorage.Shared.Util.Format)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)

type Profile = Types.PlayerProfile

local T, S = Theme.T, Theme.S
local UPDATES = { Base = 0, Fjord = 1, Trench = 2 }
local LABEL_W = 200
local TILE = 98

local Screen = {}
Screen.title = "Fish Index"

function Screen.build(ctx)
	local body = ctx.body
	local update = 0
	local profile: Profile? = nil

	local bar = Kit.make(
		"Frame",
		{ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), Parent = body }
	)
	local render: (Profile) -> ()
	local tabs, selectTab = W.tabs({ "Base", "Fjord", "Trench" }, function(name)
		update = UPDATES[name]
		if profile then
			render(profile)
		end
	end)
	tabs.AnchorPoint = Vector2.new(0, 0.5)
	tabs.Position = UDim2.fromScale(0, 0.5)
	tabs.Parent = bar
	selectTab("Base")
	-- Progress on a rivet board (board 4.6): count over a long bar.
	local progress = W.woodCard({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(400, 64),
		Parent = bar,
	})
	local countText = Kit.text("", T.title - 2, {
		Font = Theme.DISPLAY,
		TextColor3 = Theme.INK,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		ZIndex = 2,
		Parent = progress,
	})
	local track, fill = W.meter(nil, 18)
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.new(0.5, 0, 1, -10)
	track.Size = UDim2.new(1, -40, 0, 18)
	track.BackgroundColor3 = Color3.fromHex("9b7a56")
	track.ZIndex = 2
	track.Parent = progress

	local listHost = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 76),
		Size = UDim2.new(1, 0, 1, -76),
		Parent = body,
	})

	render = function(p: Profile)
		profile = p
		for _, c in listHost:GetChildren() do
			c:Destroy()
		end
		local found, total = 0, 0
		for _, s in Fish.list do
			if s.update == update then
				total += 1
				if p.index[s.id] then
					found += 1
				end
			end
		end
		countText.Text = `{found} / {total} found`
		W.setMeter(fill, if total > 0 then found / total else 0)
		if update > Config.RELEASED_UPDATE then
			Kit.text(
				`Coming in Update {update}: {if update == 1
					then "Frozen Fjord"
					else "Abyssal Trench"}`,
				T.title,
				{
					Font = Theme.DISPLAY,
					TextColor3 = Theme.INK2,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.4),
					Parent = listHost,
				}
			)
		end
		local list = W.list(14)
		list.Parent = listHost
		for order, rarity in Rarities.list do
			local species = {}
			for _, s in Fish.byRarity[rarity.id] or {} do
				if s.update == update then
					table.insert(species, s)
				end
			end
			if #species > 0 and update <= Config.RELEASED_UPDATE then
				local rowFound = 0
				for _, s in species do
					if p.index[s.id] then
						rowFound += 1
					end
				end
				local row = Kit.make("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = order,
					Parent = list,
				})
				-- Rarity plate: coloured board with the name and a cream "found" pill.
				local colors = W.tierColors(rarity.id)
				local plate = Kit.make("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					Size = UDim2.fromOffset(LABEL_W, TILE),
					Parent = row,
				}, {
					Kit.corner(S.radiusSm),
					Kit.stroke(S.stroke),
					Kit.make("UIGradient", {
						Rotation = 90,
						Color = ColorSequence.new(colors[1], colors[1]:Lerp(colors[2], 0.6)),
					}),
				})
				W.pins(plate, 7, 8)
				Kit.title(rarity.id, T.title - 2, nil, {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 10),
					ZIndex = 2,
					Parent = plate,
				})
				local countPill = Kit.make("Frame", {
					BackgroundColor3 = Color3.fromHex("fff6e2"),
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -10),
					Size = UDim2.new(1, -28, 0, 34),
					ZIndex = 2,
					Parent = plate,
				}, { Kit.corner(10), Kit.stroke(2) })
				Kit.text(`{rowFound} / {#species} found`, T.body, {
					Font = Theme.DISPLAY,
					TextColor3 = Theme.INK,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					ZIndex = 3,
					Parent = countPill,
				})
				local tiles = Kit.make("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(LABEL_W + 14, 0),
					Size = UDim2.new(1, -(LABEL_W + 14), 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = row,
				}, {
					Kit.make("UIGridLayout", {
						CellSize = UDim2.fromOffset(TILE, TILE),
						CellPadding = UDim2.fromOffset(10, 10),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
				})
				for i, s in species do
					local entry = p.index[s.id]
					-- Caught: blue water tile. Not yet: sand tile with a brown silhouette.
					local tile = Kit.make("Frame", {
						BackgroundColor3 = Color3.new(1, 1, 1),
						LayoutOrder = i,
						Parent = tiles,
					}, {
						Kit.corner(S.radiusSm),
						Kit.stroke(
							if entry then S.stroke else 2,
							if entry then Theme.LINE else Color3.fromHex("cdb38a")
						),
						Kit.make("UIGradient", {
							Rotation = 90,
							Color = if entry
								then ColorSequence.new(
									Color3.fromHex("6fd3e6"),
									Color3.fromHex("2a9cc2")
								)
								else ColorSequence.new(
									Color3.fromHex("fbf1dc"),
									Color3.fromHex("eedcb8")
								),
						}),
					})
					local icon = Kit.icon(s.id, 80, {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.47),
						Parent = tile,
					})
					if not entry and icon:IsA("ImageLabel") then
						icon.ImageColor3 = Color3.fromRGB(70, 40, 10)
						icon.ImageTransparency = 0.68
					end
					if entry then
						Kit.title("x" .. entry.count, T.body, nil, {
							AnchorPoint = Vector2.new(1, 1),
							Position = UDim2.new(1, -6, 1, -2),
							ZIndex = 3,
							Parent = tile,
						})
						tile:SetAttribute("Tip", `{s.name} · best {Format.weight(entry.bestKg)}`)
					end
				end
			end
		end
	end

	return { render = render }
end

return Screen
