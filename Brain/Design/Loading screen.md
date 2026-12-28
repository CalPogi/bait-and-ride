# Loading screen

What a player sees while joining. Code: `game/src/first/Loading.client.luau` (ReplicatedFirst). Asked for by Kiel on 2026-12-27. Tested in Studio on 2026-12-28, not published.

![[loading-screen-ride-2026-12-27.jpg]]

## The look
- "Bait & Ride" on the hanging sign of the island picker, a cream glass bar that fills orange with the clownfish at its head, and one true tip a visit.
- Backdrop: the rider picture (`assets/art/ui/loading-backdrop.png`, 1024x576). On Roblox as image 94852748238091, uploaded 2026-12-28 with Kiel's yes.
- A sea coloured gradient shows at once; pictures fade in as they arrive.
- Mockup at the same numbers: `tools/mockup/loading/loading.html` (`?bg=tow|water|island&p=0..1`; put a Fredoka One file in place of FONT).

On a computer and on a small phone (Galaxy A16, landscape):
![[loading-screen-studio-2026-12-28.jpg]]
![[loading-screen-phone-2026-12-28.jpg]]

## What it waits for
`Controllers/Preload` writes the share into the PlayerGui attribute `LoadShare`: island picker 25%, HUD 25%, map sheets 15%, map shapes within 200 studs 35%. The bar never shows more than is really there. Page art and item icons load after it.

## It can't get stuck
- Stays at least 1.2 s, so a quick join is not a flash.
- After 8 s a tap closes it ("Tap to play").
- After 20 s it closes by itself, whatever is missing.
- The clock starts at the first drawn frame, not when the script starts: a join can stand frozen for seconds before that.
- When it closes, PlayerGui gets the attribute `LoadingDone`. Anything that should start only then can wait for that.

## Measured (2026-12-28, Studio, pictures already on disk)
- On screen for 3.4, 3.9, 4.9 and 5.6 s on a computer, 4.8 s on the phone size. The map sheets came in last or together with the map shapes. A player with an empty cache waits longer: not measured.
- With the share held at 0.95: "Tap to play" at 8.0 s and a tap closes it; left alone it closes at 20.0 s.
- Two faults found and fixed: the pictures never showed (see-through 1, see [[Asset loading]]), and the map shapes, fetched batch after batch, took 13 s, so the 20 s limit closed it.

See also [[Asset loading]], [[Boardwalk UI kit]] and [[UI motion]].
