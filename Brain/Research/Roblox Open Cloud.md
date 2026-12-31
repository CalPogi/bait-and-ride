# Roblox Open Cloud

What a website may do to a live game, read from Roblox's docs on 2026-12-31. Nothing here was tried against a live game. Used by [[Admin panel]].

| Need | API | Permission | Limits that matter |
|---|---|---|---|
| Live message | `POST /cloud/v2/universes/{u}:publishMessage` | `universe-messaging-service:publish` | 1,024 characters; delivery not guaranteed; live servers only |
| Events, codes | Experience configs, `/creator-configs-public-api/v1/configs/universes/{u}/repositories/InExperienceConfig` (beta) | `universe:read`, `universe:write` | Servers get it in about 15 s to 1 min with no restart; 100,000 characters per value; docs disagree on 100 or 1,000 keys |
| Saves, inbox | `/cloud/v2/universes/{u}/data-stores/{ds}/entries` | `universe-datastores.objects:*`, `.versions:*` | Request limits are shared with the game's own servers; old versions kept hourly, for 30 days after being replaced |
| Bans | `PATCH /cloud/v2/universes/{u}/user-restrictions/{id}` (beta) | `universe.user-restriction:read`, `:write` | Reason for the player 400 characters, private note 1,000; covers other accounts unless told not to |
| Players, visits | `GET games.roblox.com/v1/games?universeIds=` | none, public | Marked experimental |
| Username to id | `POST users.roblox.com/v1/usernames/users` | none, public | Marked experimental |

- Only server scripts can read configs; the game has to call `Refresh()` when `UpdateAvailable` fires.
- Memory stores hold things for 45 days at most, so they don't suit gifts waiting for a player.
- Keys: Creator Dashboard, API Keys. Limit each to one experience and only these permissions. A key unused for 60 days switches off.
- A write from outside knows nothing of the game's save lock (our reading; it is our own code's convention).

## Free hosting
- Cloudflare Workers: 100,000 requests a day, 10 ms processor time each, Rust supported. Its Access sign-in is free but asks for payment details.
- Vercel's free plan is for non-commercial use and runs timed jobs once a day. Supabase's free plan pauses after a quiet week.

## Sources
- [Configs](https://create.roblox.com/docs/production/configs), [configs from outside](https://create.roblox.com/docs/cloud/guides/configs)
- [Messaging](https://create.roblox.com/docs/cloud/guides/usage-messaging), [data store limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits), [versions](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching), [memory stores](https://create.roblox.com/docs/cloud-services/memory-stores)
- [Full API list](https://create.roblox.com/docs/cloud/openapi.json), [API keys](https://create.roblox.com/docs/cloud/auth/api-keys)
- [Workers limits](https://developers.cloudflare.com/workers/platform/limits/), [Rust on Workers](https://developers.cloudflare.com/workers/languages/rust/), [Zero Trust setup](https://developers.cloudflare.com/cloudflare-one/setup)
- [Vercel terms](https://vercel.com/legal/terms), [Vercel timed jobs](https://vercel.com/docs/cron-jobs/usage-and-pricing), [Supabase pausing](https://supabase.com/docs/guides/platform/free-project-pausing)
