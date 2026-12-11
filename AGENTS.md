# Dark Deco: instructions for AI agents (Codex, Claude Code, ...)

This file is read automatically by Codex (`AGENTS.md`) and by Claude Code (via `CLAUDE.md`).
Two people work on this repo, each with their own AI agent: one on Windows, one on macOS.
Read this file, then `docs/SCENES.md`, before changing anything.

## The project
- A playable art-deco noir game in **Godot 4.7.2 (Forward+)**, GDScript. Main scene:
  `scenes/main.tscn`. The scene registry is in `scripts/main.gd`.
- **Scenes** (each one a config script plus its own folder of regions and actors):
  | scene | folder / config | status |
  |---|---|---|
  | city | `regions/`, `scripts/scenes/city.gd` | done, the reference look |
  | rooftops | `rooftops/` | concept stage (`concepts/`) |
  | undercity | `undercity/` (notes: `undercity/DESIGN.md`) | playable WIP |
  | interior | `interior/` (notes: `interior/DESIGN.md`) | playable WIP, the murder room |
| openworld | `openworld/` (concept: `docs/OFFENE_STADT.html`) | the new foundation: a to-scale skeleton city (key 7), walked as the detective with scene 6's follow camera; F flies (`openworld/walk/`) |
| tower | `tower/` | WIP: one building, the casino tower (scene menu, M) |
| police | `police/` (programme: `police/PROGRAM.html`) | WIP: the police headquarters CENTRAL, a watch tower with a depot flank on the lot either side, three lots wide (scene menu, M) |
| press | `press/` | WIP: one building, the newspaper house (scene menu, M) |
| blank | `blank/` | template: an empty building to copy for a new building (no key, `--scene=blank`; `docs/BUILDING_GUIDE.md`) |
| bank | `bank/` | AUREL RESERVE: a broad rounded bank with a rooftop temple, terraces and an air dock (key 4; `bank/README.md`) |
| lineup | `lineup/` | THE BUILDINGS (key 2): every hand-built single building in one row, built from the open world's own files; N / P step between them |
| backdrop | `backdrop/` | five plain background buildings in a lineup (scene menu, M) |
| station | `station/` | WIP: one building, the department store MERIDIAN with STATION WEST at its foot; installed in open-world lot F4 (scene menu, M) |
| station_hall | `station_hall/` (notes: `station_hall/DESIGN.md`) | WIP: inside STATION WEST, walkable, a rail camera (scene menu, M) |
| powerplant | `powerplant/` | WIP: the power plant, a megastructure on the city's outskirts (scene menu, M) |
| valmont | `valmont/` | WIP: one building, VALMONT, a billionaire's party tower; installed in open-world lot E2 (scene menu, M) |
| plaza | `plaza/` | WIP: THE PLAZA in open-world lot E3: a public square at L2 and a flight garage whose roof at L4 is the flight deck shared by the casino and VALMONT (scene menu, M) |
| mailyard | `mailyard/` (plan drawing: `mailyard/BLUEPRINT.html`) | WIP: the Mail Yard, the air-mail complex (depot hall, air yard, sheds, fortified HQ, tube exchange); installed off the grid 2.5 km west of the city (scene menu, M; open world `--yard-start`) |
| getaway | `getaway/` (notes: `getaway/DESIGN.md`) | WIP: THE GETAWAY, a scripted set piece with one-line prompts: the casino's poker table, a prize car, through the front window in slow motion, down the tower and into free flight (scene menu, M) |
- **Shared framework** (be careful, both people depend on it): `scripts/*.gd`,
  `scripts/actors/*` (player, person_rig, people, mocap gait clips), `shaders/`.
- **Docs:**
  - `docs/SCENES.md`: the scene config format, switching, tools, the hole test.
  - `docs/AGENT_GUIDE.md`: the DecoBuilder API and the region script shape.
  - `docs/STYLE_BIBLE.md`: the look, with measured palette and rules.
  - `docs/WORLD_PLAN.md`: camera math.
  - `docs/DESIGN.md`: the game design.
  - `docs/BUILDING_GUIDE.md`: how to build a new single building from `blank/` (steps, kit, checks, macOS).
- **Style skill:** `.agents/skills/darkdeco-style/SKILL.md` holds the confirmed style rules,
  palette, painted-light model and frame checklist (Codex loads it from `.agents/skills/`, Claude
  Code through `.claude/skills/darkdeco-style/`). Read it before building, lighting or reviewing
  anything visual, even if your tool does not load skills.

## The look (non-negotiable)
Flat, **layered** art deco, not 3D. The world is built as camera-facing flat silhouettes at
5-7 discrete depths, separated by teal haze (#3c5764), with near-black edge slabs, vertical
deco towers, bridges as thin bands across the frame, painted light (window strips, small
halos, one warm focal point) and red **only in the sky**. Avoid these: deep decks pointing
into the picture, visible top faces, real point-light pools, modeled CG detail, texture/noise.
Every scene uses the same fixed camera and lens (the camera only slides, it never rotates).
Reuse the existing character rig (`scripts/actors/person_rig.gd` / `people.gd`). Never
invent a new character. Full rules: `docs/STYLE_BIBLE.md`.

## Railings and barriers
- Derive railings from the actual walkable boundaries, throughout the project. Protect
  both open sides of a bridge and connect them continuously to the adjoining walkway
  railings, with joined corners and clear openings at walkable junctions.
- Do not draw arbitrary fence runs, duplicate rails, floating ends, or rails across
  an intended route. Walls already enclosing a path do not need a second barrier.
- Visible barriers and their blocking colliders must agree. Check bridge ends, stairs,
  galleries and branches together in plan and from the playable camera views.

## Git workflow
- **Never commit or push directly to `main`.** `main` must always open and run.
- Start each task from an up-to-date main, on a new branch:
  `git switch main && git pull && git switch -c <short-topic>` (for example `interior-clock`).
- Make small commits with clear messages. Push the branch and open a **pull request**
  (`gh pr create`). The other person takes a quick look and merges.
- Keep branches short-lived (merge within a day or two). Rebase or merge `main` in if
  your branch gets behind.
- **Always commit the `.uid` files** Godot creates next to scripts and resources.
- Never commit `.godot/`, `screenshots/` or `__pycache__/` (already in `.gitignore`).
- Don't rewrite shared history (no force-push to `main`, no rebasing other people's branches).

## Who owns what (avoid editing the same files at once)
Godot `.tscn`/`.tres` scene files are text, but conflicts in them are painful to resolve. Stay
inside the folder you own. If you must touch a shared framework file (`scripts/`,
`scripts/actors/`, `shaders/`, `tools/`, `docs/SCENES.md`), keep the edit minimal and mention
it in the PR description, so the other person knows.

| area | owner |
|---|---|
| city, undercity, interior, rooftops (existing scenes) | nte23 (Windows) |
| openworld: plan, generator, camera (`openworld/plan.gd`, `openworld/gen/`) | both; small PRs, say what you changed |
| openworld: a hand-built lot (its own folder, replaces the generated lot) | whoever took the lot |
| _new scenes / features: fill in when agreed_ | _friend (macOS)_ |

New scene = new folder (like `undercity/`) + one registry line in `scripts/main.gd`.

## Running and testing
### macOS
- Install Godot 4.7.2 (same version, or project files churn), open `project.godot`, press F5.
- Command line: `/Applications/Godot.app/Contents/MacOS/Godot --path . -- --scene=interior`
  (game args such as `--scene=`, `--spawn=` and `--gap-color` are listed in `docs/SCENES.md`).
- `tools/shot.py`, `tools/holes.py` and `tools/hidden_run.py` are **Windows-only** right now
  (a hard-coded Windows Godot path and hidden-desktop Win32 calls). Don't "fix" them by
  breaking Windows. If you need them on the Mac, add a macOS branch (Godot path from an
  env var `GODOT`, run without the hidden desktop) that leaves Windows behavior unchanged.
### Windows (nte23's machine)
- **Never start Godot visibly** (no editor, no direct exe runs, no `--headless`/`--quit-after`
  check runs, no `--visible`): the user plays fullscreen while agents work. Render only through
  `python tools/shot.py ...` / `python tools/holes.py ...`, which use a hidden desktop.
### Checks before opening a PR
- The game starts without script errors, and you tried the scene you changed.
- New or changed geometry passes the hole test for its scene (`python tools/holes.py --scene <name>`
  on Windows; on the Mac, look for gaps with `--gap-color` across the drift range).
- Put a screenshot of the visual change in the PR.
