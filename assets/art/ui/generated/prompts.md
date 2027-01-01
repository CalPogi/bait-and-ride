# Prompts for the generated screens

Start one new chat. Attach `style-fish.png` to the first prompt and say "match the art style of these fish". Ask for the other screens in the same chat, so they all match.

## 1. Play screen and style
Make a 16:9 landscape screenshot of a top Roblox fishing game on a phone, called "Bait & Ride". Cute glossy cartoon game UI, hand painted, thick dark outlines, same art style as the attached fish icons. A Roblox character with a straw hat and blue flower shirt stands on a wooden dock with a fishing rod, looking at a realistic blue ocean. Top middle: three chunky 3D buttons "Shop", "Tank", "Sell". Next to them: coins "113M" and pearls "1.42K". Top right: a cute storm cloud weather icon with "2:10" and a settings gear. Left side, a column of three icons with names: "Index", "Daily", "Rewards". Right side, a column of three: "Pets", "Rebirth", "Store". Bottom middle: a hotbar with a fishing rod slot, a bait slot and five fish slots. Bottom right: two round buttons side by side, a running shoe and a jump arrow. Keep the top left corner empty. Clean, readable, lots of open space in the middle.

## 2. Rebirth
Same game, same style, same phone screen. The Rebirth window is open in the middle with the blurred dock behind it. Big title "Rebirth" and a red X. Two big rewards: "x1.5 Coins" and "+3 Pearls". Three things needed, each with a picture: "1.5B" coins, a golden trident fishing rod, "35 fish". A progress bar "113M / 1.5B". One huge button "Rebirth". Almost no other text.

## 3. Shop
Same game, same style. The Shop window like Grow a Garden: one column that scrolls, tabs "Rods", "Bait", "Boards" at the left, "New bait in 4:30" on top, red X. Rows with a big picture, the name, the rarity and a green price button: "Bread Dough" Common 5K, "Fish Pellets" Common 15K, "Spinner" Uncommon 30K.

## 4. Weather card
Same game, same style, play screen. A card drops down from the storm cloud icon at the top right: "Storm", a timer bar "Ends in 2:10", "Epics +30%", and "Rare fish up now" with two fish pictures: "Storm Swordfish" Mythic and "Royal Kraken" Legendary. The card looks stormy. The round run and jump buttons stay visible.

## 5. The rest, one prompt each
Same game, same style: the Robux Store (big VIP banner, then 2x Coins, Lucky Charm), Daily rewards (seven days, Day 7 is a golden turtle), Fish Index (grid of fish cards, unknown fish as dark shapes, "45 / 66"), Settings (Music, Sounds, Low graphics, Camera shake), and the catch screen (a 3D orca jumping out of a big wave, "Epic!", "Orca 3,420 kg", only two buttons: "Put in tank" and "Keep").

## Next: play screen again (Kiel's notes of 2027-01-02)
Attach `5-rope-buttons.png` (row A and the book).
Edit the last play screen. Keep everything the same, change only two things. 1) "Shop", "Tank" and "Sell" hang from the top edge of the screen on two thick golden braided ropes each, tied with a knot at the button's top edge, like hanging signs. Wide rounded glossy buttons as in row A of the attached picture: red, green, yellow, dark bottom edge, bright shine, a big icon at the left overlapping the edge (striped market stall, fish tank with a clownfish, stack of gold coins), large white letters. 2) The cover of the blue "Index" book shows one simple flat white fish, seen from the side, with a round body, a clear forked tail, a top fin and an eye, as on the book in the attached picture. Not a candy, not a realistic fish.

## What was done on 2027-01-02 (Kiel's own account, chat "Roblox Fishing Image Edit")
- A new chat with only the last play screen and `6-icon-sheet.png` attached. In the chat that held my code-drawn buttons, ChatGPT kept copying their white sticker edge.
- Words that must appear go in quotes: without quotes "VIP" became "Gold".
- Always add: "No white border around icons. No other text." and the side icon names (Index, Daily, Rewards, Pets, Rebirth, Store), or they get scrambled.
- One coin in the whole game (Kiel): `11-coin.png`, the gold coin with one star. Say "every coin is the star coin from the coin sheet".
- Fish symbol: "a round head with an eye at the left and ONE forked tail at the right", or it turns into a wrapped candy.
- Newest pictures: 1-play-screen-v5, 2-rebirth-v2, 3-shop-v3, 7-store, 8-daily, 9-fish-index, 10-catch, 11-coin, 12-settings, 6-icon-sheet (its coins are outdated: crown and anchor).

## Later the same day
- Newest: 7-store-v2 (passes), 13-loading-v2 (rod and hooked marlin), 14-packs (Starter, Kraken and Lucky Pack).
- Layers in `layers/`: loading background, rider, marlin. Ask for "on a flat solid #FF00FF background, nothing else", then cut with `tools/key_layers.py`. The fishing line is drawn by code.
- The free account makes about 20 pictures, then stops for a day.
