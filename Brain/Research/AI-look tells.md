# AI-look tells

Why generated UI looks generic, and the fixes. Most writing on this is about apps and web; the game-specific tells are my own reading.

## General
- Models drift to the "average good-looking interface", and vague prompts ("clean, modern") pull them there. Fix: specific constraints and real references.
- The tells are **defaults nobody chose**: stock gradients, uniform radii and shadows, emoji-like icons, centred hero + three-card layouts.
- Stock kit components are recognisable because thousands of apps ship them unchanged.
- AI does much better with example screens than a blank prompt.

## Game UI tells (my reading)
- The same glossy, outlined, illustrated look on every element, with no hierarchy.
- Ornamental icons where a simple glyph would read faster.
- Perfect symmetry and even spacing everywhere; real HUDs cluster by use.
- No signature shape: frames could belong to any game.
- Lots of on-screen chrome that's static. Real games hide what isn't needed and animate what is.

## Fixes to try
- Pick 1–2 **signature motifs** from the theme (e.g. rope-wrapped wood, buoy red/white, tackle-box latches, wave edges) and use them only on key elements.
- **Two weights of UI:** quiet flat chrome for navigation, loud illustrated pieces only for rewards, catches and the main action.
- Change the defaults: corner radii, stroke widths, fonts and colours chosen on purpose.
- Fewer things on screen while idle.

## Sources
- [Why your AI-generated UI looks like everyone else's](https://medium.com/@Rythmuxdesigner/why-your-ai-generated-ui-looks-like-everyone-elses-and-how-to-break-the-pattern-7a3bf6b070be)
- [Users can tell when your UI was AI-generated](https://dev.to/olehvolos/users-can-tell-when-your-ui-was-ai-generated-and-they-dont-like-it-33kn)
- [How to fix the AI-generated look in your frontend](https://dev.to/alanwest/how-to-fix-the-ai-generated-look-in-your-frontend-1ahh)
- [Stop shipping generic AI UI](https://dev.to/dionis_uizze/stop-shipping-generic-ai-ui-why-ai-coding-tools-need-better-design-context-5ebn)
- [Why most AI-generated designs look the same](https://www.vandelaydesign.com/?p=61673)
