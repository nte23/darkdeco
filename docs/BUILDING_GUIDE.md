# Building guide: a new single building from `blank/`

> `blank` is now the casino exterior study requested on 2026-12-01, not an empty
> template. Its current parts are documented in `blank/README.md`. For the original
> empty starting point, copy `blank/` from commit `7344a83` into a new folder; do not
> overwrite the current casino study. The construction and style guidance below still applies.

For an AI coding agent (Codex, Claude Code) that has not seen how the casino tower (`tower/`) and
the newspaper house THE COURIER (`press/`) were made, and for the person who types the prompt.
Read `AGENTS.md` first (git rules, ownership, never start Godot visibly on the Windows machine).
The style rules live in the skill `.agents/skills/darkdeco-style/SKILL.md`; load it before you
model, light or review anything.

## 1. What a building is here

- One scene folder per building (`tower/`, `press/`, `blank/`), registered in `scripts/main.gd`
  `SCENES`. It shows ONE building, ground to mast, at the open world's true scale, alone under a
  red sky with no fog in front of it, and you fly round it with a free camera.
- `plan.gd`: every shared dimension, as named constants and small static functions. Heights come
  from the open world's layer stack (`openworld/plan.gd` `layer_y(i)`, L1..L8 = i 0..7; defaults:
  ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568). The building stands
  round x 0, d 0 (d = north, world z = -d), front = the SOUTH face, inside a 120 m lot.
- `regions/<part>.gd`: one file per part (3 or 4 parts), each `func build(b)` with a DecoBuilder
  `b` (`scripts/builder.gd`). Parts meet at flat horizontal seams named in the plan; each part
  closes its own top and bottom. `regions/env.gd` is the sky and backdrop only.
- `actors/<name>.gd`: figures and moving things (`func setup(world, opts)`), for example the
  people on THE COURIER's doorstep and its news ticker.
- `scene.gd`: the config (regions, actors, look, camera rig). `fly_cam.gd`: the camera's home pose.
- `tools/`: `views.py` (standard views, inside check, sheet), `post.py` (post a frame to the watch
  folder), `lit_share.py` (lit-window share against the casino).
- The SAME region and actor files run in the design scene and in the open world: the installer
  (`openworld/lots/buildings/building.gd`) builds every region except `env` into a lot, moves and
  turns it, darkens its dark colours to sit in the city fog, and rebuilds it live when a file is
  saved.

## 2. The steps

### 2.1 Start

1. Branch from an up-to-date main (`AGENTS.md`): `git switch main && git pull && git switch -c <name>-building`.
2. Copy the folder: `blank/` to `<name>/` (lower case, one word, for example `bank`). The folder
   name is the scene name. Do not copy `tools/__pycache__/` or any `*.uid` file (Godot makes new
   ones; copied UIDs would clash).
3. In every `.gd` file of the copy replace `res://blank/` with `res://<name>/`
   (`scene.gd`, `fly_cam.gd`, `regions/massing.gd`). `regions/env.gd` needs no change.
4. `scene.gd`: set `TITLE`. `plan.gd`: change the first header line to your building.
   `fly_cam.gd`: optionally the home distance.
5. Register it: add one line to `scripts/main.gd` `SCENES`:
   `"<name>": "res://<name>/scene.gd",   ## WIP: one building, <purpose> (no key: --scene=<name>)`.
   The digit keys 1-9 are all taken (`SCENE_KEYS`); do not add a tenth, start it with `--scene=`.
6. The tools find the scene from their folder name; keep the size constants at the top of
   `tools/views.py` in step with your `plan.gd` (they only aim the cameras).
7. Render once and post it (section 6). It must show the empty block before you change anything.

### 2.2 Design first, in `plan.gd`

Fill in the DESIGN block at the top of `plan.gd` with the checklist of section 3, then change the
tiers and add the constants for each feature (sizes, layers, offsets) and a function per seam and
per keep-out rectangle (see `press/plan.gd` `entry_clear()`: the part of a face that belongs to
another part). Every number another part needs goes into the plan, never into two region files.

### 2.3 Massing frame (within minutes)

Change only the tiers and the silhouette in `regions/massing.gd`: setbacks, the top, the plan
shape. Render the views, post the sheet with an honest caption. Judge the silhouette from
`front_full` and `corner_full` against `screenshots/tower/` and `screenshots/press/`: it must be
a different building from 600 m.

### 2.4 Split into parts

Move each marked section of `massing.gd` (FOOT / BODY / TOP) into its own file, plus a part for
the front add-ons if there is an entrance or signs, and list them in `scene.gd` `REGIONS`
(`["env", "foot", "body", "front", "top"]`). One owner per part (one agent each if you work with
several). Rules: a part builds only between its seams, closes its own top and bottom, stays inside
its tiers' half width + `PROUD` except named add-ons, and paints stone with the plan's
`stone_col()` so the seams match. Write the part's design as its file header (FORM, LIGHT,
KEEP-OUTS), as `press/regions/body.gd` does.

### 2.5 Detail

Big simple forms only: piers, broad flutes, deep reveals, nested arches, setbacks, a crown.
Then the signature features (sign, clock, lit crown, ticker). Then the human-scale places with
their giant composition, and the figures (`actors/`).

### 2.6 Light

Windows last, and few (the skill's rule 6). Every lit thing gets its falloff on the stone round it
(section 5, light helpers). Run the lit-share check.

### 2.7 Checks

Section 6. Do not call anything done without the views sheet, inside check 0 and a clean log.

### 2.8 Install in the open world

Two shared files (owned by both people: small change, say it in the pull request):

1. `openworld/lots/handbuilt.gd` `BUILDINGS`, one entry:
   `{"name": "<name>", "scene": "res://<name>/scene.gd", "lot": "<lot>", "front": "south"},`
   (`front`: the direction the building's south face turns to: south, east, north or west; face
   the canyon the entrance should look onto).
2. `openworld/plan.gd`: add the lot to `HANDBUILT_LOTS` (the generator then leaves it empty) and,
   if the district gets a name, a `DISTRICTS` entry `"<District>": {"lots": ["<lot>"], "layers": []}`
   (hand-built lots only take the name). If the neighbours hide the building, lower them in
   `LAYER_CAPS` (as done round D3 and F3), never shrink the canyons.
3. Pick a free lot: not D4 / E4 (scene 1's place), D3 (casino), F3 (THE COURIER), C3 / C4 (the
   spawn bridge), G4 (Hangar); check with `python openworld/tools/views.py` that no bridge the
   network needs lands on it.
4. Test before touching the real list: `python tools/shot.py out.png --scene openworld --extra=--buildings-test=res://<name>/scene.gd`
   builds your building in the main canyon at x -150 (log line `[buildings] watchtest built ...`).
5. `--<name>=0` leaves the lot empty, `--<name>-tone=1` shows the design scene's colours there.
   In the running open world, saving a file rebuilds the building about a second later (key U forces it).

### 2.9 Pull request

Small commits; commit the `.uid` files Godot creates for your scripts; never commit
`screenshots/`, `.godot/`, `__pycache__/`. Push the branch and `gh pr create`; put the posted
views sheet in the description, list every shared file you touched (`scripts/main.gd`,
`docs/SCENES.md`, `AGENTS.md`, the two open-world files) and the lit-share numbers.
Add one row for the scene to `docs/SCENES.md` and to the scenes table in `AGENTS.md`.

## 3. Design checklist (answer before modelling)

Turn a one-line purpose into a design. Write the answers into the DESIGN block of `plan.gd`.

1. Silhouette: what is the one big shape, readable from 600 m, that differs from the casino (a
   bundle of organ-pipe piers stepping up to a fan crown and a lit lantern) and THE COURIER (a
   broad stepped slab with a clock drum and a radio mast)? Options: a broad low mass, a twin
   shaft, a stepped pyramid, a cylinder drum, a bridge-building, a tower with a great arch through it.
2. Three or four signature features that say what the building is, all at giant scale: a lit
   sign with the name, a clock, a lit crown or lantern, a great window, a moving ticker, a beacon,
   a statue-like pylon pair.
3. The two or three places a person would stand (an entrance, a terrace, a dock): which layer
   (they sit on walkable layers L1..L8), which face, and the giant composition round each (a tall
   arch, nested reveals, a marquee, pylons, a lit glass column above it).
4. What is lit: the signature features, the human-scale places, a few window runs. Everything
   else is dark stone with its gradient.
5. The parts and their seams (which layer each seam sits on) and who owns which part.

Ask the person only if the purpose is unclear (section 8).

## 4. Style (summary; the skill is the source of truth)

The rules, with reasons, DO / DON'T and examples, are in `.agents/skills/darkdeco-style/SKILL.md`.
In short: flat, painted, monumental art deco, never "a cheap 3D model"; closed solids right from
every side; red only in the sky, amber only as light; the design scene has no fog; painted light
that visibly lights its surroundings, never engine lights; few tall window strips, mostly dark; clean
glass with a few bars, nothing behind it; big lit signs and labels; a giant composition round
every human-scale place; only the game's own figure rig.

## 5. The kit

### The builder (`scripts/builder.gd`, API notes in `docs/AGENT_GUIDE.md`)

```gdscript
func build(b) -> void:
	b.fog = 1.0     # fog weight: the open world fogs the building; the design scene has no fog
	# a quad with an EXPLICIT outward normal (always pass it for closed solids)
	b.quad(a, bb, c, d, Callable(self, "wall_col"), Vector3(0, 0, 1))
	# shade = a Color, or Callable(p: Vector3, n: Vector3) -> Color evaluated per vertex
```

- Colour is per vertex and interpolated across a face: a gradient or a light falloff exists only
  where there are vertices. Cut tall faces at the gradient stops (`blank/regions/massing.gd`
  `box()` cuts at `Plan.stone_lift()`), subdivide faces near a light source, or use a spill grid.
- Colours are final on screen in the design scene (no fog). Do not pre-compensate for fog, and
  do not use the open world's pre-fog colours (`openworld/gen/kit.gd` MASS #0b1116 and the
  palettes of `deco_kit.gd` / `place_kit.gd`): without fog they come out near-black.
- Trap, `b.view_origin`: calls without an explicit normal (`b.quad(...)` with no `n`,
  `b.poly`, `b.window`, `b.overlay_poly`, `b.glow_poly`) turn their normal toward
  `b.view_origin`, which defaults to the old fixed camera at (0, 5.2, 0): INSIDE your building. A
  window on the north face then faces inward and disappears. Before each such call set
  `b.view_origin = point_on_face + face_normal * 1000.0` (`tower/regions/shaft.gd` line ~459,
  `press/regions/body.gd` `_bay`). It matters most for `b.window` and plain surfaces, which are
  drawn with back-face culling; overlays and glows are drawn from both sides.
- Trap, halos: `b.glow(pos, r, col, inten)` is a flat disc facing south (+z); seen from east or
  west it vanishes. Add a second disc in the y-z plane, as `tower/regions/crown.gd` `_halo()`.
- Each part closes its own top and bottom; faces looking up or down are `Plan.DEEP`.

### Plain solids (`openworld/gen/kit.gd`)

```gdscript
const Kit = preload("res://openworld/gen/kit.gd")
Kit.box(b, x0, x1, y0, y1, d0, d1, Plan.WALL, Plan.DEEP, Plan.WALL_X, true)  # closed box, flat colours
# normals: Kit.N_NORTH (+d), N_SOUTH, N_EAST, N_WEST, N_UP, N_DOWN
```

For gradients use the cut box of `blank/regions/massing.gd` with a Callable shade instead.
`openworld/gen/place_kit.gd` (walkways, bridges, stair doors, docks, shops) and
`openworld/gen/deco_kit.gd` (generated tower dressing) belong to the open-world generator: they
batch geometry in static buffers (`begin()` / `flush(bld)`) and use pre-fog colours. Neither the
casino nor THE COURIER uses them; read them for proportions, build your own parts.

### Painted light, model A: area sources (`tower/light.gd`, used by `tower/regions/portal.gd`)

```gdscript
const Light = preload("res://tower/light.gd")
var srcs := [Light.area(centre, Vector3(0, 0, 1), Vector3(3, 0, 0), Vector3(0, 6, 0), 1.0, 8.0)]
func wall_col(p: Vector3, n: Vector3) -> Color:
	var c := Plan.stone_col(Plan.wall_base(n), p, n)   # stone gradient (Light.stone inside)
	return Light.lit(c, p, n, srcs)                     # + the warm light of the sources
```

A source is a glowing rectangle (centre, the side it shines to, half extents, intensity, reach in
m). The falloff really ends (2.5-4.5 reaches); light is added in linear light with a soft knee.

### Painted light, model B: point / segment sources and spill grids (`tower/paint.gd`)

```gdscript
const Paint = preload("res://tower/paint.gd")
var lamp := Paint.point(pos, 6.0, 1.0, Plan.LIT)            # reach 6 m, strength 1
var slot := Paint.segment(a, bb, 11.0, 1.0, Plan.LIT, 0.2)  # a lit strip
func col(p, n): return Paint.shade(base, ambient, [lamp, slot], p, n)
# or an additive grid laid 6 cm in front of a big flat face (no subdivision of the face needed):
Paint.spill(b, origin, u_vec, v_vec, 32, 20, face_normal, [lamp, slot], 0.06)
```

Used by `tower/regions/dock.gd`, `crown.gd`, `shaft.gd`.

### Lit windows and their falloff (`press/regions/body.gd` `_lit`)

```gdscript
b.view_origin = bl + face_normal * 1000.0
b.window(bl, br, br + up, bl + up, {"color": Plan.LIT, "cols": 1, "rows": 6, "bar": 0.02,
	"intensity": 1.0, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
# then a warm-to-clear alpha overlay round it on the wall (sill strongest):
b.overlay_poly(PackedVector3Array([i0, i1, o1, o0]), [warm, warm, clear, clear], 1.0, 0.0)
```

Glass: a few bars (`cols`, `rows`), brighter at the bottom; nothing behind it.

### Letters, signs, dot-matrix text (`press/letters.gd`)

```gdscript
const Letters = preload("res://press/letters.gd")
Letters.emit(b, "THE COURIER", Vector3(0, 470, 42.1), Vector3(0, 0, 1), 11.0, Plan.LIT_HOT)
Letters.emit(b, "NAME", pos, n, 11.0, col, {"style": "skeleton", "depth": 0.4, "side": dark})
Letters.emit_column(b, "COURIER", top_pos, n, 9.0, col, {"gap": 1.8})    # a vertical blade sign
Letters.dots(b, "HEADLINE", pos, n, 0.5, lit, {"off": dim})              # a dot-matrix band
```

A–Z, 0–9 and a little punctuation. The moving ticker is an actor: `press/actors/ticker.gd`.
Letter height: about 8-12 m to read from 600 m.

### Figures (`scripts/actors/person_rig.gd`)

Copy `press/actors/entry_people.gd`: one `PersonRig` per figure, dark coat and hat (faceless),
its own copy of the people material with `key_dir` pointing at the light behind it, so it reads as
a silhouette with a warm rim. Honour `--no-figures`. List it in `scene.gd` `ACTORS`.

### Open-world tone

The installer multiplies dark colours by `TONE` 0.7 (linear) and leaves bright and warm ones
(`openworld/lots/buildings/building.gd` `_tone`). So: write the design-scene colours as they
should look there; check the open-world look with `--<name>-tone=k`; do not darken your plan
colours for the city.

## 6. The checks (Windows: all through the hidden desktop)

```
python tools/shot.py screenshots/<name>_work/home.png --scene <name> --verbose
```
Pass: `SHOT_SAVED ... err=0`, every region line `[world] built region ...`, no `SCRIPT ERROR`,
`ERROR` or `WARNING` lines.

```
python <name>/tools/views.py --name r1
```
Renders front_full, corner_full, east_full, north_full (the whole building from four sides and
45 degrees), mid_front, top, foot, down, up into `screenshots/<name>_work/views/` and a contact
sheet. Pass: every view `ok`, `log errors/warnings: 0`. Add your own views for each human-scale
place (copy a line in `views()`). `--only a,b` renders a subset.

```
python <name>/tools/views.py --name r1 --inside-check
```
Pass: `inside check total: 0 magenta pixels` (magenta = a back face: an open shell or a face
turned inside out).

```
python <name>/tools/views.py --name r1 --post "what changed, what is still missing" --agent body
```
Posts the sheet to `screenshots/<name>/body_NN.png`, the folder the person keeps open. Post early
(the first massing frame within minutes) and often, with honest captions.

```
python <name>/tools/lit_share.py --views mid_front,front_full
```
Pass: the warm lit share is about the casino's at the same views (casino: mid_front 2.71 %,
front_full 1.27 %). Clearly higher means too many windows.

Also before the pull request: `python tools/shot.py X.png --scene tower` (and `press`,
`openworld`, `city`) still `err=0` if you touched anything shared, and the open-world test of 2.8.

## 7. macOS

`tools/shot.py`, `tools/holes.py` and `tools/hidden_run.py` are Windows-only (a fixed Windows
Godot path and hidden-desktop calls; see `AGENTS.md`). Do not change them. Render directly:

```
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
mkdir -p screenshots/<name>_work
"$GODOT" --path . --resolution 1672x941 -- --scene=<name> \
  --shot="$PWD/screenshots/<name>_work/home.png" --shot-time=0 --shot-frames=8 --size=1672x941
```

These are the exact game arguments `tools/shot.py` passes (`scripts/main.gd` `_ready`,
`_take_shot`). Add any of: `--pose=x,y,z,yaw,pitch` (metres; yaw degrees right of north, pitch
degrees down, in the style lens), `--inside-check` (back faces magenta), `--only=env` /
`--hide=a,b` (regions), `--no-actors`, `--no-figures`, `--ow-layer_gap=80 --ow-depth=450`,
`--tw-fog=1` (city haze preview). The `--shot` path must be absolute and its folder must exist.
Pass: the log line `SHOT_SAVED <path> 1672x941 err=0`, no `SCRIPT ERROR` / `ERROR` lines. A window
opens and closes for each frame; that is fine on the Mac.

`blank/tools/views.py` and `lit_share.py` (and their copies) run Godot directly when not on
Windows, from the `GODOT` environment variable (default the path above); `--inside-check`,
`--post` and the sheet work the same. Pillow and NumPy are needed (`pip install pillow numpy`).
Interactive: `"$GODOT" --path . -- --scene=<name>` (fly with the mouse and W A S D, E / Q up / down,
H home, F the city haze preview).

UNTESTED: everything in this section. It was written on the Windows machine from
`scripts/main.gd` and `tools/shot.py`; the non-Windows branch of `views.py` / `lit_share.py` has
never run. If a command fails on the Mac, fix the Mac branch only and say so in the pull request.

## 8. For the person: the prompt, and the agent's questions

Prompt to paste:

```
Build a new building from `blank/`: a <purpose>, called <NAME>. Follow docs/BUILDING_GUIDE.md.
```

Optional additions: the lot (`in lot G2`), the front direction, a reference picture path, "work
with three agents, one per part".

Questions the agent asks ONLY if the purpose leaves them open (otherwise it decides and writes
the decision into the DESIGN block):

1. What does the building do in the story, and who goes there (public, workers, criminals)?
2. Is there a name for the sign, or should the agent invent one?
3. Which of the human-scale places matter most (an entrance, a terrace, a dock, a roof)?
4. Is there a reference picture?
5. Should it be installed in the open world now, and on which lot?
