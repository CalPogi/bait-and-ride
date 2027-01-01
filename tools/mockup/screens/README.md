# Screen mockups, UI v2

`kit.py` (pieces), `hud.py` (play screen and its panels), `shop.py` (the finished example of a page; its `item`, `page`, `listing` are shared). `python3 X.py` writes `out/NAME.dc.html`, `node shoot.js NAME` takes `out/NAME.png` and lists faults ("cut off" is fine only for a list that scrolls on).
Pictures: `img/` (icons at 256 px from `assets/art/icons-v2`, fish as `fish-NAME`; make a missing fish from `assets/art/icons/NAME.png` at 400 px at most).

Rules
- Phone first: 1600 x 720 is a phone of 800 x 360 points. Text 24 px or more, touch targets 88 px or more. Few words.
- One thing per screen stands out: the one button that matters. Everything else is calm. Never a grid of equal boxes when a list, a path or one big picture says it better.
- Kiel: "I need a better design with these screens. Something like a column one similar to grow a garden". So: one column that scrolls, tabs at the left side.
- Cream page, wooden header, ink outline, icons-v2 pictures. No new colours, no gradients, no sparkles, no emoji, no white-bordered old icons (fish excepted).
- Rarity is always written, never only a colour.
- Look at your picture and be harsh: collisions, uneven gaps, text too close to an edge, off-centre labels.

Files: `moments.py` (loading, claim, catch, settings), `store.py`, `rebirth.py`, `daily.py`, `index.py`, `icons.py` (the icon overview; also fills `img/` with the icons at 256 px, run it first). Backgrounds: `bg-dock` is the play screen, `bg-wave` and `bg-reveal` are frames of the whole-catch film (`tools/mockup/catch`) at 28.5 s and 44 s with words and rays off.
`publish.py` turns `out/` into the files of board section 15.
