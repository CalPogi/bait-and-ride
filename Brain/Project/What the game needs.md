# What the game needs

Checked against the code on 2026-12-17. Done and working: the server fishing loop, saving, offline coins, shops, bag, index, daily, rebirth, spirits, draws with odds and pity, Top 100 leaderboards, 14 screens.

## 1. Must have to be a playable game
- **The map** ([[World map]]). The place is an empty baseplate.
- **The cast in the world:** line, bobber, splash, camera follow.
- **The bite:** a dark shadow circling the bobber. Today it is only text.
- **The ride.** Today it is a timer and a stamina bar; the player never moves. Needs tow movement, steering, real ramps, coins, the ride camera and the trip home. Animated mockup: [[Gameplay film]].
- **3D models:** rods in hand, rides, six tank sizes, and fish. Start with the 64 base fish.
- **Animations:** cast, reel, ride stance, jump, holding up a catch.
- **Sound and music.** In, see [[Sound]].
- **Effects:** splash, wake, catch burst by rarity, weather you can see.
- **First five minutes:** a guided claim, cast, catch, tank.

## 2. Must fix before real players
- Fixed in code: free ramp coins, purchases granted twice, one error stopping all saving. See [[Security]].
- **Sold or shown but does nothing:** the Auto-Collect pass, VIP's golden name tag, the perks on Pearl Rod, Storm Rod, Feather Fly, Crankbait, Glow Jig and Golden Lure, and most weather effects.
- **No controller support**. (The phone stick over Rebirth and Store: fixed 2026-12-28, the phone menu is two rows of three, tested in Studio.)

## 3. Must set up (only the owner can)
- Roblox group id; Robux passes and products (every id is 0).
- Game icon, thumbnails, trailer, age questionnaire.

## 4. Should have soon after
- Tank screen on the six growing sizes, settings screen, Pearls from daily and index rewards.
- Real players on the new prices and odds ([[Progression]] is simulated only).
- Visiting a tank, likes, friend boost, server messages for rare catches.
- Badges. Analytics: quit tracking is in code (see [[Quit tracking]]), not in Studio yet.
- Mockups for Draws, casting and towing panels.

## 5. Later
- Frozen Fjord, then Abyssal Trench: 48 fish exist as data and icons. Each is new water farther out from the same islands, with no new island ([[Update plan]]). Each needs 3D fish, a longer rod and its look on the sea. The fishing code already picks fish by the water the cast lands in.
- Tide Pass, mutation index, species mastery, shiny and golden fish, seasonal events, trading.

Related: [[Bait & Ride]], [[Open questions]]
