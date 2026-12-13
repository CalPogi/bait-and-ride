# Testing in Studio

The user wants all testing done **through the Roblox Studio MCP**, never by clicking on their screen.

## Push code
- `rojo serve` only connects in Edit mode, and it sometimes crashes.
- Fallback push scripts are in the scratchpad: `push-all.ps1` writes `push-all.luau`, which sets every ModuleScript's Source. Run it in Edit mode with `run.ps1 -Steps stop, lua:Edit:push-all.luau, play`.
- Lint before pushing: `stylua src; selene src` (in `game/`). Both must be clean.

## Open screens in Play
`PlayerGui.Screens.TestOpen:Invoke(name, args)` is a Studio-only hook. `""` closes the open screen.

## Visual checks
- Capture with `screen_capture`, then zoom 2–3× with `crop.ps1` (scratchpad).
- Look at corners, borders, seams, text wraps and glyphs. The user notices single pixels.
- Compare each screen with its board on the canvas (`#artboard-UiXxx`).

## Gotchas
- PowerShell 5: read files with `[IO.File]::ReadAllText`, not `Get-Content -Raw`.
- Roblox downsizes images over 1024 px. The 9-slice uses SliceCenter (170,163,847,463) at SliceScale 0.63.
- A UIGradient multiplies BackgroundColor3, so set the base to white.
- FredokaOne and Gotham have no "✓" glyph. Use `Kit.check`.
- UIGridLayout can't centre a partial last row. Build rows instead.
- ClipsDescendants ignores UICorner, so round the inner bands themselves.
