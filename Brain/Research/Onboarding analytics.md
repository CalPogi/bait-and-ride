# Onboarding analytics

What Roblox offers for seeing where new players quit. Read 2026-12-31.

- `AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)` counts each player once per step. Repeats are ignored; logging a later step completes the earlier ones. ([Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events))
- Events can only be sent from the server, in the published game. Not from Studio or the client. (same page)
- Free. Charts take about 24 hours; "View Events" shows new ones almost at once. Limits: 10 funnels, 100 steps each, 100 custom event names, 3 custom fields, 120 + 20 x players requests a minute. ([Event types](https://create.roblox.com/docs/production/analytics/event-types))
- Filters apply to a player's first step, so someone who switches device stays under the first one. (Funnel events)
- `LogCustomEvent(player, name, value, fields)` for the rest. ([Custom events](https://create.roblox.com/docs/production/analytics/custom-events))
- Roblox's advice for the first minutes: teach only the essentials, get to the fun fast, end on a goal and a moment of joy. ([Onboarding](https://create.roblox.com/docs/production/game-design/onboarding))
- Highlight the thing to press instead of describing it; players skip text. ([Onboarding techniques](https://create.roblox.com/docs/production/game-design/onboarding-techniques)) That page also suggests arrows, which Kiel does not want.

Used in [[First five minutes]].
