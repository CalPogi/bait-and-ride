--!strict
-- Fish Index (board 4.6): every species by rarity, silhouettes until caught, catch counts.
-- Tabs: Base / Fjord / Trench (updates show "coming soon").
-- Drawn with Ui/Canvas at the numbers of tools/ui-match/mock-index.ps1 (Base tab), in board px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Format = require(ReplicatedStorage.Shared.Util.Format)

local Canvas = require(script.Parent.Parent.Ui.Canvas)

type Profile = Types.PlayerProfile

local Screen = {}
Screen.title = "Fish Index"
Screen.canvas = true

local WHITE = Color3.new(1, 1, 1)
local INK = "2a211c"
local OUTL = "3c3434"
local TABS = { "Base", "Fjord", "Trench" } -- tab i shows update i - 1
local SOON = { [1] = "Frozen Fjord", [2] = "Abyssal Trench" }
-- plate-<rarity> layers exist for these; Divine and Secret use plate-grey.
local PLATES =
	{ Common = true, Uncommon = true, Rare = true, Epic = true, Legendary = true, Mythic = true }
local TRACK_Y = { 316, 664 } -- scroll thumb travel (top edge), board px

function Screen.build(ctx)
	local s = Canvas.on(ctx.body)
	local update = 0
	local profile: Profile? = nil

	-- panel, title, close
	Canvas.opaque(s, "shop-panel", 118, 95, 1432, 818)
	Canvas.img(s, "title-sign", 834 - 254.5, 3, 509, 170)
	Canvas.pill(s, "bw-ico-index", 90, 74, "Fish Index", 62, "3e2818", 834, 96, 12)
	local tw = Canvas.textW("Fish Index", 62)
	local tcx = 834 - (90 + 12 + tw) / 2 + 90 + 12 + tw / 2
	Canvas.img(s, "title-wave", tcx - 80, 126, 160, 24)
	Canvas.fit(s, "close-button", 1494, 128, 128, 128)
	Canvas.button(s, 1430, 64, 128, 128, ctx.close)

	-- tabs (Shop size 246x80, 14 apart), redrawn when the selection changes
	local tabsS, tabsFrame = Canvas.group(s, 192, 176, 766, 80)
	local render: (Profile) -> ()
	local function drawTabs()
		tabsFrame:ClearAllChildren()
		tabsS.z = 0
		for i, name in TABS do
			local tx, sel = 192 + (i - 1) * 260, update == i - 1
			Canvas.img(tabsS, if sel then "tab-teal" else "tab-wood", tx, 176, 246, 80)
			Canvas.pill(
				tabsS,
				"tab-" .. string.lower(name),
				56,
				52,
				name,
				36,
				if sel then "04262c" else "3e3430",
				tx + 123,
				216,
				10
			)
			Canvas.button(tabsS, tx, 176, 246, 80, function()
				update = i - 1
				drawTabs()
				if profile then
					render(profile)
				end
			end)
		end
	end
	drawTabs()

	-- progress board
	Canvas.capped(s, "head-card", 982, 176, 494, 80)
	local count = Canvas.text(s, "0 / 0 found", 1229, 199, 28, INK, nil, 300)
	Canvas.capped(s, "bar-track", 1000, 216, 458, 30)
	local fill = Canvas.capped(s, "bar-fill", 1004, 219, 44, 24)

	-- rarity rows scroll inside x 192..1428, y 278..832 (plate 210x118, then 8 tiles of 118, 10 apart)
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 0
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Position = UDim2.fromOffset(192, 278)
	list.Size = UDim2.fromOffset(1236, 554)
	s.z += 1
	list.ZIndex = s.z
	list.Parent = ctx.body
	local ls = Canvas.on(list, 192, 278)

	Canvas.opaque(s, "scroll-track", 1440, 278, 36, 554)
	local thumb = Canvas.opaque(s, "scroll-thumb", 1446, TRACK_Y[1], 24, 130)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		local range = math.max(list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y, 1)
		local f = math.clamp(list.CanvasPosition.Y / range, 0, 1)
		thumb.Position = UDim2.fromOffset(1446, TRACK_Y[1] + f * (TRACK_Y[2] - TRACK_Y[1]))
	end)

	render = function(p: Profile)
		profile = p
		list:ClearAllChildren()
		ls.z = 0
		local found, total = 0, 0
		for _, sp in Fish.list do
			if sp.update == update then
				total += 1
				if p.index[sp.id] then
					found += 1
				end
			end
		end
		Canvas.setText(count, `{found} / {total} found`)
		fill.Visible = found > 0
		fill.Size = UDim2.fromOffset(math.max(44, 450 * found / math.max(total, 1)), 24)

		local y = 278
		if update > Config.RELEASED_UPDATE then
			Canvas.text(
				ls,
				`Coming in Update {update}: {SOON[update]}`,
				810,
				555,
				44,
				WHITE,
				"3e2818",
				1100
			)
		else
			for _, rarity in Rarities.list do
				local species = {}
				for _, sp in Fish.byRarity[rarity.id] or {} do
					if sp.update == update then
						table.insert(species, sp)
					end
				end
				if #species > 0 then
					if y > 278 then
						local line = Instance.new("Frame")
						line.BackgroundColor3 = Color3.fromHex("d2b48c")
						line.BorderSizePixel = 0
						line.Position = UDim2.fromOffset(0, y - 14 - 278)
						line.Size = UDim2.fromOffset(1236, 2)
						line.ZIndex = 1
						line.Parent = list
					end
					-- caught fish first, as on the mock
					local caught, rest = {}, {}
					for _, sp in species do
						table.insert(if p.index[sp.id] then caught else rest, sp)
					end
					local rowFound = #caught
					species = table.move(rest, 1, #rest, rowFound + 1, caught)
					local plate = if PLATES[rarity.id]
						then "plate-" .. string.lower(rarity.id)
						else "plate-grey"
					Canvas.opaque(ls, plate, 192, y, 210, 118)
					Canvas.text(ls, rarity.id, 297, y + 33, 32, WHITE, OUTL, 170)
					Canvas.text(ls, `{rowFound} / {#species} found`, 297, y + 86, 24, INK, nil, 160)
					for i, sp in species do
						local x = 414 + ((i - 1) % 8) * 128
						local ty = y + ((i - 1) // 8) * 128
						local cx, entry = x + 59, p.index[sp.id]
						if entry then
							local tile = Canvas.opaque(ls, "idx-tile-caught", x, ty, 118, 118)
							tile:SetAttribute(
								"Tip",
								`{sp.name} · best {Format.weight(entry.bestKg)}`
							)
							Canvas.fitOpaque(ls, sp.id, cx, ty + 56, 100, 84)
							Canvas.text(ls, `x{entry.count}`, x + 96, ty + 98, 24, WHITE, OUTL, 60)
						else
							Canvas.opaque(ls, "idx-tile-empty", x, ty, 118, 118)
							Canvas.fitTinted(ls, sp.id, cx, ty + 59, 96, 80, "7a5a3a", 0.45)
						end
					end
					y += math.max(118, math.ceil(#species / 8) * 128 - 10) + 28
				end
			end
			y -= 28
		end
		list.CanvasSize = UDim2.fromOffset(0, math.max(554, y - 278))
	end

	return { render = render }
end

return Screen
