--!strict
-- Fish Index (design board 15.10): every fish by rarity, dark shapes until caught, one tab per sea.
-- Pieces: Ui/Glossy, in picture px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Format = require(ReplicatedStorage.Shared.Util.Format)

local Canvas = require(script.Parent.Parent.Ui.Canvas)
local Glossy = require(script.Parent.Parent.Ui.Glossy)

type Profile = Types.PlayerProfile
type Surface = Canvas.Surface

local Screen = {}
Screen.title = "Fish Index"
Screen.canvas = true

local WHITE, INK = "ffffff", Glossy.INK
local TABS = { "Base", "Fjord", "Trench" } -- tab i shows update i - 1
local SOON = { [1] = "Frozen Fjord", [2] = "Abyssal Trench" }
local X, Y, W, H = 400, 268, 944, 442
local ACROSS, GAP = 4, 20
local TW, TH = (W - GAP * (ACROSS - 1)) / ACROSS, 210
local PLACE = { -- read off the approved picture, like all numbers here
	box = { 183, 133, 1239, 677 },
	head = 245,
	icon = { 308, 177, 182 },
	title = { 415, 193, 78 },
	cross = { 1256, 144, 105, 99 },
}

local function drawTile(
	s: Surface,
	x: number,
	y: number,
	sp: Types.Species,
	entry: Types.IndexEntry?
)
	local cx = x + TW / 2
	if not entry then
		Glossy.tile(s, "fish-unknown", x, y, TW, TH, Glossy.paint.night)
		Canvas.fitTinted(s, sp.id, cx, y + 104, 176, 124, "081c40", 0.1)
		Canvas.text(s, "???", cx, y + 182, 30, WHITE, INK)
		return
	end
	local look = Glossy.rarity[sp.rarity] or Glossy.rarity.Other
	local tile = Glossy.tile(s, "fish-" .. look.paint, x, y, TW, TH, Glossy.paint[look.paint])
	tile:SetAttribute("Tip", `{sp.name}, best {Format.weight(entry.bestKg)}`)
	Canvas.fit(s, sp.id, cx, y + 108, 176, 128)
	Glossy.chip(s, x + 15, y + 29, 36, look.chip, sp.rarity, nil, true)
	Canvas.text(s, `x{entry.count}`, x + TW - 34, y + 29, 26, WHITE, INK, 56)
	Canvas.text(s, sp.name, cx, y + 182, 30, WHITE, INK, TW - 16)
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local update = 0
	local profile: Profile? = nil
	local list: Surface? = nil -- kept until the tab changes, so a new catch does not scroll back to the top
	local shown = ""

	Glossy.window(s, Glossy.paint.deep, "bw-ico-index", "Fish Index", ctx.close, PLACE)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)
	local _, foot = Canvas.group(s, 0, 0, 1600, 900)

	local fill: () -> ()
	local tabs = Glossy.tabs(s, 208, 274, function(i)
		update, list, shown = i - 1, nil, ""
		fill()
	end, { 171, 138, 13 })
	fill = function()
		local p = profile
		if not p then
			return
		end
		-- by rarity, and in each one the caught fish first
		local sorted: { Types.Species } = {}
		local found = 0
		for _, rarity in Rarities.list do
			for _, caught in { true, false } do
				for _, sp in Fish.byRarity[rarity.id] or {} do
					if sp.update == update and (p.index[sp.id] ~= nil) == caught then
						table.insert(sorted, sp)
						found += if caught then 1 else 0
					end
				end
			end
		end
		local soon = update > Config.RELEASED_UPDATE
		if not list then
			host:ClearAllChildren()
			local hs = Canvas.on(host)
			local column = {}
			for i, name in TABS do
				-- the pictures of the two later seas carry a lock: change them when a sea opens
				table.insert(column, {
					icon = "tab-" .. string.lower(name),
					label = name,
					open = update == i - 1,
				})
			end
			tabs(column)
			local lines = math.ceil(#sorted / ACROSS)
			list = Glossy.column(hs, X, Y, W, H, if soon then 0 else lines * (TH + GAP) - GAP)
		end
		local ls = list :: Surface
		ls.root:ClearAllChildren()
		ls.z = 0
		if soon then
			Canvas.text(ls, SOON[update], X + W / 2, Y + 200, 72, WHITE, INK, W)
			Canvas.text(ls, `Coming in Update {update}`, X + W / 2, Y + 280, 44, WHITE, INK, W)
		else
			for i, sp in sorted do
				local x = X + ((i - 1) % ACROSS) * (TW + GAP)
				drawTile(ls, x, Y + ((i - 1) // ACROSS) * (TH + GAP), sp, p.index[sp.id])
			end
		end
		foot:ClearAllChildren()
		local fs = Canvas.on(foot)
		Glossy.bar(fs, 460, 733, 760, 58, found / math.max(#sorted, 1), `{found} / {#sorted}`)
		Canvas.fit(fs, "treasure-chest", 437, 764, 118, 108)
	end

	return {
		render = function(p: Profile)
			-- coins change all the time: only a new catch is a reason to draw all the tiles again
			local catches = 0
			for _, entry in p.index do
				catches += entry.count
			end
			profile = p
			if shown ~= tostring(catches) then
				shown = tostring(catches)
				fill()
			end
		end,
	}
end

return Screen
