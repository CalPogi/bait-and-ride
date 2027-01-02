# Screens v2

New play screen, shops and menus, drawn with [[Icons v2]]. What they were learned from: [[Roblox menu references]].

**Newest: version 3, generated with ChatGPT, is the look to follow (Kiel: "I love the rest"). Ten screens are done and on the board: play screen, bait shop, Store, Daily gifts, Fish Index, Rebirth, weather card, catch, Settings, loading. Pictures and prompts: `assets/art/ui/generated/` (`all-screens.png` shows them together). Shop, Tank and Sell hang on ropes; icons have one dark outline and no white edge; the Index book shows a simple white fish; one star coin everywhere (`11-coin.png`). Still version 2: rods and boards tabs, pearls tab, bounties, rod and bait swap panels, the other weathers. Waiting for Kiel's okay.**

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
- Claim a plot: removed, everyone gets an island on joining. Loading: sharp clownfish on the bar.

## In the code (2027-01-02)
Play screen, weather card, Shop (rods, bait, boards), Store, Rebirth, Daily with bounties, Fish Index, Settings, catch card and loading screen. `Ui/Glossy` draws the pieces, `Ui/HudParts` the play screen's. A piece is its own picture once a layer named `v3-<piece>` is in `Ui/Layers`, and plain frames in the same place and colours until then, so new art needs no code. The words are always real text. Look at them with `PAGE=store`, `menus` or `play` in [[Preview UI without Studio]]. Seen in Studio: below.

- The play screen has no Bag in the picture; the game keeps it at the end of the hotbar.
- The bait stock left the play screen: the Shop shows it, with the time to new bait.
- On phones a window is drawn 1.14 times as large (`Glossy.on`), because its small words were only about 8 px high. It sits half a top bar lower than the page's top, so its title is not behind Roblox's own buttons, which cover the top left 208 x 58 px. Checked on a simulated iPhone 7 and Galaxy A16 (2027-01-02): ![[screens-in-studio-2027-01-02/phone-larger.jpg]] (last row: Galaxy).
- Settings are saved (`profile.settings`, remote `Setting`).
- Loading: three layers that move (`RIDER` and `MARLIN` in `first/Loading`).

## In Studio (2027-01-02, place version 350, saved, not published)
Pictures: `assets/art/ui/generated/in-studio/`. All `v3-*` layers and the loading pictures are uploaded and in the place.

- The hanging signs start right of Roblox's own buttons (`TopbarInset`), on ropes from the top edge. Checked at 640 to 1920 px wide and on a simulated iPhone 7; clear of the money, which shrinks to fit ("888.88B").
- PC: six menu buttons in two columns at the left, no Run or Jump button, Shift runs. Phone: three each side, round Run (orange while on), and Roblox's jump button in our look, also after a respawn. Both hide from the cast to the end of the ride.
- There is no claim page: a new player gets a free island by themself.
- After a death the player stands at the hub, not on their own island.

## In Studio (2027-01-02, place version 331, saved, not published)
Pictures: ![[screens-in-studio-2027-01-02/desktop.jpg]] ![[screens-in-studio-2027-01-02/phone.jpg]]

Checked in Play with `TestSave`, on desktop and simulated iPhone 7 and Galaxy A16 in landscape. Fixed there:
- Long lists scrolled on into empty space (`Glossy.column`), and showed a hairline beside them.
- On phones the Run button covered the Bag. It is now up and left of the jump button.
- Auto-Collect's line was too small to read: now "Collects tank coins".

Differs from the pictures until the `v3-*` layers are uploaded: no fish scales, Run is a word instead of the winged shoe, no icon in the Settings header. Also: the Shop header is green, not teal; the play screen and shops show the anchor coin, rides the star coin; no weekend sign; no rod and bait swap panels; the new loading screen is not in the place. The smallest words on phones are about 8 px ("Rod skin", "Ink trail", the Index's rarity chips).

**Still open:** rebirth resets boards today and whether it should is Kiel's open choice; boards still change stats. Shark and Galaxy Board prices (80M, 1B) are placeholders.

Mockups: `tools/mockup/screens/` (`README.md` has the rules). Before building, compare Screens/Rebirth, Screens/Tank and Ui/Canvas in the Studio place with the repo: they differ.

Related: [[HUD]], [[Loading screen]], [[Design rules]]

## New icons in code (2027-01-02)
- `tools/cut_sheet.py` cuts whole icons off the flat blue sheets (`6-icon-sheet`, `11-coin`) into `assets/art/ui/generated/icons/`.
- They are uploaded once as `v3-<name>`. In `layers-manifest.json` an old name with `"from": "v3-..."` draws the new picture, so every screen, old ones too, shows the same icon. `Ui/Icons.luau` takes those ids from `Ui/Layers.luau`.
- Not used: the crown coin, the anchor coin stack (one star coin design only), jump arrow, rainbow and moon.
- Still old: lock, bag, bounties, golden hour, blood moon, aurora, meteor, Store tickets and passes, and every button and panel (drawn in code until their pictures are made).

## Pages waiting for Kiel's okay (2027-01-02, design board 15.22 to 15.40)
In code, not in the Studio place: Bag, Tank, Rewards, Leaderboards ("Top players"), Draws for eggs (`Screens/Hatch`), Pets, Events. See them with `PAGE=pages` and `PAGE=pets` in [[Preview UI without Studio]].
- Event art is put together from pictures the game has (`tools/mockup/events/art.py`, into `assets/art/ui/events`): a background and a hero, so the hero can move. To be replaced with generated art.
- Twelve pictures lost their white edge (`assets/art/ui/generated/icons/cut`); they need a new upload before the new pages look as on the board.
- Still to build after a yes: hatching, pets in the save (`profile.pets`, `profile.petId`), event points and prizes on the server, the 8-button menu.

## Blank pieces (2027-01-02)
Kiel, on the game beside the designs: "those interface are nothing alike in the game", "told u generate the layered assets right?", "focus on the layered assets". The windows, tabs, cards and buttons had been plain frames drawn by code.

- `tools/ui_pieces.py` draws every blank piece after the approved screens, each its own picture: `assets/art/ui/pieces/ui-*.png`. It writes `Ui/Pieces.luau` (where each is cut in nine). `Glossy.piece` and `Glossy.slab` use them on every page.
- Each colour is read off the approved screen by its depth under the top edge and over the bottom edge, so rim, body and lip match within a few shades. Each page has its own `PLACE` (window, title bar, icon, title, X).
- Side by side with the designs: ![[one-to-one-1.jpg]] ![[one-to-one-2.jpg]]
- They are drawn by a script with the measured colours, not cut out of the screens. Twelve icons (settings, timer, scroll, island, iceberg, cave, dough, lure, clover) are copied off the screens and sharpened: `tools/copy_icons.py`.
- Still to generate: pack art, the catch wave, VIP crown, red backpack, grey lock, trident, lightning and cloud top of the weather card, a locked chest, the other baits without a white edge.
