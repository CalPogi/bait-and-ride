# Bait & Ride

## The brain: `Brain/` (Obsidian vault)
- At the start of a task, read `Brain/00 Home.md`, then the notes it links that touch the task.
- Write back as you work:
  - research goes in `Brain/Research/`, with source links
  - decisions go in `Brain/Decisions.md`, dated, with a **Why**
  - design rules and specs go in `Brain/Design/`
  - workflow lessons go in `Brain/Workflow/`
  - images go in `Brain/_attachments/`
- One idea per note; link notes with `[[Note name]]`. Update a note rather than add a near-duplicate.
- The vault is the source of truth for design. If code and vault disagree, say so and fix one.

## Commits
- Author commits as the repo owner (`CalPogi <CalPogi@users.noreply.github.com>`).
- No `Co-Authored-By` lines and no AI attribution in commit messages or PRs (user rule, 2026-12-13).

## Project layout
- `game/`: Rojo project (Luau). Lint with `stylua src; selene src` before pushing.
- `assets/`: generated art and asset ids. `concepts/`: early studies and the icon sheet cutter.
- Testing is through the Roblox Studio MCP only; see `Brain/Workflow/Testing in Studio.md`.
