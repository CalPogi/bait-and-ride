--!strict
-- One place for the HUD's colours, fonts and motion, matching the chibi v3 mockups.

local TweenInfo_ = TweenInfo

return table.freeze({
	-- Boardwalk look (2026-12-07): dark wood outlines and ink on cream paper.
	LINE = Color3.fromRGB(74, 45, 26), -- every outline
	INK = Color3.fromRGB(66, 42, 26),
	INK2 = Color3.fromRGB(128, 98, 70),
	PAPER = Color3.fromRGB(255, 250, 238),
	PAPER2 = Color3.fromRGB(246, 236, 214),
	-- Cream cards over the world are see-through (Kiel, 2026-12-26). Full screens stay solid.
	GLASS = 0.5, -- the card
	GLASS2 = 0.35, -- key caps, chips and choices on or beside a card
	PRESSED = 0.1, -- a pressed key: orange over blue water turns olive when more shows through
	NAME = Color3.fromRGB(196, 84, 0), -- orange name line on a see-through card
	PEARL = Color3.fromRGB(236, 120, 170), -- pearl prices and counts
	GOLD = Color3.fromRGB(255, 210, 58),
	CASH = Color3.fromRGB(255, 225, 90),
	INCOME = Color3.fromRGB(159, 245, 154),
	RED = Color3.fromRGB(255, 91, 91),
	GREEN1 = Color3.fromRGB(126, 232, 127),
	GREEN2 = Color3.fromRGB(47, 158, 63),
	TEAL1 = Color3.fromRGB(111, 220, 234),
	TEAL2 = Color3.fromRGB(20, 155, 181),
	ORANGE1 = Color3.fromRGB(255, 193, 99),
	ORANGE2 = Color3.fromRGB(255, 138, 31),
	PURPLE1 = Color3.fromRGB(201, 169, 255),
	PURPLE2 = Color3.fromRGB(122, 82, 214),
	NIGHT = Color3.fromRGB(29, 51, 71),

	DISPLAY = Enum.Font.FredokaOne, -- big chunky text with outlines
	BODY = Enum.Font.GothamBold,
	BODY_HEAVY = Enum.Font.GothamBlack,

	-- Design canvas. All sizes below are design px; one UIScale maps them to the screen.
	-- Desktop/tablet fits 1600×900 (16:9; 1080p → 1.2×). Wide phones fit 1200×560 so the HUD stays readable
	-- (≈0.7× on a 844×390 phone: 16 px captions ≈ 11 pt, 72 px slots ≈ 50 pt touch targets).
	DESIGN_W = 1600,
	DESIGN_H = 900,
	PHONE_W = 1300,
	PHONE_H = 600,

	-- Type scale: every piece of HUD text uses one of these.
	T = table.freeze({
		caption = 18, -- tags, counts, slot numbers, small print
		label = 21, -- button labels under icons, card subtitles
		body = 23, -- card titles, chips, toast lines
		title = 30, -- travel buttons, panel headings
		display = 38, -- Cast button label, big status
		hero = 58, -- coins
		huge = 110, -- landed distance
	}),

	-- Size scale: every control uses one of these.
	S = table.freeze({
		edge = 20, -- margin from the screen edge
		gap = 10, -- between sibling controls
		pad = 14, -- inside cards
		radius = 18,
		radiusSm = 12,
		stroke = 3,
		control = 60, -- travel buttons, chips
		controlIcon = 52,
		menu = 76, -- menu button square
		menuIcon = 50,
		slot = 92, -- hotbar slot
		slotIcon = 70,
		card = 260, -- side card width
		tile = 46, -- stock tile
		tileIcon = 36,
		pill = 24, -- count / tag pills
		-- Buttons: three heights only.
		btnSm = 40, -- inside cards and tiles
		btn = 48, -- bars, detail cards, dialogs
		btnHero = 56, -- the one main action on a screen
	}),

	FAST = TweenInfo_.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	POP = TweenInfo_.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	SLIDE = TweenInfo_.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	COUNT = TweenInfo_.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
})
