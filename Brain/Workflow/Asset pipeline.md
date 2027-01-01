# Asset pipeline

1. Generate in ChatGPT in the user's Brave browser (Claude in Chrome), in the "Create Style Comparison Sheet" chat, which holds the style reference. Generate scene backgrounds in a fresh chat.
2. Ask for 2×2 sheets on solid **#FF00FF**. ChatGPT's "transparent" output leaves specks.
3. Download with a blob `<a download>` click and move the file into `assets/art/sheets`.
4. Cut with `concepts/render/tools/cut-sheets.html` (headless Edge, `--disable-web-security --dump-dom`). Icons land in `assets/art/icons`.
5. Upload through the Studio MCP `open_cloud_invoke` (Assets API). Studio only uploads from approved folders (`C:/Users/Bren/Desktop/Game Dev`). Never copy files around to get past that.
6. Add the id to `game/src/client/Ui/Icons.luau` and `assets/art/icon-asset-ids.json`.

## Lessons from 2026-12-08 (Browser 2)
- **Browser 2 is signed in to a different ChatGPT account.** It can't open the style chat. Upload a reference sheet made from our own icons (for example `assets/art/sheets/style-ref-gear.png`) into a new chat, and say "match this style exactly".
- **Insert the prompt with JS**, using `document.execCommand('insertText', …)` on `#prompt-textarea`. Typing a long prompt froze the tab.
- **Close the "try Plus" popup.** Never accept a trial.
- **The free ChatGPT account runs out after about 3 images a day.** It says "out of image creations… wait for more tomorrow". Later the same browser came up signed in to the user's main account, which made 7 more sheets without hitting a limit.
- **Use landscape 1536×1024 sheets as a 3×2 grid**, which gives 6 icons per image. Key them with `key.ps1 -Regions` (one 512×512 box each). If a neighbour bleeds into a cell, measure the empty column first and crop from it.
- **Upload skips names already in the scratchpad `icon-ids.json`.** Remove a name from that file before re-uploading it.
- **Add new ids by hand.** Don't regenerate Icons.luau from a partial id list: the scratchpad list had only about 45 of the ids, so regenerating would have wiped the rest.
- **Item art and HUD menu icons have different styles.** See [[Draws]] (Art).

- Canva image generation is disabled by the user's team admin.
- The user asked to use **Codex** for HUD reference images (2026-12-04).

## Lessons from 2027-01-02: whole screens
- One chat for every screen ("Roblox Fishing Screenshot Image"), our fish icons attached to the first message, then "keep exactly this style, these icons". Rebirth kept the play screen's icons.
- Pictures so far and the prompts: `assets/art/ui/generated/` (screen captures, about 990 px wide; the originals of 1672 x 941 are still in the chat).
- The free account made 5 pictures, then stopped for 24 hours.
- Ask for a clear side view with eye, fins and tail whenever a small fish is drawn on something: otherwise it comes out as a wrapped candy.
- Type a prompt with JS into the `contenteditable` box, after closing the picture viewer. A reference picture can be dropped in from a tab's screenshot.

Related: [[Art style]]
