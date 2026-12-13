# Cutting board pieces

> **Superseded 2026-12-10:** don't cut pieces from boards any more. Every piece is generated whole; see [[Generating UI layers]]. This note is kept only as a record.

To match a board 1:1, its blank UI pieces (card paper, rarity ribbons, pill buttons, tabs, planks) are cut straight from the board PNG. Text and icons are removed and live text goes on top. Pieces live in `assets/art/ui/board/`. The scratchpad scripts are `cut2.ps1`, `paper.ps1` and `mask.ps1`.

- **Fill the middle with a per-row median of several clean column ranges,** blended about 8 px into each end. Copying one column made streaks, and a hard edge between end and middle made a visible seam on every piece (first pass, 2026-12-08).
- Pick the clean ranges by scanning for the white text and the gold rivets; don't guess them.
- **Keying:** pills with a dark outline flood-fill from the edges through pixels lighter than the outline (`-Lum 120`). Wood planks have no closed outline: crop to the plank and apply a rounded mask instead.
- Card paper keeps the real left, right and bottom edges and fills the centre with flat paper colour (#f6e8da).
- **Review on the panel-wood colour at 2× and at 1:1 before uploading** (see [[Working with the user]]).

Related: [[Shop board spec]], [[Boardwalk UI kit]]
