# What makes premium RPG UI work (Genshin-level), and what we take from it

Goal: our fishing game's UI should feel as polished as top gacha and RPG games like Genshin Impact. We learn from their *principles* and build our **own** ocean look. We don't copy Genshin's ornaments, palette, layouts or art.

## 1. What premium UI does that our attempts didn't

| Premium UI | Our v1/v2 attempts |
|---|---|
| **Restraint.** Calm, low-saturation surfaces. Colour is saved for rarity and the one action that matters. | Saturated everywhere: bright frames, coral, green, orange all competing |
| **Light, elegant chrome.** Thin metallic hairlines, small corner ornaments, soft translucency. The frame whispers. | Chunky rock and rope borders, thick black outlines on everything |
| **Real typography.** A clean sans at 2–3 weights. Hierarchy comes from size, weight and spacing. Generous letter-spacing on small caps labels. Text is never outlined, except over 3D scenes. | Heavy outlined display type on every label |
| **Rarity is a presentation layer.** The item art sits on a rarity-coloured gradient tile with a soft glow, plus star pips. Rarity is felt before it is read. | Rarity as a thin coloured border and a tag |
| **Illustrated items.** Painterly, semi-realistic, soft rim light, no outline. They look like they belong in the world. | Primitive 3D shapes, then a sticker-style cartoon crab |
| **Showcase layouts.** List or grid on one side, a large detail view of the selected item on the other, lots of empty space. One decision at a time. | Every card shouts equally, and everything is shown at once |
| **Depth without clutter.** Blurred or dimmed scene behind, frosted panels, a soft vignette. | Flat scrims, or busy backdrops |
| **Motion and feedback** (not visible in stills): fades, slight scale-ups, a shine sweep on rare items. | None planned |

General rules from [Game Developer: balancing information and expressiveness](https://gamedeveloper.com/design/-ux-design-balancing-information-and-its-expressiveness---analysis-of-ui-information-presentation-of-games):
- Rank content by size, weight, colour and lightness.
- Prefer spacing over dividers.
- Use a 60/30/10 colour split and at most about 7 hues.
- Accent colours are only for actions and states.
- Text on colour is pure white.

## 2. Our own direction: "Pearl & Tide"

**Surfaces**
- Deep tide navy (#0E1C2B → #13283C) at about 60%.
- Pearl ivory (#F1EAD9) panels for the detail/showcase side at about 30%, with dark slate text (#2A3442).

**Ornament**
- Thin brass hairlines (#C9A86A) at 1.5–2 px.
- Our own motifs: a small scallop-shell keystone at the top centre of panels, wave-curl corners, and a pearl dot in the middle of dividers.
- No rock frames and no heavy outlines.

**Accent (about 10%)**
- Sea-glass aqua (#7FE0E6) for selection and tabs.
- Coral (#FF8A5B) only for the one buy or confirm action.

**Rarity**
- Each rarity has its own tile gradient behind the art:

  | Rarity | Gradient |
  |---|---|
  | Common | slate |
  | Uncommon | kelp |
  | Rare | lagoon |
  | Epic | twilight violet |
  | Legendary | sunken gold |

- Each tile also gets 1–5 pearl pips and the rarity word.

**Type**
- Display: a refined serif-sans pairing. Cinzel-like for titles is too close to fantasy clichés, so we use **Marcellus** (titles) and **Nunito Sans** (body, labels, numbers).
- No outlines on panel text.

**Art**
- Painterly, semi-realistic stylised illustrations: soft lighting, gentle rim light, no outline, transparent background, and consistent 3/4 view and lighting from the top-left.
- Animals look like believable sea life with charm, not stickers.

**Layout**
- Shops use a showcase: an item grid on the left, and the selected item large on a pearl detail panel on the right with stats and one action.

## 3. Review checklist I'll apply to every screen

1. Squint test: is the one action and the selected item the first thing you see?
2. Can you count the colours? At most about 7 hues, and accent stays around 10%.
3. Do the ornaments stay under 2 px and in the corners only?
4. Does the type use 2–3 sizes per panel with no outlines, and are all labels at least 18 px on the 1600 render?
5. Does the art match: same light direction, no outlines, same rendering finish?
6. Spacing: 8 px grid, aligned baselines across cards, no dead bands.
7. Phone check: would the item names and the button still read at 40% scale?
