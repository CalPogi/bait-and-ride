--!strict
-- Rewards (board 4.13): Community Chest (group + Discord code + TikTok code), social cards and the
-- code box. Likes/favorites are only prompted, never rewarded (Roblox doesn't allow paying for them).

local AvatarEditorService = game:GetService("AvatarEditorService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local W = require(script.Parent.Parent.Ui.Widgets)
local Actions = require(script.Parent.Parent.Actions)

type Profile = Types.PlayerProfile

local T, S = Theme.T, Theme.S
local STEPS = { "group", "discord", "tiktok" }
local BANNER_H = 150
local CODE_H = 76
local GAP = 12

local Screen = {}
Screen.title = "Rewards"

-- Chest progress on a rope: green check nodes for finished steps, an empty wooden node otherwise.
local function track(parent: Instance, done: { boolean })
	local n = #done
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 78),
		Size = UDim2.new(0.82, 0, 0, 44),
		ZIndex = 2,
		Parent = parent,
	})
	Kit.make("Frame", {
		BackgroundColor3 = Color3.fromHex("e2c48e"),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 20, 0.5, 0),
		Size = UDim2.new(1, -40, 0, 9),
		ZIndex = 2,
		Parent = holder,
	}, { Kit.round(), Kit.stroke(2) })
	for i, d in done do
		local x = (i - 1) / math.max(n - 1, 1)
		local node = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(x, 0.5),
			Position = UDim2.fromScale(x, 0.5),
			Size = UDim2.fromOffset(44, 44),
			ZIndex = 3,
			Parent = holder,
		}, {
			Kit.round(),
			Kit.stroke(3),
			Kit.make("UIGradient", {
				Rotation = 90,
				Color = if d
					then ColorSequence.new(Color3.fromHex("8ee86f"), Color3.fromHex("2f9a3c"))
					else ColorSequence.new(Color3.fromHex("c9a27a"), Color3.fromHex("7d5a3a")),
			}),
		})
		if d then
			Kit.check(26, Theme.PAPER, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 4,
				Parent = node,
			})
		end
	end
end

function Screen.build(ctx)
	local body = ctx.body
	-- Code bar on a plank strip (persistent so typed text survives re-renders).
	local codeBar = W.tag("", CODE_H, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, -120, 0, CODE_H),
		Parent = body,
	})
	local codeLabel = codeBar:FindFirstChild("Label") :: TextLabel
	codeLabel:Destroy()
	Kit.icon("bw-ico-ticket", 64, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 22, 0.5, 0),
		Rotation = -12,
		ZIndex = 2,
		Parent = codeBar,
	})
	local box = Kit.make("TextBox", {
		Text = "",
		PlaceholderText = "ENTER A CODE",
		PlaceholderColor3 = Color3.fromHex("a99c80"),
		Font = Theme.DISPLAY,
		TextSize = T.title,
		TextColor3 = Theme.INK,
		ClearTextOnFocus = false,
		BackgroundColor3 = Color3.fromHex("f3e8d0"),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 104, 0.5, 0),
		Size = UDim2.new(1, -104 - 250, 0, S.btn),
		ZIndex = 2,
		Parent = codeBar,
	}, {
		Kit.corner(12),
		Kit.stroke(3, Color3.fromHex("c9ad83")),
	})
	local redeem = W.button("Redeem", "green", 220, S.btnHero)
	redeem.AnchorPoint = Vector2.new(1, 0.5)
	redeem.Position = UDim2.new(1, -18, 0.5, 0)
	redeem.ZIndex = 2
	redeem.Parent = codeBar
	local rl = redeem:FindFirstChild("Label", true) :: TextLabel
	rl.TextSize = T.title + 2
	Kit.pressable(redeem, function()
		if box.Text ~= "" then
			Actions.send(Remotes.RedeemCode, box.Text)
			box.Text = ""
		end
	end)

	local top = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, -(CODE_H + GAP)),
		Parent = body,
	})

	local function render(p: Profile)
		top:ClearAllChildren()
		local doneList = {}
		local done = 0
		for i, s in STEPS do
			doneList[i] = p.social[s] == true
			if doneList[i] then
				done += 1
			end
		end
		-- Community chest: blue painted board.
		local banner = Kit.make("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.new(1, 0, 0, BANNER_H),
			Parent = top,
		}, {
			Kit.corner(S.radiusSm + 2),
			Kit.stroke(S.stroke),
			Kit.make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromHex("3f9be0"), Color3.fromHex("1d63b0")),
			}),
		})
		W.pins(banner, 10, 10)
		Kit.title("Community\nChest", 46, nil, {
			LineHeight = 0.9,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 34, 0.5, 0),
			ZIndex = 2,
			Parent = banner,
		})
		Kit.make("Frame", {
			BackgroundColor3 = Theme.PAPER,
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(262, 18),
			Size = UDim2.new(0, 3, 1, -36),
			ZIndex = 2,
			Parent = banner,
		})
		local info = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(284, 12),
			Size = UDim2.new(1, -284 - 220, 1, -24),
			ZIndex = 2,
			Parent = banner,
		})
		if p.social.chest then
			Kit.title("Opened. Thanks for being part of the crew!", T.title, nil, {
				Position = UDim2.fromOffset(0, 8),
				ZIndex = 2,
				Parent = info,
			})
		else
			Kit.title("Do all 3 to open it:", T.title - 2, nil, { ZIndex = 2, Parent = info })
			local prizes = Kit.make("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromOffset(0, 0),
				Position = UDim2.fromOffset(0, 34),
				ZIndex = 2,
				Parent = info,
			}, { Kit.list(Enum.FillDirection.Horizontal, 8) })
			Kit.icon("bait-jig", 40, { LayoutOrder = 1, ZIndex = 2, Parent = prizes })
			Kit.title(
				"Glow Jig x10",
				T.title - 2,
				Theme.GOLD,
				{ LayoutOrder = 2, ZIndex = 2, Parent = prizes }
			)
			Kit.title("and", T.label + 1, nil, { LayoutOrder = 3, ZIndex = 2, Parent = prizes })
			Kit.icon("bw-ico-coin", 34, { LayoutOrder = 4, ZIndex = 2, Parent = prizes })
			Kit.title(
				"10M coins",
				T.title - 2,
				Theme.GOLD,
				{ LayoutOrder = 5, ZIndex = 2, Parent = prizes }
			)
		end
		track(info, doneList)
		Kit.icon("treasure-chest", 112, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -60, 0, 2),
			ZIndex = 2,
			Parent = banner,
		})
		local count = Kit.make("Frame", {
			BackgroundColor3 = Color3.fromHex("2d3a46"),
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(1, -116, 1, -12),
			Size = UDim2.fromOffset(120, 36),
			ZIndex = 3,
			Parent = banner,
		}, { Kit.round(), Kit.stroke(2.5, Theme.PAPER) })
		Kit.title(`{done} / 3`, T.title - 2, nil, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 4,
			Parent = count,
		})

		-- Cards
		local cards = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, BANNER_H + GAP),
			Size = UDim2.new(1, 0, 1, -(BANNER_H + GAP)),
			Parent = top,
		}, {
			Kit.make("UIGridLayout", {
				CellSize = UDim2.new(0.25, -12, 1, 0),
				CellPadding = UDim2.fromOffset(16, 0),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local function card(
			order: number,
			hex: string,
			icon: string,
			tag: string,
			title: string,
			prize: string,
			prizeIcon: string?,
			action: (Frame) -> ()
		)
			local color = Color3.fromHex(hex)
			local c = Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				LayoutOrder = order,
				Parent = cards,
			}, {
				Kit.corner(S.radiusSm + 2),
				Kit.stroke(S.stroke),
				Kit.make("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(Color3.fromHex("fffaf0"), Color3.fromHex("f1e1c0")),
				}),
			})
			local rib = Kit.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.new(1, -8, 0, 40),
				ZIndex = 2,
				Parent = c,
			}, {
				Kit.corner(8),
				Kit.stroke(2.5),
				Kit.make("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(
						color:Lerp(Color3.new(1, 1, 1), 0.12),
						color:Lerp(Color3.new(0, 0, 0), 0.2)
					),
				}),
			})
			W.pins(rib, 7, 8)
			Kit.title(title, T.body + 1, nil, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 3,
				Parent = rib,
			})
			W.pill(tag, Color3.fromHex("5a5552"), Theme.PAPER, {
				Font = Theme.DISPLAY,
				TextSize = T.label - 1,
				Size = UDim2.fromOffset(0, 26),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 50),
				ZIndex = 3,
				Parent = c,
			})
			-- Picture on a soft colour swatch.
			Kit.make("Frame", {
				BackgroundColor3 = color,
				BackgroundTransparency = 0.7,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, 140),
				Size = UDim2.new(0.74, 0, 0, 92),
				Rotation = -8,
				ZIndex = 2,
				Parent = c,
			}, { Kit.corner(40) })
			Kit.icon(icon, 116, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, 140),
				ZIndex = 3,
				Parent = c,
			})
			local prizeRow = Kit.make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -(S.btn + 22)),
				Size = UDim2.new(1, -12, 0, 36),
				ZIndex = 3,
				Parent = c,
			}, { Kit.list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center) })
			if prizeIcon then
				Kit.icon(prizeIcon, 34, { LayoutOrder = 1, ZIndex = 3, Parent = prizeRow })
			end
			Kit.text(prize, T.body, {
				Font = Theme.DISPLAY,
				TextColor3 = Theme.INK,
				LayoutOrder = 2,
				ZIndex = 3,
				Parent = prizeRow,
			})
			local slot = Kit.make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -12),
				Size = UDim2.new(1, -24, 0, S.btn + 4),
				ZIndex = 3,
				Parent = c,
			})
			action(slot)
		end
		local function fullButton(
			slot: Frame,
			text: string,
			style: string,
			iconId: string?,
			onClick: () -> ()
		)
			local btn = W.button(text, style, nil, S.btn + 4, iconId)
			W.fill(btn, slot)
			local l = btn:FindFirstChild("Label", true) :: TextLabel
			l.TextSize = T.title - 2
			Kit.pressable(btn, onClick)
		end
		local function claimedChip(slot: Frame)
			W.fill(W.owned("Claimed", nil, S.btn + 4), slot)
		end
		card(
			1,
			"5cbf4a",
			"soc-like",
			"IN GAME",
			"Like + Favorite",
			"Helps the game grow.",
			nil,
			function(slot)
				fullButton(slot, "Favorite", "teal", nil, function()
					pcall(function()
						AvatarEditorService:PromptSetFavorite(
							game.PlaceId,
							Enum.AvatarItemType.Asset,
							true
						)
					end)
				end)
			end
		)
		card(
			2,
			"9a6ae0",
			"soc-group",
			"ROBLOX",
			"Join the Group",
			"Golden Lure x2",
			"bait-golden-lure",
			function(slot)
				if p.social.group then
					claimedChip(slot)
				else
					fullButton(
						slot,
						if Config.GROUP_ID == 0 then "Soon" else "Claim",
						if Config.GROUP_ID == 0 then "locked" else "green",
						if Config.GROUP_ID == 0 then "bw-ico-lock" else nil,
						function()
							Actions.send(Remotes.ClaimSocial, "group")
						end
					)
				end
			end
		)
		card(
			3,
			"3d93e0",
			"bw-ico-chat",
			"DISCORD",
			"Join our Discord",
			"Golden Lure x3",
			"bait-golden-lure",
			function(slot)
				if p.social.discord then
					claimedChip(slot)
				else
					fullButton(slot, "Enter code", "teal", nil, function()
						box:CaptureFocus()
					end)
				end
			end
		)
		card(
			4,
			"ec6fa8",
			"bw-ico-video",
			"TIKTOK",
			"Follow on TikTok",
			"2x Luck 30 min",
			"boost-luck",
			function(slot)
				if p.social.tiktok then
					claimedChip(slot)
				else
					fullButton(slot, "Enter code", "teal", nil, function()
						box:CaptureFocus()
					end)
				end
			end
		)
	end

	return { render = render }
end

return Screen
