# Quit tracking

Where players stop playing, from Roblox's own analytics: free, no outside server, shown on the Creator Dashboard. Asked for by Kiel on 2027-01-01 ("All of em", item 30 of the improvement list). Code: `game/src/server/Analytics/` and `game/src/server/Systems/Analytics.luau`. Test: `tools/studio-tests/analytics_test.luau`.

## What is sent
Only from live servers. Roblox doesn't take these events from Studio, so in Studio nothing is sent; set the workspace attribute `AnalyticsDebug` to true to see each event in the Output. Nothing personal: step names, buckets and counts, next to the player Roblox already knows.

1. **Onboarding funnel** (Dashboard > Analytics > Funnels, "Onboarding"). Once per player, new players only, in this order:
   1 Joined, 2 First cast, 3 First bite, 4 First ride, 5 First catch, 6 First sale, 7 First fish in tank, 8 First upgrade (a second rod or board, or a bigger tank), 9 First pet, 10 First rebirth.
   A step is sent only once every step before it is done, because Roblox counts skipped steps as reached. The last step sent is kept in the save (`onboarding`), so it goes on in the next session and is never sent twice. Saves from before tracking get `-1` and stay out of it, so the funnel holds only real new players.
2. **Catch funnel** ("Catch"). Each cast: 1 Cast, 2 Landed, 3 Bite, 4 Ride, 5 Caught. The first 15 casts of each session only, which is plenty and keeps well under Roblox's limit (120 + 20 per player, events a minute).
3. **CatchLost** (custom event). A cast that ended without a fish: why (`escaped`, `snap`, `away`, `hearts`, `reeled`, `other`), the last Catch step it got to, and the player's progress.
4. **SessionEnd** (custom event, value = minutes played). When a player leaves: what they were doing (`Never cast`, `Casting`, `Bite`, `Riding`, `Just caught`, `Just lost a fish`, `Just reeled in`, `Just sold`, `Just rebirthed`, `Idle`), minutes (`0-1`, `1-3`, `3-5`, `5-10`, `10-20`, `20-40`, `40+`), progress (`New: <last step>`, `New: done`, or `Returning: Rebirth 0` to `Rebirth 6+`).

At most about 1,700 combinations of custom field values, well under Roblox's 8,000.

## Reading it
- The Onboarding funnel shows the biggest drop in the first minutes. A drop before "First cast" means new players don't find the water; before "First catch", the ride is too hard or too long.
- SessionEnd with minutes `0-1` to `3-5` and progress `New: ...` is the first five minutes.
- CatchLost by reason shows whether fish are lost to the line, to hearts or to players giving up.
- Charts take about a day to show. The View Events page shows events within minutes.

## Adding a step
The first-five-minutes guide can add its own steps in `Analytics/Steps.luau`: put each where it belongs with a `done` check. Renaming a step makes the Dashboard warn for the dates that span the change.

## Still to check
- In a published test place: that the events show on the Dashboard (they can't be tested in Studio).
- In Studio with `AnalyticsDebug`: that a full first catch prints the steps in order.

Related: [[What the game needs]], [[Playtest with friends]]
