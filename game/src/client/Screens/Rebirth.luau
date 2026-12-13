--!strict
-- Rebirth (board 4.7): portal with requirements and the Rebirth button, what you gain, what you keep
-- and lose, and the rebirth road of tank-slot unlocks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local T, S = Theme.T, Theme.S

local Screen = {}
Screen.title = "Rebirth"

function Screen.build(ctx)
	local body = ctx.body
	local leftW = if ctx.compact then 360 else 420

	local function render(p: Profile)
		for _, c in body:GetChildren() do
			c:Destroy()
		end
		local next = p.rebirths + 1
		local coinsOk = p.coins >= Rebirth.COST_COINS
		local rodOk = p.ownedRods[Rebirth.REQUIRED_ROD] == true
		local species = Economy.speciesCaught(p)
		local speciesOk = species >= Rebirth.REQUIRED_SPECIES
		local ready = coinsOk and rodOk and speciesOk

		-- Left: the purple rebirth card (board 4.6): title, emblem, cream requirement rows, button.
		local portal = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.new(0, leftW, 1, 0),
			Parent = body,
		}, {
			Kit.corner(S.radiusSm + 4),
			Kit.stroke(S.stroke),
			Kit.make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromHex("7a4fd6"), Color3.fromHex("4a2a9e")),
			}),
			Kit.pad(14),
		})
		local col = Kit.make(
			"Frame",
			{ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = portal },
			{ Kit.list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Center) }
		)
		Kit.title(`Rebirth {next}`, T.display + 4, nil, { LayoutOrder = 1, Parent = col })
		Kit.title(
			`You are Rebirth {p.rebirths} now.`,
			T.label + 2,
			nil,
			{ LayoutOrder = 2, Parent = col }
		)
		Kit.icon("bw-ico-rebirth", 132, { LayoutOrder = 3, Parent = col })
		local function req(
			order: number,
			icon: string,
			text: string,
			frac: number,
			ok: boolean,
			need: string
		)
			local r = Kit.make("Frame", {
				BackgroundColor3 = Color3.fromHex("fff3dc"),
				Size = UDim2.new(1, 0, 0, 50),
				LayoutOrder = order,
				Parent = col,
			}, { Kit.corner(S.radiusSm), Kit.stroke(2) })
			Kit.icon(icon, 38, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 8, 0.5, 0),
				Parent = r,
			})
			Kit.text(
				text,
				T.label,
				{ Font = Theme.DISPLAY, Position = UDim2.fromOffset(54, 5), Parent = r }
			)
			local track, fill = W.meter(nil, 10)
			track.Position = UDim2.fromOffset(54, 30)
			track.Size = UDim2.new(1, -150, 0, 10)
			track.Parent = r
			W.setMeter(fill, frac)
			if ok then
				W.checkBadge(28, Color3.fromHex("4fcf5c"), {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 0),
					Parent = r,
				})
			else
				W.pill(need, Color3.fromHex("e2d6bf"), Theme.INK, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Parent = r,
				})
			end
		end
		req(
			4,
			"coins",
			`{Format.short(Rebirth.COST_COINS)} coins`,
			p.coins / Rebirth.COST_COINS,
			coinsOk,
			Format.short(p.coins)
		)
		req(
			5,
			Rebirth.REQUIRED_ROD,
			"Own the " .. Gear.rodById[Rebirth.REQUIRED_ROD].name,
			if rodOk then 1 else 0,
			rodOk,
			"No"
		)
		req(
			6,
			"bw-ico-fish",
			`Index {Rebirth.REQUIRED_SPECIES} species`,
			species / Rebirth.REQUIRED_SPECIES,
			speciesOk,
			`{species}/{Rebirth.REQUIRED_SPECIES}`
		)
		local go = W.button(
			"Rebirth",
			if ready then "gold" else "locked",
			leftW - 28,
			Theme.S.btnHero,
			if ready then nil else "bw-ico-lock"
		)
		go.LayoutOrder = 7
		go.Parent = col
		Kit.title(
			if ready
				then "Ready! Tap Rebirth to go again."
				elseif
					not speciesOk
				then `Catch {Rebirth.REQUIRED_SPECIES - species} more species to unlock.`
				elseif not rodOk then `Buy the {Gear.rodById[Rebirth.REQUIRED_ROD].name} to unlock.`
				else "Save up 500M coins to unlock.",
			T.caption,
			nil,
			{ LayoutOrder = 8, Parent = col }
		)
		Kit.pressable(go, function()
			if ready then
				Actions.send(Remotes.Rebirth)
			end
		end)

		-- Right column: plank band headers over ribbon cards, as on the board.
		local rightCol = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(leftW + 16, 0),
			Size = UDim2.new(1, -(leftW + 16), 1, 0),
			Parent = body,
		}, { Kit.list(Enum.FillDirection.Vertical, 8) })
		local gainBand = W.band("You gain (forever):", "grey", 38)
		gainBand.LayoutOrder = 1
		gainBand.Parent = rightCol
		local gains = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 132),
			LayoutOrder = 2,
			Parent = rightCol,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.new(0.25, -8, 1, 0),
				CellPadding = UDim2.fromOffset(10, 0),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local unlock = Rebirth.slotUnlocks[next] or Rebirth.slotUnlocks[#Rebirth.slotUnlocks]
		local gainList = {
			{ `{unlock.slot} Unlocked`, Color3.fromHex("2bb3c9"), "bw-ico-tank", "to buy" },
			{
				`×{Rebirth.coinMult(next)} coins`,
				Color3.fromHex("5fbf4a"),
				"bw-ico-coins",
				`Up from ×{Rebirth.coinMult(p.rebirths)}`,
			},
			{
				`+{Rebirth.PEARLS_PER_REBIRTH} pearls`,
				Color3.fromHex("3f8fe0"),
				"pearl",
				"For spirits & draws",
			},
			{ "Title", Color3.fromHex("9a6ae6"), "bw-ico-trophy", `Rebirth {next}` },
		}
		for i, g in gainList do
			local box, content = W.ribbonBox(g[1], g[2], 28)
			box.LayoutOrder = i
			box.Parent = gains
			Kit.icon(g[3], 58, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 2),
				Parent = content,
			})
			Kit.text(g[4], T.label, {
				Font = Theme.DISPLAY,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -8),
				Parent = content,
			})
		end
		local kr = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 124),
			LayoutOrder = 3,
			Parent = rightCol,
		}, {
			Kit.make(
				"UIGridLayout",
				{ CellSize = UDim2.new(0.5, -5, 1, 0), CellPadding = UDim2.fromOffset(10, 0) }
			),
		})
		local function iconBox(title: string, items: { { string } })
			local box, content = W.ribbonBox(title, Color3.fromHex("2bb3c9"), 32)
			box.Parent = kr
			local row = Kit.make("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Parent = content,
			}, {
				Kit.make(
					"UIGridLayout",
					{ CellSize = UDim2.new(0.25, 0, 1, -6), CellPadding = UDim2.new() }
				),
			})
			for _, it in items do
				local cell = Kit.make("Frame", { BackgroundTransparency = 1, Parent = row })
				Kit.icon(it[1], 46, {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.fromScale(0.5, 0),
					Parent = cell,
				})
				Kit.text(it[2], T.caption - 2, {
					Font = Theme.DISPLAY,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromScale(0.5, 1),
					Parent = cell,
				})
			end
		end
		iconBox("YOU KEEP", {
			{ "bw-ico-fish", "Tank Fish" },
			{ "bw-ico-index", "Index" },
			{ "bw-ico-ticket", "Passes" },
			{ "pearl", "Pearls" },
		})
		iconBox("RESETS", {
			{ "bw-ico-coins", "Coins" },
			{ "bw-ico-rod", "Rods" },
			{ "bw-ico-surf", "Rides" },
			{ "bw-ico-bait", "Bait" },
		})
		local roadBand = W.band("Rebirth Road", "grey", 38)
		roadBand.LayoutOrder = 4
		roadBand.Parent = rightCol
		-- Road: numbered nodes on a rope with a wooden tag under each (gold = your next unlock).
		local road = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 120),
			LayoutOrder = 5,
			Parent = rightCol,
		})
		local count = #Rebirth.slotUnlocks
		local NODE = 52
		Kit.make("Frame", {
			BackgroundColor3 = Color3.fromHex("c9a46a"),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0.5 / count, 0, 0, 10 + NODE / 2),
			Size = UDim2.new(1 - 1 / count, 0, 0, 6),
			Parent = road,
		}, { Kit.round(), Kit.stroke(1.5) })
		local nodes = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = road,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.fromScale(1 / count, 1),
				CellPadding = UDim2.new(),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for i, u in Rebirth.slotUnlocks do
			local done = p.rebirths >= u.rebirth
			local isNext = not done and (i == 1 or p.rebirths >= Rebirth.slotUnlocks[i - 1].rebirth)
			local locked = u.rebirth >= 5 and not done and not isNext
			local cell =
				Kit.make("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Parent = nodes })
			local dot = Kit.make("Frame", {
				BackgroundColor3 = if isNext
					then Color3.fromHex("ffc93c")
					elseif done then Color3.fromHex("8e6a3e")
					else Color3.fromHex("7a6553"),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 10),
				Size = UDim2.fromOffset(NODE, NODE),
				ZIndex = 2,
				Parent = cell,
			}, { Kit.round(), Kit.stroke(if isNext then 4 else 3) })
			if locked then
				Kit.icon("bw-ico-lock", 34, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					ZIndex = 3,
					Parent = dot,
				})
			else
				Kit.title(tostring(u.rebirth), T.title, nil, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					ZIndex = 3,
					Parent = dot,
				})
			end
			local tag = Kit.make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 10 + NODE + 6),
				Size = UDim2.new(1, -8, 0, 40),
				Parent = cell,
			})
			W.plank(if isNext then "gold" else "grey", tag, 40)
			Kit.title(u.slot, T.caption, nil, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 2,
				Parent = tag,
			})
		end
	end

	return { render = render }
end

return Screen
