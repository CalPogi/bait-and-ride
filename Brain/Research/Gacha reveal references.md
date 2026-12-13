# Gacha reveal references

The user asked (2026-12-08) to take the draw results off the wooden board and to "search for genshin for reference".

## What Genshin's wish reveal does
- **The colour is the tell.** A star streaks across a night sky first, and its colour hints at the best rarity in the pull. Rare pulls get a longer cinematic. ([HostedGG: gacha pull reveal color culture](https://hostedgg.com/blog/gacha-pull-reveal-color-culture))
- **Then each item is shown on its own, full screen,** on a dark, starry, bokeh-style background with a glowing burst behind the item. ([BudgetPixel screenshot of a 4-star pull screen](https://budgetpixel.com/p/67385))
- **Then a ten-pull ends on a row of tall cards,** best first. The overall structure is described on the [Genshin wiki: Wish](https://genshin-impact.fandom.com/wiki/Wish).
- **Anticipation is most of the feeling.** The pull itself takes seconds, and the build-up is drawn out. ([GameSpace: Genshin 7.1 odds](https://gamespace.com/all-articles/news/genshin-7-1-odds-what-gacha-pulls-really-tell-you/))
- **Honkai: Star Rail works the same way.** A ten-pull shows the colour of its highest rarity. ([PC Gamer](https://www.pcgamer.com/uk/honkai-star-rails-gacha-animations-have-no-right-to-go-this-hard/))
- **Odds are often hidden** behind a small icon in those games. We do the opposite and show the odds on the page. ([GameSpace](https://gamespace.com/all-articles/news/is-genshin-impact-gambling-why-gacha-mechanics-feel-so-addictive/))

## What we took (structure only, our own art)
1. A night sky over the sea, with no panel frame.
2. A shooting star in the colour of the best rarity in the pull (our rarity colours, Common → Mythic).
3. A flash, then one prize at a time: a glow burst (plus rotating rays for Epic and up), the big chibi art, the name, rarity stars, and NEW or "Already yours · +N pearls". Tap to go on, or Skip.
4. A ten-pull ends on a row of 10 tall rarity cards, best first, with OK and Again.

Code: `game/src/client/Ui/DrawReveal.luau`. Related: [[Draws]], [[UI motion]]
