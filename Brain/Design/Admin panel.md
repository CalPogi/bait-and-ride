# Admin panel

A private website where Kiel runs all of his Roblox games from a phone. Bait & Ride is the first game in it. **Status: paused on 2026-12-31, the game comes first (Kiel). Nothing is built.** The first design (board, section 11) was turned down: "I need better design", meaning "Colors layout, ux ui". Two new looks are drafted and not shown to Kiel yet: A uses the game's own art, B is a dark control room where you type what you want. Facts and sources: [[Roblox Open Cloud]].

![[admin-panel-2026-12-31.jpg]]

## What it does
| Action | How it reaches the game |
|---|---|
| Start, plan or stop an event | A config value with start and end times. Each server starts and ends it by its own clock, so an event still ends if the website is down |
| Announce | A live message to every server. Best effort: no history, so a server started later misses it |
| Look up a player | Reads the save. For someone playing, it is as old as the last autosave (1 minute) |
| Give, fix a number, put back an old save | An order in the player's **inbox** (below) |
| Ban and unban | Roblox's own ban system, which also covers other accounts |
| Codes | A config value; used-up marks stay in each player's save |

## Rules
- **The panel never writes a player's save.** The game server that has the player loaded would overwrite it at the next autosave. The panel puts an order in a separate data store, `AdminInbox_v1`, and the game applies it.
- **Each order has an id, and the save keeps the ids it applied.** An order that arrives twice counts once.
- The colour bar on top shows which game is open. Every confirm button names what it does ("Give 100 pearls").
- Every change goes in History. Undo sends the opposite order; it can't take back what was already spent, and an announcement can't be undone.
- Keys live only in the server's secrets. The page, the board, the chat and the repository never hold one.

## Adding a game
1. Its universe id. 2. A Roblox key for that game only, saved as a server secret. 3. The panel kit (one Luau module) in the game.
The kit writes a list of what the game has: events, things to give, player numbers and their limits. The panel draws its forms from that list, so a new game needs no new website code.

## Server
- Rust on Cloudflare Workers' free plan, with its small database (D1) for games, history and planned events (Kiel, 2026-12-31: Rust, "fully optimized"). Pages are finished HTML from the server with almost no script.
- Sign-in with GitHub, only Kiel's account id. Cloudflare's own sign-in was the other choice, but its free plan asks for payment details.
- Once a day it reads something with each key, because Roblox switches off a key unused for 60 days.
- To test first when building: that calls from Cloudflare to Roblox are accepted, and that a page stays under the free plan's 10 ms of processor time.

## What Bait & Ride needs
- **Panel kit (new):** listens for live messages, reads the configs, applies the inbox on join, on a message and now and then in case a message was lost, and writes the game's list.
- **PlayerData:** keep applied order ids in the save.
- **WeatherSystem:** let an event choose the weather and hold it until its end.
- **Luck:** a server-wide luck multiplier (the pets and luck design decides its size).
- **Rewards:** read codes on the server from the config. `Codes.luau` is in shared code today, so any player can read every code.
- **Grant:** eggs, once pets exist.
- **HUD:** an announcement banner.
- Game-side limits on every order (known item, sane amount), so a mistake on the panel can't break a save.

Related: [[Decisions]], [[Pearls]]
