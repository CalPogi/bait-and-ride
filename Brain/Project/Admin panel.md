# Admin panel

Gubernaut is Kiel's admin panel for all his games. It lives apart from this game; this repository only has the part that runs inside Bait & Ride. **Draft of 2027-01-02: switched off, not in Studio, not tested in Roblox.**

## Where things are
| What | Where |
|---|---|
| The kit, the same in every game | `game/src/server/Gubernaut/` (copy it whole, don't change it here) |
| What this game has and how it gives, takes and rewinds | `game/src/server/Systems/AdminPanel.luau` |
| What stays and what goes in a rewind | `game/src/server/Rewind.luau` |

## How it works
- Only the game's server talks to the panel, about every 15 seconds. Nothing can call in, and nothing goes through a player's device.
- The panel's answer may hold an order, such as a ban, a rewind, a gift or a message. Each has a number that is written in a DataStore before it is done, so it is done once.
- Every 5 minutes of play a copy of each save is kept in the game's own DataStore, 24 for each player. The copies never leave Roblox.
- Before a rewind the save as it is now is copied too. If that fails, nothing is changed. Undo puts that copy back.

## What a rewind keeps
Passes, settings, the tutorial, Robux spent, and everything bought with Robux since. Coins, pearls, fish, gear, pets and prizes go back.

## What counts as cheating
More than 50M coins in a minute, plus twice what the tank earns, that no catch, ride, sale or purchase explains. Selling is never a gain, because the fish was worth that before. The number is Claude's; change `PRIZES` in `AdminPanel.luau`. It only tells Kiel; nobody is banned by itself. It does not see a cheater who catches real fish too fast.

## Switching it on (only after Kiel's yes)
1. Put the panel's address in `ADDRESS` in `AdminPanel.luau`.
2. On the Creator Dashboard add a secret named `Gubernaut` with the key the panel gives. Never put it in a file: this repository is public.
3. Allow HTTP requests in the game's settings.

## Not done
- Players have no form to ask for help yet (`Gubernaut.help`).
- No feature can be turned off from the panel yet (`Gubernaut.feature`).

Related: [[Security]], [[Decisions]]
