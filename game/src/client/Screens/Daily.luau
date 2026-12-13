--!strict
-- Daily (board 4.12): login streak road (Day 3 Epic fish, Day 7 Legendary), three daily bounties
-- and the bounty chest, all on one page. Rewards (codes, socials) has its own menu button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Daily = require(ReplicatedStorage.Shared.Data.Daily)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local T, S = Theme.T, Theme.S

local function nextDay(p: Profile): (number, boolean)
	local today = Daily.today()
	local d = p.daily
	if d.lastDay == today then
		return d.streak, true
	elseif d.lastDay == today - 1 then
		return (d.streak % #Daily.STREAK) + 1, false
	end
	return 1, false
end

local function clock(seconds: number): string
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	return `{h} h {m} m`
end

local DAY_COLORS = { "95a4b3", "5cbf4a", "3d93e0", "9a6ae0", "9a6ae0", "ec7fb0", "f2b630" }
local DIFF_COLORS = { Easy = "4fbf4a", Medium = "2f86d6", Hard = "e0483e" }
-- Sizes from board 4.12 (design px): day cards ~120 wide with the icon ~45% of the card, Day 7
-- half as wide again, the chest panel ~40% of the width.
local TOP_H = 200
local MEDAL_W = 186
local DAY_W, BIG_W, ARROW_W = 114, 168, 14
local CHEST_W = 440
local SIGN_H = 64

-- Coloured ribbon strip with outlined white text (day headers, difficulty tags).
local function ribbon(text: string, hex: string, size: number, props: { [string]: any }): Frame
	local c = Color3.fromHex(hex)
	local f = Kit.make("Frame", props, {
		Kit.corner(8),
		Kit.stroke(2.5),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(
				c:Lerp(Color3.new(1, 1, 1), 0.15),
				c:Lerp(Color3.new(0, 0, 0), 0.18)
			),
		}),
	})
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	Kit.title(text, size, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = (props.ZIndex or 1) + 1,
		Parent = f,
	})
	return f
end

-- Section sign: wooden plank with an icon and a big outlined title (board 4.12).
local function sign(text: string, iconId: string, width: number, parent: Instance): Frame
	local f = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(width, SIGN_H),
		ZIndex = 4,
		Parent = parent,
	})
	W.plank("grey", f, SIGN_H)
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
		Parent = f,
	}, { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) })
	Kit.icon(iconId, SIGN_H - 6, { LayoutOrder = 1, ZIndex = 5, Parent = row })
	Kit.title(text, T.display + 2, nil, { LayoutOrder = 2, ZIndex = 5, Parent = row })
	return f
end

-- Teal timer pill ("Next in 4 h 57 m").
local function timerPill(text: string, props: { [string]: any }): Frame
	local f = Kit.make("Frame", props, {
		Kit.round(),
		Kit.stroke(2.5),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("3ec7d6"), Color3.fromHex("168fa6")),
		}),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }),
		Kit.list(Enum.FillDirection.Horizontal, 6),
	})
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.AutomaticSize = Enum.AutomaticSize.X
	local dial = Kit.make("Frame", {
		BackgroundColor3 = Theme.PAPER,
		Size = UDim2.fromOffset(24, 24),
		LayoutOrder = 1,
		ZIndex = f.ZIndex + 1,
		Parent = f,
	}, { Kit.round(), Kit.stroke(2) })
	Kit.make("Frame", {
		BackgroundColor3 = Theme.LINE,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(2, 7),
		ZIndex = f.ZIndex + 2,
		Parent = dial,
	})
	Kit.title(text, T.body, nil, { LayoutOrder = 2, ZIndex = f.ZIndex + 1, Parent = f })
	return f
end

local Screen = {}
Screen.title = "Daily"

function Screen.build(ctx)
	local body = ctx.body
	local page = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = body,
	})

	local function render(p: Profile)
		page:ClearAllChildren()
		local day, claimed = nextDay(p)
		local resetIn = clock(Daily.secondsToRollover())

		-- Streak medal ------------------------------------------------------------------------
		local medalBox = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(MEDAL_W, TOP_H),
			Parent = page,
		})
		local medal = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(120, 120),
			ZIndex = 2,
			Parent = medalBox,
		}, {
			Kit.round(),
			Kit.stroke(4),
			Kit.gradient(Color3.fromHex("ffe58a"), Color3.fromHex("e09a12")),
		})
		Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(92, 92),
			ZIndex = 2,
			Parent = medal,
		}, { Kit.round(), Kit.stroke(3, Color3.fromHex("b8730a")) })
		Kit.title(
			tostring(if claimed then p.daily.streak else math.max(day - 1, 0)),
			64,
			Theme.GOLD,
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52),
				ZIndex = 3,
				Parent = medal,
			}
		)
		-- Gold laurels round the medal (board 4.12).
		local laurels = Kit.icon("bw-laurels", 100, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(MEDAL_W / 2, 66),
			ZIndex = 1,
			Parent = medalBox,
		}) :: ImageLabel
		laurels.ScaleType = Enum.ScaleType.Stretch
		laurels.Size = UDim2.fromOffset(MEDAL_W, 118)
		ribbon("Days in a row", "e5483d", T.body, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 104),
			Size = UDim2.fromOffset(MEDAL_W - 4, 40),
			ZIndex = 3,
			Parent = medalBox,
		})
		local tp = timerPill(if claimed then `Next in {resetIn}` else "Ready!", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.fromOffset(0, 40),
			ZIndex = 3,
			Parent = medalBox,
		})
		tp.Name = "Timer"

		-- Day cards ----------------------------------------------------------------------------
		local days = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(MEDAL_W + 10, 0),
			Size = UDim2.new(1, -(MEDAL_W + 10), 0, TOP_H),
			Parent = page,
		}, { Kit.list(Enum.FillDirection.Horizontal, 2) })
		for i, reward in Daily.STREAK do
			local isToday = i == day and not claimed
			local done = i < day or (i == day and claimed)
			local big = i == #Daily.STREAK
			if i > 1 then
				Kit.title("›", 40, Theme.GOLD, {
					AutomaticSize = Enum.AutomaticSize.None,
					Size = UDim2.fromOffset(ARROW_W, 40),
					LayoutOrder = i * 2 - 1,
					Parent = days,
				})
			end
			local tile = Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromOffset(if big then BIG_W else DAY_W, TOP_H),
				LayoutOrder = i * 2,
				Parent = days,
			}, {
				Kit.corner(S.radiusSm),
				Kit.make("UIGradient", {
					Rotation = 90,
					Color = if big
						then ColorSequence.new(Color3.fromHex("fff1b0"), Color3.fromHex("f0a81a"))
						else ColorSequence.new(
							Color3.fromHex("fff8e8"),
							Color3.fromHex("efdcb6")
						),
				}),
			})
			local ring = Kit.stroke(
				if isToday then 5 elseif big then 4 else S.stroke,
				if isToday then Theme.GOLD elseif big then Color3.fromHex("b8730a") else Theme.LINE
			)
			ring.Parent = tile
			ribbon(
				`Day {i}`,
				DAY_COLORS[i] or "95a4b3",
				if big then T.display - 4 else T.title - 2,
				{
					Position = UDim2.fromOffset(4, 4),
					Size = UDim2.new(1, -8, 0, if big then 44 else 38),
					ZIndex = 2,
					Parent = tile,
				}
			)
			local icon = Kit.icon(reward.icon, if big then 132 else 88, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, if big then 0.5 else 0.42),
				ZIndex = 2,
				Parent = tile,
			})
			if done and icon:IsA("ImageLabel") then
				icon.ImageTransparency = 0.35
			end
			if big then
				Kit.title(reward.label, T.title, nil, {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -10),
					ZIndex = 3,
					Parent = tile,
				})
			else
				Kit.text(reward.label, T.body + 1, {
					Font = Theme.DISPLAY,
					TextColor3 = Theme.INK,
					TextWrapped = true,
					LineHeight = 0.9,
					AutomaticSize = Enum.AutomaticSize.None,
					Size = UDim2.new(1, -8, 0, 46),
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, if done or isToday then -40 else -10),
					ZIndex = 2,
					Parent = tile,
				})
			end
			if done then
				Kit.check(30, Color3.fromHex("3fbf4a"), {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, 2, 0, 30),
					ZIndex = 4,
					Parent = tile,
				})
				local strip = ribbon("Claimed", "4fbf4a", T.body, {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -6),
					Size = UDim2.new(1, -12, 0, 34),
					ZIndex = 3,
					Parent = tile,
				})
				strip.Name = "Claimed"
			elseif isToday then
				local claim = W.button("Claim", "green", nil, 38)
				claim.AutomaticSize = Enum.AutomaticSize.None
				claim.Size = UDim2.new(1, -8, 0, 38)
				claim.AnchorPoint = Vector2.new(0.5, 1)
				claim.Position = UDim2.new(0.5, 0, 1, -4)
				claim.ZIndex = 3
				claim.Parent = tile
				Kit.pressable(claim, function()
					Actions.send(Remotes.ClaimDaily)
				end)
			end
		end

		-- Bounties -----------------------------------------------------------------------------
		local LOW_Y = TOP_H + 14
		local left = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, LOW_Y),
			Size = UDim2.new(1, -(CHEST_W + 16), 1, -LOW_Y),
			Parent = page,
		})
		local box = W.woodCard({
			Position = UDim2.fromOffset(0, 30),
			Size = UDim2.new(1, 0, 1, -30),
			Parent = left,
		})
		sign("Daily Bounties", "bw-ico-daily", 360, left).Position = UDim2.fromOffset(14, 0)
		timerPill(`New in {resetIn}`, {
			Position = UDim2.fromOffset(388, 12),
			Size = UDim2.fromOffset(0, 40),
			ZIndex = 4,
			Parent = left,
		})
		local rows = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, 44),
			Size = UDim2.new(1, -24, 1, -54),
			ZIndex = 2,
			Parent = box,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.new(1, 0, 1 / 3, -6),
				CellPadding = UDim2.fromOffset(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local list = p.bounties.list
		local claimedCount = 0
		for i, b in list do
			if b.claimed then
				claimedCount += 1
			end
			local ready = b.progress >= b.target and not b.claimed
			local row = Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				LayoutOrder = i,
				ZIndex = 2,
				Parent = rows,
			}, {
				Kit.corner(S.radiusSm),
				Kit.stroke(2, if ready then Color3.fromHex("3fbf4a") else Color3.fromHex("c9a77a")),
				Kit.make("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(Color3.fromHex("fffaf0"), Color3.fromHex("f2e3c4")),
				}),
			})
			-- Board rows lead with big art (~100 px) under the difficulty tag.
			Kit.icon(b.icon, 96, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 16, 0.5, 6),
				ZIndex = 3,
				Parent = row,
			})
			ribbon(string.upper(b.difficulty), DIFF_COLORS[b.difficulty] or "8a55e6", T.caption, {
				Position = UDim2.fromOffset(6, 4),
				Size = UDim2.fromOffset(86, 24),
				Rotation = -6,
				ZIndex = 4,
				Parent = row,
			})
			Kit.text(b.title, T.body + 1, {
				Font = Theme.DISPLAY,
				TextColor3 = Theme.INK,
				TextWrapped = true,
				LineHeight = 0.95,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				AutomaticSize = Enum.AutomaticSize.None,
				Position = UDim2.fromOffset(128, 10),
				Size = UDim2.new(1, -128 - 180, 0, 52),
				ZIndex = 3,
				Parent = row,
			})
			local track = Kit.make("Frame", {
				BackgroundColor3 = Color3.fromHex("4a4440"),
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 128, 1, -10),
				Size = UDim2.new(1, -128 - 190, 0, 26),
				ClipsDescendants = true,
				ZIndex = 3,
				Parent = row,
			}, { Kit.round(), Kit.stroke(2) })
			Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Size = UDim2.fromScale(math.clamp(b.progress / b.target, 0, 1), 1),
				ZIndex = 3,
				Parent = track,
			}, { Kit.round(), Kit.gradient(Color3.fromHex("8ee86f"), Color3.fromHex("2f9a3c")) })
			Kit.title(`{math.min(b.progress, b.target)} / {b.target}`, T.label, nil, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 4,
				Parent = track,
			})
			-- Reward block on the right, behind a dashed line.
			local reward = Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.new(0, 164, 1, -12),
				ZIndex = 3,
				Parent = row,
			}, {
				Kit.corner(10),
				Kit.make("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(Color3.fromHex("eef5d6"), Color3.fromHex("d6e6ae")),
				}),
			})
			for k = 0, 5 do
				Kit.make("Frame", {
					BackgroundColor3 = Color3.fromHex("b99a70"),
					BorderSizePixel = 0,
					Position = UDim2.new(0, -8, k / 6, 2),
					Size = UDim2.new(0, 2, 1 / 12, 0),
					ZIndex = 3,
					Parent = reward,
				})
			end
			if b.claimed then
				W.fill(W.owned("Claimed", nil, 40), reward)
			elseif ready then
				local c = W.button("Claim", "green", nil, 40, b.reward.icon)
				W.fill(c, reward)
				Kit.pressable(c, function()
					Actions.send(Remotes.ClaimBounty, i)
				end)
			else
				local rr = Kit.make("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 4,
					Parent = reward,
				}, { Kit.list(Enum.FillDirection.Vertical, -4, Enum.HorizontalAlignment.Center) })
				local l = rr:FindFirstChildOfClass("UIListLayout") :: UIListLayout
				l.VerticalAlignment = Enum.VerticalAlignment.Center
				Kit.icon(b.reward.icon, 58, { LayoutOrder = 1, ZIndex = 4, Parent = rr })
				Kit.title(b.reward.label, T.body, nil, {
					TextWrapped = true,
					LineHeight = 0.85,
					AutomaticSize = Enum.AutomaticSize.Y,
					Size = UDim2.new(1, -8, 0, 0),
					LayoutOrder = 2,
					ZIndex = 4,
					Parent = rr,
				})
			end
		end

		-- Bounty chest -------------------------------------------------------------------------
		local right = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, LOW_Y),
			Size = UDim2.new(0, CHEST_W, 1, -LOW_Y),
			Parent = page,
		})
		local cbox = W.woodCard({
			Position = UDim2.fromOffset(0, 30),
			Size = UDim2.new(1, 0, 1, -30),
			Parent = right,
		})
		local cs = sign("Bounty Chest", "treasure-chest", 340, right)
		cs.AnchorPoint = Vector2.new(0.5, 0)
		cs.Position = UDim2.fromScale(0.5, 0)
		-- Big chest on a gold sunburst (board 4.12), then the count plank, loot and Open.
		local rays = Kit.icon("bw-sunburst", 200, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 104),
			ImageColor3 = Color3.fromHex("ffe28a"),
			ImageTransparency = 0.2,
			ZIndex = 2,
			Parent = cbox,
		})
		rays.Size = UDim2.fromOffset(240, 190)
		Kit.icon("treasure-chest", 144, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 104),
			ZIndex = 3,
			Parent = cbox,
		})
		local done = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 170),
			Size = UDim2.fromOffset(280, 48),
			ZIndex = 3,
			Parent = cbox,
		})
		W.plank("grey", done, 48)
		Kit.title(`{claimedCount} / {#list} done`, T.display, nil, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 4,
			Parent = done,
		})
		local loot = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 228),
			Size = UDim2.new(1, -28, 1, -228 - S.btnHero - 22),
			ZIndex = 2,
			Parent = cbox,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.new(1 / 3, -6, 1, 0),
				CellPadding = UDim2.fromOffset(9, 0),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for i, r in Daily.CHEST do
			local t = Kit.make("Frame", {
				BackgroundColor3 = Color3.fromHex("fff8e8"),
				LayoutOrder = i,
				ZIndex = 2,
				Parent = loot,
			}, { Kit.corner(10), Kit.stroke(2, Color3.fromHex("c9a77a")) })
			local ic = Kit.icon(r.icon, 60, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 4),
				Size = UDim2.fromScale(0.62, 0.62),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				ZIndex = 3,
				Parent = t,
			})
			ic.Name = "Icon"
			Kit.title(r.label, T.body, nil, {
				TextWrapped = true,
				LineHeight = 0.85,
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.new(1, -6, 0.36, 0),
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -2),
				ZIndex = 3,
				Parent = t,
			})
		end
		local slot = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.fromOffset(300, S.btnHero),
			ZIndex = 3,
			Parent = cbox,
		})
		if p.bounties.chest then
			W.fill(W.owned("Opened", nil, S.btnHero), slot)
		else
			local ready = claimedCount == #list and #list > 0
			local open = W.button(
				"Open",
				if ready then "gold" else "locked",
				nil,
				S.btnHero,
				if ready then nil else "bw-ico-lock"
			)
			W.fill(open, slot)
			local l = open:FindFirstChild("Label", true) :: TextLabel
			l.TextSize = T.title + 2
			Kit.pressable(open, function()
				Actions.send(Remotes.ClaimBountyChest)
			end)
		end
		local _ = Format
	end

	return { render = render }
end

return Screen
