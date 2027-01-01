# Draws

**Superseded 2027-01-02 by [[Pets]].** Kept for history.

A HUD menu page with three Pearl banners. The user asked for it on 2026-12-07: "another page for draws, that includes the spirits, limited rods and surf boards". It replaces the "Spirits" menu entry. Spirits are never sold: the old Spirits page and its **Buy directly** button were removed on 2026-12-27 ([[Decisions]]).

Code: `shared/Data/Draws.luau` (banners and odds), `server/Systems/DrawSystem.luau`, `client/Screens/Draws.luau`.

## Banners
| Banner | ×1 | ×10 | Prizes (chance) | Pity |
|---|---|---|---|---|
| Spirits | 25 | 225 | 4 Commons at 16% each, 3 Uncommons at 12% each | none |
| Limited Rods | 50 | 450 | 2M coins 60% · Golden Lure ×3 30% · Sakura Rod (Epic) 7% · Magma Rod (Legendary) 2.5% · Galaxy Rod (Mythic) 0.5% | Legendary+ within 60 |
| Limited Boards | 50 | 450 | 2M coins 60% · 2× Luck 30 min 30% · Shark Board (Epic) 7% · Rainbow Board (Legendary) 2.5% · Galaxy Board (Mythic) 0.5% | Legendary+ within 60 |

At about 1.25 Robux per pearl, one gear draw is about 62 R$, and pity is reached at about 3,400 R$.

## Limited gear
Limited gear is never sold in the shops, and Rebirth keeps it (an equipped item stays equipped). Its stats sit beside the shop tiers, so a draw gives you a head start and style, and the shop still reaches the same ceiling.
- **Rods:** Sakura 6 km, +15% luck · Magma 7.7 km, +20% · Galaxy 9 km, +30%, shiny perk (Leviathan is 9 km, +25%).
- **Boards:** Shark ×2 · Rainbow ×2.5 · Galaxy ×3.25 (Hydrofoil is ×3).

## Rules
- **The odds are always on screen.** The odds panel lists every prize with its %. Roblox requires this for paid random items.
- **Policy:** the server asks `PolicyService:GetPolicyInfoForPlayerAsync`. If `ArePaidRandomItemsRestricted` is true, or the check fails, drawing is blocked. The page then shows a note instead of the buttons. Those players have no way to get a spirit until the free rewards in [[Spirits]] are built.
- **Duplicates turn into pearls:** Common 10, Uncommon 30, Epic 20, Legendary 60, Mythic 150. Coins, bait and boosts just stack.
- **Pity** counts per banner in `profile.drawPity`. It resets on any Legendary or Mythic, and draw 60 rolls only among those.
- Fish and rarities are still never sold ([[Design rules]]).

## Page layout (2026-12-27, approved)
![[draws-in-code-2026-12-27.jpg]]

Playable mockup: https://claude.ai/artifact/SSSzHrdpUMcm51Ff4b6Str (source `tools/mockup/draws/`, how to rebuild: [[Draws mockup]]). In Studio since 2026-12-28 (place version 199, not published), with the real pictures: four scenes, the rope frame and the soft lights (`assets/art/ui/draws/`, ids in `layer-asset-ids.json`). Drawn on the 1672×941 canvas: `Screens/Draws.luau` (page), `Ui/DrawReveal.luau` (pull and results), `Ui/DrawArt.luau` (colours, effects, scenes, frame). [[Preview UI without Studio]] shows it.
- **Top row:** title sign on the left, three picture tabs, pearls, close.
- **Banner:** a rope frame (`panel-border`) round a scene shot from the game's own map. Spirits: crystal lagoon at dusk. Rods: the main island at night. Boards: a ramp at sunset. The best prizes stand large in it with name, stars and stats.
- **Odds strip:** every prize with its % along the bottom of the banner. "All odds" adds the refunds, the rule for draw 60 and its odds (Legendary 83.3%, Mythic 16.7%). "All odds" is a nearly full-screen sheet with large text, because the strip is small on a phone.
- **Left side:** how far the guarantee is, or how many of the 7 spirits you have.
- **Pull:** a star falls through the night and takes the colour of the best prize, lands in the sea, and a clam rises and opens. For Legendary and Mythic it shows purple first and climbs while the clam shakes. A ×10 has nine small stars beside it. 3.4 to 4.6 seconds, with Skip.
- **Reveal:** each prize as a dark shape that lights up, then name and stars. Then ten tall cards, best first.
- **Still to do:** sound; a look at the reduced-motion version in Studio; a look on a real phone. Without a picture in `Ui/Layers` the page draws a plain stand-in.
- **Tested in Studio (2026-12-28):** with stand-ins: prices (25/225, 50/450), pearls back, the guarantee at draw 60, too few pearls, the blocked note, a double click, Skip, OK and Again. With the real pictures: the three tabs, frame seams, tab corners, All odds, the pull, a reveal and the ten cards, at desktop size, iPhone 17 Pro and iPhone 7. ![[draws-studio-page-2026-12-28.jpg]] ![[draws-studio-pull-2026-12-28.jpg]] ![[draws-studio-cards-2026-12-28.jpg]] ![[draws-studio-phone-2026-12-28.jpg]]
- **On phones the page hangs lower** (2026-12-28). Roblox's own buttons take the first 208 × 58 px of the screen and lay over the star and part of "Draws". The page now starts lower, so the icon and word sit under them, and the sign's ropes are drawn longer to reach the top edge. The backdrop and the All odds sheet stay where they were. While it is open the page also turns off `ClipToDeviceSafeArea` on the shared window, or the ropes would end under the notch strip. Desktop only nudges the words clear.

## Art (2026-12-08)
Two icon styles, kept apart on purpose ([[Art style]]):
- **Items** (prizes, shop goods) are chibi stickers, like the coin pouch: a white sticker border, a dark brown outline, sparkles and gloss.
- **HUD menu icons** (`bw-ico-*`) are chunky and flat-glossy, with a thick brown outline and no white border.

| Icon | Asset id |
|---|---|
| rod-sakura | 112486334404227 |
| rod-magma | 113420804744439 |
| rod-galaxy | 71910398916777 |
| ride-shark-board | 115934271582198 |
| ride-rainbow-board | 118111567939686 |
| ride-galaxy-board | 129388514846698 |
| bw-ico-draws (shooting star) | 135028989789882 |

Sheets are in `assets/art/sheets` (limited-rods, limited-boards, draws-menu, plus style-ref-gear used as the reference). Other versions of the menu icon (bottle, orb, chest) are in `assets/art/icons` as `bw-ico-draws-*`.

Related: [[Pearls]], [[Spirits]], [[Boardwalk UI kit]], [[Decisions]]
