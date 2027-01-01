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
local LOOK: { [string]: { string } } = { -- rarity → tile paint, chip colour
	Common = { "teal", "0f7f86" },
	Uncommon = { "leaf", "17782a" },
	Rare = { "blue", "1356c4" },
	Epic = { "purple", "5b21b0" },
	Legendary = { "yellow", "c46a05" },
	Mythic = { "pink", "b3246f" },
}
local OTHER = { "red", "8c1226" } -- Divine, Secret
local X, Y, W, H = 402, 232, 960, 484
local ACROSS, GAP = 4, 14
local TW, TH = (W - GAP * (ACROSS - 1)) / ACROSS, 212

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
		Canvas.fitTinted(s, sp.id, cx, y + 92, 180, 120, "081c40", 0.1)
		Canvas.text(s, "???", cx, y + 184, 32, WHITE, INK)
		return
	end
	local look = LOOK[sp.rarity] or OTHER
	local tile = Glossy.tile(s, "fish-" .. look[1], x, y, TW, TH, Glossy.paint[look[1]])
	tile:SetAttribute("Tip", `{sp.name}, best {Format.weight(entry.bestKg)}`)
	Canvas.fit(s, sp.id, cx, y + 102, 186, 124)
	Glossy.chip(s, x + 10, y + 26, 32, look[2], sp.rarity)
	Canvas.text(s, `x{entry.count}`, x + TW - 34, y + 26, 26, WHITE, INK, 56)
	Canvas.text(s, sp.name, cx, y + 184, 32, WHITE, INK, TW - 16)
end

function Screen.build(ctx)
	local s = Glossy.on(ctx.body)
	local update = 0
	local profile: Profile? = nil
	local list: Surface? = nil -- kept until the tab changes, so a new catch does not scroll back to the top
	local shown = ""

	Glossy.window(s, Glossy.paint.deep, "bw-ico-index", "Fish Index", ctx.close)
	local _, host = Canvas.group(s, 0, 0, 1600, 900)
	local _, foot = Canvas.group(s, 0, 0, 1600, 900)

	local function fill()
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
			for i, name in TABS do
				local y = Y + (i - 1) * 164
				Glossy.tab(
					hs,
					206,
					y,
					178,
					152,
					"tab-" .. string.lower(name),
					name,
					update == i - 1
				)
				if i - 1 > Config.RELEASED_UPDATE then
					Canvas.fit(hs, "bw-ico-lock", 352, y + 84, 48, 52)
				end
				Canvas.button(hs, 206, y, 178, 152, function()
					update, list, shown = i - 1, nil, ""
					fill()
				end)
			end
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
		Glossy.bar(fs, X + 46, 742, 820, 46, found / math.max(#sorted, 1), `{found} / {#sorted}`)
		Canvas.fit(fs, "bw-ico-index", X + 40, 764, 84, 84)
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
