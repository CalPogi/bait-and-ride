# Screen mockups, UI v2

`pictures.py` fills `img/`, `kit.py` has the pieces, `play.py` the play screen and weather, `pages.py` every window, the loading screen and the catch, `icons.py` the icon overview (`H=3400 python3 icons.py`). `python3 X.py` writes `out/NAME.dc.html`, `node shoot.js NAME` takes `out/NAME.png` and lists faults ("cut off" and "off screen" are fine only for a list that scrolls on).

Rules
- Phone first: 1600 x 720 is a phone of 800 x 360 points. Text 24 px or more, touch targets 88 px or more (small Claim buttons may be 66). Few words.
- Every window has its own header colour; white outlined letters; fish scales, never wood, cream or beige.
- Green buys, red closes, yellow claims, grey is not possible yet.
- Keep Run, Jump and the thumb stick free when a card opens over the play screen.
- Look at your picture and be harsh: collisions, text too close to an edge, off-centre labels.

Backgrounds: `bg-dock` is the play screen, `bg-wave` and `bg-reveal` are frames of the whole-catch film (`tools/mockup/catch`) at 28.5 s and 44 s with words and rays off.
`publish.py` turns `out/` into the files of board section 15.
