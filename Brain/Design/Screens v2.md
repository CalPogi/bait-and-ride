# Screens v2

New play screen, shops and menus, drawn with [[Icons v2]]. What they were learned from: [[Roblox menu references]].

**Newest: version 3, generated with ChatGPT, is the look to follow (Kiel: "I love the rest"). Play screen, Rebirth, bait shop and weather card are done, pictures in `assets/art/ui/generated/`; the other screens still show version 2. Still to fix: the candy-shaped fish on the pellets can, and the old top buttons behind Rebirth and Shop.**

**Status 2027-01-02 (Manila): version 2 is on the design board, section 15, waiting for Kiel's okay. Nothing in the game or Studio, nothing uploaded.** Checked as pictures at 800 x 360 points, never on a real phone or in Roblox. Version 1 (cream pages, brown wood) was turned down: "looks redicoulous", "same with the other panels".

Look
- Bright solid colours, thick dark blue outline, white letters with an outline. Each window has its own header colour: Shop teal, Store purple, Daily red, Fish Index blue, Settings grey, Rebirth purple to pink.
- Fish scales in the headers and cards are our own version of the studs other Roblox games use.
- The page's icon breaks out of the header, red X at the right, tabs at the left. A sentence only where it is needed.

Screens
- Play screen: 3 buttons left (Index, Daily, Rewards), 3 right (Pets, Rebirth, Store). Shop red, Tank green, Sell yellow on top, words only. Run (winged shoe) and Jump (arrow on a spring) side by side.
- Rod and bait have their own two slots. Tapping one opens a panel above it to swap.
- Weather: a character with a face in the corner. Tapping it opens a card in that weather's own colours: what it boosts, time left, 2 rare fish that are up (Legendary and above only). The weekend event has its own sign beside it. The fish shown are examples.
- Shop and Store: one scrolling column. Bait restocks on a timer.
- Rebirth: what you get, what you need, a cash bar, one button, one line about what you lose.
- Catch: Put in tank or Keep. No Sell (Kiel: "remove sell"). The new-player guide must follow this.
- Claim a plot: shown once. Loading: sharp clownfish on the bar.

**Not in the code yet, needs work when built:** rebirth resets boards today and whether it should is Kiel's open choice; boards still change stats; weather does not pick fish yet. Shark and Galaxy Board prices (80M, 1B) are placeholders.

Mockups: `tools/mockup/screens/` (`README.md` has the rules). Before building, compare Screens/Rebirth, Screens/Tank and Ui/Canvas in the Studio place with the repo: they differ.

Related: [[HUD]], [[Loading screen]], [[Design rules]]
