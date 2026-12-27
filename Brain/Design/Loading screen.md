# Loading screen

What a player sees while joining. Code: `game/src/first/Loading.client.luau` (ReplicatedFirst). Asked for by Kiel on 2026-12-27. Written, not tested in Studio yet.

![[loading-screen-ride-2026-12-27.jpg]]

## The look
- "Bait & Ride" on the hanging sign of the island picker, a cream glass bar that fills orange with the clownfish at its head, and one true tip a visit.
- Backdrop: the rider picture (`assets/art/ui/loading-backdrop.png`, 1024x576). It is not on Roblox yet: the upload needs Kiel's yes. Until then the code uses `rv-water`, which is uploaded but soft when stretched over a whole screen.
- A sea coloured gradient shows at once; pictures fade in as they arrive.
- Mockup at the same numbers: `tools/mockup/loading/loading.html` (`?bg=tow|water|island&p=0..1`; put a Fredoka One file in place of FONT).

## What it waits for
`Controllers/Preload` writes the share into the PlayerGui attribute `LoadShare`: island picker 25%, HUD 25%, map sheets 15%, map shapes within 200 studs 35%. The bar never shows more than is really there. Page art and item icons load after it.

## It can't get stuck
- Stays at least 1.2 s, so a quick join is not a flash.
- After 8 s a tap closes it ("Tap to play").
- After 20 s it closes by itself, whatever is missing.
- When it closes, PlayerGui gets the attribute `LoadingDone`. Anything that should start only then can wait for that.

See also [[Asset loading]], [[Boardwalk UI kit]] and [[UI motion]].
