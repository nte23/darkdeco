# THE GARDENS: build design

Second pass, 10 December 2026, by the build architect. Binding for file ownership and interfaces. The manager's
twelve decisions are the frame; section 11 lists where a measured fact disagrees; section 13 answers both reviews.
Sources: `path:line`, or a report name = `C:/code/darkdeco/screenshots/gardens/_work/game/results/<name>.md`.
BRIEF = `C:/code/darkdeco/screenshots/gardens/_work/build/BUILD_BRIEF.md`. DATA = `gardens/data/plan_mid.json`
(1,569,655 bytes, export 2026-12-10T02:11). README = `gardens/data/README.md`. "Derived" = calculated by me from the
named source; UNVERIFIED = not measured in the game. Counts move with every model fix; `plan_game.py --verify`
prints the current ones (1.4).

## 0. Rules for every builder
- Never start Godot. A render is only `python gardens/tools/render.py OUT.png --scene NAME ...`, one at a time; the
  walk proof runs as in 6.4. Write only your role's files (section 9); never edit outside `gardens/`.
- **Model coordinates are game coordinates:** x east, z SOUTH, y height, origin at the plinth centre (README 19-20);
  front "south" is unturned (`openworld/lots/buildings/building.gd:118-127`). Never flip z.
- **Site offset.** Every Gardens root node (each region's `b.root`, the actor's root) sets `position =
  Plan.site_offset()` (1.2); colliders follow (`collisions.gd`, `cam_collide.gd` read `global_transform`). Distances
  use `building.global_transform.affine_inverse() * camera`.
- Numbers come from `Plan` or a named constant in your file. Meeting solids overlap 0.5 m. `b.light = 0.0` always.
- **Normals.** Pass an explicit normal on every face. `b.window()` turns its normal toward `b.view_origin`
  (`scripts/builder.gd:626`), default CAM (0, 5.2, 0) (`builder.gd:75`), inside the plinth: wrap it as
  `gardens/kit.gd:106-109` does. `b.glow()`/`glow_px()` always face +z (`builder.gd:663-678`): forbidden.
- **Detail is closed or two-sided** (single-sided pieces fail the inside check, check_terrace.md) and never draws in
  the plane of a shell face (2.4).
- **No constants inlined across files.** `building.gd` recompiles in the order scene, plan, top level, `regions/`,
  `actors/`, other folders (`building.gd:297-319`), so `kit/` and `detail/` come after their users. Read another
  file's values through static functions, never `const X := Other.Y`.
- **Worker steps** use only builder buffer calls, `press/letters.gd`, the kits, `flora.rows()` and `ctx.data`.
  Forbidden: nodes, `commit`, `solid_box`, `place_kit.gd`, `person_rig.gd`, flora's static caches, `Plan` statics,
  and `Builder.fogged`/`unfog`/`fog_amount` (static `fog_params`, `builder.gd:47`, is rewritten on the main thread by
  `openworld/lots/handbuilt.gd`).

## 1. Data

### 1.1 Files and flow
| file | owner | what |
|---|---|---|
| `gardens/concepts/spiral2_model.py` | model owner | the only place where geometry is worked out |
| `gardens/tools/export_plan.py` | EXPORTER | writes `gardens/data/plan_<preset>.json`; `--verify` rebuilds surface and solid from the JSON and compares with the model (README 8-15) |
| `gardens/tools/plan_game.py` | DATA-PY | classification, ownership and checks over the exported tables, written under `game` in the same JSON; called by `export_plan.py`; never new geometry |
| `gardens/plan.gd` | DATA | the loader; the only GDScript that reads the JSON |

After any model change: `python gardens/tools/export_plan.py --preset all --verify` must print "Verify OK" for each
preset plus every `plan_game` line. Nothing re-exports by itself: whoever edits the model re-runs it, and
`--verify-only` catches a stale file through the model's sha256 in `about`.

### 1.2 `gardens/plan.gd` (statics; `const Plan = preload("res://gardens/plan.gd")`)
- `preset()`: `--gardens-preset=compact|mid|broad`, default `"mid"`. `railway()`: `--gardens-railway=0|1`, else
  `railway.default`.
- `ok() -> bool` (main thread only): parses on the first call and when `FileAccess.get_modified_time()` changed,
  prints `[gardens] plan <preset> loaded in N ms (B bytes)`; false, with one `push_error`, if the file is missing,
  `about.format != 1` or `check_layers()` is not empty, and then nothing Gardens builds. Shell calls it first.
- `data()`: the cached parse, no file check; the actor hands it to jobs as `ctx.data`.
- `check_layers()`: `about.layers` (0/80/144/244/316/412/480/568) against `OpenPlan.layer_y(0..7)` at 0.01 m.
- `site_offset() -> Vector3`: zero stand-alone. In the open world (the building node within 1 m of
  `OpenPlan.GARDENS_AT`): `(c.x - G.x, 0, -(c.d - G.y))`, c = `site.world_centre`, G = `OpenPlan.GARDENS_CENTRE`.
  One warning line if the offset `footprint.plinth_foot` leaves `OpenPlan.GARDENS_RECT` (mid does: ±330.5 x ±311 m
  around d 812 against the cleared ±315 m around d 795, `openworld/plan.gd:83-86`).
- Frame: `P(f, a, r, y)`, `AR(f, p)`, `out_n(f)`, `walk_n(f)`, `lv(m)`, `edge(f, m)`, `foot(f, m)`,
  `is_street(f, m)`, `rect_pts(rect, y)`; each also as `P_d(data, ...)` for workers. Tables: `items(key)`,
  `by_id(key, id)`, `hall(id)`, `halt()`, `crown()`; integers arrive as floats (`int()`). Derived: `pieces()`,
  `owned(piece, key)`, `walk_floors()`, `walk_edges()`, `soffits()`, `barriers()`, `private_ledges()`.
  `seed(id, salt)` hashes preset, id and salt; all variety uses it.
- Kept for the lab until M6: `ground_y()`, `layer_y(i)`, `base_y()`, `summit_y()`, the palette constants. The
  stand-in geometry (BASE, TIERS, tiers() and the rest) goes in M1 with `regions/massing.gd`.

### 1.3 What the data holds and what it does not (README 28-96; exporter report)
- **Proven** by `--verify` against `surface_y` and `_solid_at` (`spiral2_model.py:1064, 1086`): the walkable
  surface (corner flights, landings, planter top +1.2 m, hall bridges, cell tops, plinth) and the solid. Mid: 45,000
  points, 0 disagreements; a mutation test flagged 581 of 4,817. **Not proven**: vaults, arched fronts, galleries,
  viaduct, other bridges, tower galleries, berths; nav from them is proven only by the M3 routes.
- **Missing** (requests to the model owner, role MODEL):
  - MODEL-1, stair bands. BAND_* give only a, width 12, lane 5, 2.667 m per flight, a 12.99 m footprint (README 87).
    12.8 / 2.667 = 4.8 flights per ledge step, so no landing meets a ledge; the groove is "one ledge step deep"
    (`spiral2_model.py:773`), about 4 m (band_S2 cut at 285, foot at 289). The model splits each segment per ledge
    interval, lays out lanes, landings and walls, cuts the cells to the footprint, validates and exports them.
  - MODEL-2, access. 87 mid ledge runs (6.62 km) cross no band: S 56, E 13, W 10, N 8 (my count, `ledges` against
    `bands.runs`, a ±6 m; compact 87 / 5.67 km, broad 63 / 3.41 km). On S every band above S0 is west of the axis
    (`bands.at.S` -21, 77, 168; a = -x). The model adds a band east of the axis or short stair links.
  - MODEL-3, palm wells: "enclosed in the mountain to a door in the next street's riser" (`spiral2_model.py:552`),
    but cells cover the well centres (A tiers 19-20, 298-316; B 25-28, 364-412; C 34-36, 454.5-480; my query). The
    model exports each shaft (rect, y range, door rect) and cuts the cells.
  - MODEL-4, railway marks: `halt.platforms` run 25 m outside hall A's glass; FOOTBRIDGE_L4 hangs under the
    viaduct but is not in `railway.pieces`.
  - The 16 residents' cores have no position: drawn as locked doors (6.3), not walked.
- Corner flights end up to 0.014 m from `a_level`: joins use 0.02 m. `ledges[].planter_rect` is the exporter's
  reading of the rule at `spiral2_model.py:1360`. `cameras` are the painter's (f in pixels); `views.py` converts.
- Parse time of 1.16-2.05 MB is UNVERIFIED. If the plan row fails, cells go out as flat arrays without y0, y1, ij
  (mid cells 947 kB to 455 kB, the exporter's measurement).

### 1.4 `game` (computed in Python by `plan_game.py`)
| key | content | read by |
|---|---|---|
| `pieces` | `{id, kind, face, lap, run, m:[m0,m1], a:[a0,a1], aabb, owns:{table:[indexes]}, est_verts}` (3.1) | actor, composer |
| `light_units` | one per face and lap, plus HALLS and SUMMIT: the light items it owns (3.2) | actor |
| `soffits` | `{rect, y}`: every cell bottom not covered by the tier below or a solid | shell |
| `barriers` | closed boxes for every planter wall, parapet and flight side wall: `{p0, p1, w, y0, y1, kind}` | shell |
| `walk_floors` | flat `{id, piece, kind, rect, y}` or ramp `{id, piece, kind, p0, p1, width}` | nav |
| `walk_edges` | `{piece, a, b, kind: planter/rail/wall/parapet/glass/door, h, draw}`, 3D points, ramps included | nav, rails |
| `private_ledges` | ledge indexes closed by a parapet: unreached runs, lap 5, N cornices under 2.5 m | ledge kit, nav |
| `camera_shells` | `{piece, quad}`: the clear low bays of the hall fronts | nav |

Walk floors come from exported tables only (streets, ring, public ledges minus planter, corner flights and
landings, halls, galleries, bridges, berths, tower galleries, lookout, summit; band and well flights after MODEL-1
and MODEL-3). Ramp side edges are sloped segments from `corner_flights[].side_wall_r` and the band walls.
`plan_game.py --verify` prints one line per check:
- surface: seeded samples over walk floors lie on exactly one floor within 0.02 m; planter-top samples (beyond
  `stair_w`, README 74-76) excluded;
- reach: every walk floor reachable from RING with lifts and railway off; unreached ledges must be private
  (count per face);
- edges: every drop over 0.15 m has an edge, no edge crosses a junction; floors: every `floors[]` rect covered;
- ownership: each item in exactly one piece or light unit; every soffit over empty space;
- variety: no door or lit window within 3 m of the same a on ledges m+1 or m+2; lit groups per face and lap (5.2);
- counts: cell quads, shell vertices by kind, barrier boxes, strip km, pieces per kind, floors, edges (mid 02:11:
  9,975 cell quads = 59,850 vertices, 1,011 exposed walls, strips 7.10 km; my count).

## 2. The start (decision 2)

### 2.1 Scene
`gardens/scene.gd`: `REGIONS := ["env", "shell", "nav"]`, `ACTORS := ["detail", "figures"]`. The open world skips
`env`; the collision service skips `env` and `nav` (`openworld/speeder/collisions.gd:100-102`), so `shell` is the
speeder collider and play-camera blocker. `regions/massing.gd` is deleted in M1.

### 2.2 `regions/shell.gd`: plain colours, from data
All in the mesh `surfaces`, except the hall skies (item 6).
1. Plinth: one frustum from `plinth.foot` to `plinth.top`, bottom skipped.
2. Cells: top and every side not in `skip` (bottom always skipped). Risers per face `SHELL_TONE[face] = [low,
   high]` by y, in the reference's warm light grey: #2c3337 in shade, #454546-#5b5754 lit (BRIEF 209;
   check_terrace.md found #262c30-#353a3c too dark and blue). Treads DEEP on ledges, C_FLOOR on streets. Final.
3. Exposed walls with their normals; walls inside a hall's `front_rect` get the warm inner wash.
4. Soffits from `game.soffits`, facing down.
5. Corner flight blocks from `corner_flights`, sloped band lowered 0.06 m, with solid side walls.
6. Halls A, B, C: fins and shoulders (`solids`); warm plain quads for the front above the hub line and the vault;
   the low bays not drawn (clear glass, decision 6). Inside, each vault gets a painted sky: a mesh `hall_sky`
   0.2 m inside the vault, facing in, unshaded, the measured sky ramp (horizon #4f5c64 to streaks #5c3735,
   SKILL.md 116). It closes the hall to the eye (from inside, the culled vault and the cells above would show sky
   through the mountain) and to the inside check; the `surfaces` vault holds the camera (`backface_collision`,
   `collisions.gd:129`). Not night glass: dark inner panes read as "a closed brown room" (do_glass.md:50, 58).
   Hall A's portal only with `Plan.railway()`.
7. Railway, only with `Plan.railway()`: halt, viaduct, piers, train as boxes.
8. Crown: podium, temple, bar, lookout, lit door, the bronze fan of 9 ribs inside a closed outer rim (no spiky
   outline), clock disc, the sign through `press/letters.gd`.
9. Towers, bridges, berths, tower galleries, the hall bridges, lift slots as dark quads.
10. **Barriers** from `game.barriers`: planter walls, parapets and flight side walls as plain closed boxes (about
    30,000 vertices, derived, UNVERIFIED). The visible barrier exists from frame one with its collider; detail
    only plants and lights them.
11. After MODEL-1 and MODEL-3: band flight slabs and landings with their side walls, well flights, and each
    enclosed shaft drawn as inward walls and a ceiling with the exit gap in the riser. As `surfaces` they become
    the play camera's walls and ceilings (2 x 2.667 m per scissor lane is less than the boom's height, finding R2-7).

### 2.3 Start cost (derived; M1 measures)
- Shell, mid: cells 59,850 + exposed about 6,066 + halls, crown, flights, towers about 15,000 (UNVERIFIED) +
  barriers about 30,000 + soffits (printed by the verify) = about 111,000 vertices. At 1.04 µs (`r_base.log:8`)
  to 2.3 µs (skeleton.md) per vertex: 115-255 ms, plus `building.gd`'s GDScript tone loop when tone is not 1.0
  (`building.gd:171-172`, UNVERIFIED cost).
- Collision copy: about 37,000 triangles at 1.21-2 µs (`r_base.log:9`, BRIEF 83) = 45-74 ms.
- Nav (6.1), plan parse, actor setup: UNVERIFIED.
- The rows of section 7 each match one log line. If M1 exceeds them, in this order: lean cell export, merge
  coplanar cell tops in `plan_game.py` (data, not geometry), tone in Python at export for the shell's colours.

### 2.4 Shell and detail never fight; walking at start
A detail element is (a) a closed solid on a shell face, bottom skipped, sunk 0.05 m; (b) a face at least 0.05 m out
along a shell normal (light units 0.2 m, UNVERIFIED depth precision, checked in M1 and M5); or (c) additive light
or a MultiMesh plant. Detail never redraws risers, treads, cut walls, barriers or hall glass. `regions/nav.gd`
builds every floor, ramp, barrier, back wall and camera shell at start; furniture blockers come with their piece (a
missing one is a glitch, never a fall).

## 3. The detail actor

### 3.1 Pieces (`game.pieces`)
| kind | id | contents |
|---|---|---|
| lap | `<face><lap>_<run>` | street k of that face and lap with its corner block, the ledges up to the next street, band segments, riser dressing, plants; runs of 100-150 m along the street's level part |
| foot | `<face>0_<run>` | a ring side, market shops, plinth ledges |
| hall | `HALL_A/B/C` | glass dressing, interior, galleries, well, palms, cafe and kiosk |
| halt | `HALT` | only with `Plan.railway()` |
| summit, tower | `SUMMIT`, `TOWER_SW`, `TOWER_E`, `FOOTBRIDGE_L4` | crown precinct and berths; galleries, rails, lamps |
Linear items are clipped at run edges `[a0, a1)`; others go to the piece holding their a-midpoint; items inside a
hall's footprint go to the hall. Counts are printed by the verify (1.4).

### 3.2 Passes
- **LIGHT unit** per face and lap, plus HALLS and SUMMIT (about 25 units, derived): lit windows in their groups,
  shop-front glow merged per cluster, hall panes, the sign halo. No visibility end: only painted light reads
  through the haze past about 500 m (BRIEF 73). One mesh and one halo MultiMesh per unit.
- **FULL mid**, visibility end 900 m: arcade, shop fronts, steps, tall palms, big planter clumps, street-lamp
  halos (they would read as lit ribbons from the city in the LIGHT pass, check_terrace.md:39).
- **FULL near**, visibility end 350 m: rails, furniture, doors, small plants, vines.
Ranges have a 10 % margin and no fade (dither adds noise, check_glass.md). A job returns lean meshes per buffer,
flora rows per kind, halo rows, blocker boxes (in the face frame) and figure spots.

### 3.3 Threads: `gardens/detail/jobs.gd` (replaces `chunks.gd`; fixes check_defer.md)
- The worker writes only its own `Job` (RefCounted, typed fields); task ids live in the actor's array; the main
  thread reads a Job only after `WorkerThreadPool.is_task_completed(id)`. The task Callable holds the Job and step
  Callables, never a node. A step is at most 10 ms and checks `Job.cancel` first.
- **Live update.** `building.gd` recompiles changed scripts in place before it rebuilds (`:254-287`), at the
  earliest after its 1 s poll and 1 s settle (`:21-32, 221-242`). Every 0.25 s the actor compares
  `get_modified_time` of the same files (every `.gd` under `gardens/` but `tools/`, `:322-332`); on a change it
  cancels and waits for every job (at most one step each) and queues nothing; with no rebuild within 3 s (content
  unchanged) it resumes. Key U recompiles at once and is not covered. `_exit_tree` also cancels and waits.
- Lean format for surf, mid, near: vertex, normal, colour, UV2 (check_defer.md); windows keep the full format
  (`deco_window.gdshader:5-6, 18-19`). Tone: `jobs.tone()` copies `building.gd:204-215`, once per job on the Ctx
  palette. Flora gets `opts.tone`; olive escapes the tone rule (check_plants.md:21), so plant darkness lives in the
  plant palette. No disk cache in version 1.
Signatures: `class Job` (`id, pass_, cancel, meshes, flora, halos, blockers, spots, verts, build_us, err`);
`class Ctx` (`data, piece, pass_, rng, palette, flora, blockers, spots`); `static func start(job, steps, mats) ->
int`; `static func lean_mesh(g) -> ArrayMesh`; `static func attach(parent, job, mats, ranges) -> Node3D`.

### 3.4 `actors/detail.gd`
- Setup: `mats = world.mats`, tone `world.get("tone")` (`building.gd:68`) or 1.0, `Flora.warm(tone)`; the first job
  starts on the first `_process`. `--gardens-pieces=ID,ID` limits the list; `--gardens-detail=0` turns detail off
  (the baseline of every difference measurement).
- Every 0.25 s (d = distance in the building's local frame to each AABB) queue FULL for d < 150 m, then the LIGHT
  units, then FULL for d < 700 m, nearest first; at most 2 jobs run (do_defer.md). Each frame attach at most one
  job, stopping at 4 ms (20,000 cards took 3.9-4.2 ms, do_defer.md). Free the FULL nodes of the farthest piece with
  d > 900 m when a FULL pass would break a budget row.
- With `--inside-check`, attach gives every opaque detail mesh the magenta `cull_front` twin of
  `tower/regions/env.gd:56-70` (that check twins only `surfaces` and `windows`, once, `:45-47, 60-61`). Detail
  meshes are named `detail_*`, never `surfaces`, so `cam_collide.gd:62-73` does not copy them.
- Log lines (`--verbose`): per job `[gardens] piece ID pass N: V verts, F plants, worker X ms, attach Y ms`; every
  5 s `[gardens] detail: L light / F full of N, V verts, P plants, actor frame max W ms, MB M`; once
  `[gardens] detail: all requested pieces attached`. MB = own vertices x format bytes + instance bytes.

### 3.5 Expected cost (derived; M2 measures)
The 120 m terrace piece without mass and colliders: about 16.2 ms and 13,800 vertices (do_terrace.md); workers
about 1.3 times slower (do_defer.md), so about 21 ms per FULL piece; budget 40 ms. Plant rows 3.4-3.8 µs per
instance (do_plants.md). Mid's pieces: 2-4 s of worker time, 1-2 s on two threads (UNVERIFIED).

## 4. The kits (statics, thread-safe unless marked)

### 4.1 Street, ledge, flight, prim: `kit/street.gd`, `kit/ledge.gd`, `kit/flight.gd`, `kit/prim.gd`
Rewritten from `terrace.gd` (frozen for the lab). Copied: `pool`, `hexa`, `lbox`, `bar`, `two_sided` to prim;
`shop_front`, arcade piers and cornice, `lantern`, `_umbrella`, cafe tables to street.
- Frame `Plan.P_d`; sizes from `params` (edge planter 3.5, arcade 5, clear walk 9.5, shop height 6).
- Shops from `owned(piece, "shops")`; planting along `street_planters` and `ledges[].planter_rect`.
- Corner flights from `corner_flights` with a mid landing on long runs; band and well flights from the MODEL-1 and
  MODEL-3 tables (tread lines, rails, light; the slabs are shell).
- Rails only from `walk_edges` with `draw: true`; one top bar, posts every 2.4 m in `near`.
- Fixed from check_terrace.md: blockers in the face frame, blockers for arcade piers, landing islands and benches,
  the ramp half a rise higher, fern blades inside the planter, no round pools in rows.
- Look: arcade soffit 5.5 m (BRIEF 137); maroon only on awnings and flowers; umbrellas cream #8a7763 or maroon.
Signatures: `street.build(b, ctx)`, `street.shop(b, ctx, s)`, `street.furniture(b, ctx)`, `ledge.build(b, ctx,
ledge, plan)`, `flight.corner(b, ctx, cf)`, `flight.band(b, ctx, seg)`, `flight.well(b, ctx, hall)`,
`prim.rail(b, e, col)`.

### 4.2 Flora: `flora.gd` (kept and split)
- `rows(kind, pos, h, opts)` pure for workers; `nodes(parent, kind, rows, opts)` and `warm(tone)` on the main
  thread; `scatter()` stays for the lab. One MultiMesh per kind a piece uses: one variant per kind at mid range,
  all variants only near (`flora.gd:47-48`). A vine with no yaw faces out from its wall (check_plants.md:23).
- **Near-camera shrink** in `flora.gdshader`: within about 3 m of the camera an instance scales toward its root, no
  dither (replaces a keep-out rule that would ban ferns from the 1.5 m ledge planters). On walkable ledges, palms
  only with crowns above about 6 m; nothing on a walk floor.
- Look: narrow feathered fronds, dark tops lit from below, thinner darker trunks, dark green never olive, maroon
  flower beds that read; a darker leaf palette (check_plants.md:47).
- From the plan only (`gardens` palm counts, planters, hall beds, galleries): seeded clumps of 3-7, gaps of 4-15 m,
  palms in groups of 2-3, bare concrete between, 4-10 times sparser than the lab. A far card per ledge run for low
  plants past 350 m (check_plants.md:22, 45), in the mid buffer. Never in `surfaces`.

### 4.3 Glass halls: `kit/hall.gd` (rewritten from `glasshall.gd`)
`build(b, ctx, h, part)`, part light, front, inside or railway. The real hall: half-round front, horizontal vault,
shoulders, fins, two courts, back hall. Kept: `bar()`, PANE_LO and PANE_HI, the sunburst with a rimmed hub,
haze cards at 0.35. Lit panes on the vault and the fan above the hub line (window buffer, 0.05 m out); clear low
bays with steel bars, dark palms against the warm interior; the painted sky inside (2.2 item 6) with ribs drawn
two-sided in front of it. A 1.5 m stone sill (the 4.4 m base read "empty and crude", check_glass.md); doors from
`doors`, 4 m wide, a maroon awning and lamps on the axis door; bays of about 8 m.

### 4.4 Light: `kit/light.gd` (painted only, decision 4)
- `wash(b, p0, p1, n, h, col, k)`: long and low, length at least 3 x height, strength about 0.2.
- `pool(b, c, ax, ay, col, k)`: stretched along the walk, never round, never in rows.
- `halo_rows(ctx, pos, r, col, k)`: camera-facing quads through `flora_halo.gdshader`, centre above the radius.
- `lit_window(b, quad, n, style)`: tall strips only; sets and restores `b.view_origin` (rule 0).
- Street lamps every 15 m (`terrace.gd:84`) in FULL mid. On ledges, light only at a lit window's porch.

### 4.5 Figures: `actors/figures.gd` (from M2, main thread)
`TP.Baker` (`valmont/actors/terrace_people.gd`), never in a worker. 20-40 standing figures per shown piece in the
M2 test renders (`--gardens-pieces`); in the whole build at most 40 per piece and 150 in all, from `Job.spots` within 250 m; one figure per frame (11 took 142-153
ms, check_terrace.md:10). Honours `--no-figures`.

## 5. Variety by rule (decision 7)

### 5.1 One composition per face
| face | axis | near the axis | middle | to the corners |
|---|---|---|---|---|
| S (city) | a = 0, the halls | HANGING GARDEN framing the halls | GALLERY | LOGGIA |
| W | TOWER_BRIDGE landing | GALLERY | LOGGIA | HANGING GARDEN by corner 5 |
| E | HIGH_BRIDGE landing | GALLERY | LOGGIA | HANGING GARDEN |
| N (back) | band_N2 (a 11, up to S18, `bands.runs`) | HANGING GARDEN spine either side | CORNICE with two or three balcony groups | plain planted CORNICE |
Each face has its one relief panel on its axis; no repeated small relief. Laps change the programme: laps 1-3
flats, lap 4 lawns and pergolas, lap 5 villas (DATA `laps`).

### 5.2 Ledge grammar (`kit/patterns.gd`, seeded, not periodic)
Bay words on 12 m bays: G a flat (door and one tall window in a deep reveal), L a dark loggia 4 x 6 m, B blank,
V a heavy vine clump. A ledge is a run-length sequence: a house of 2-4 bays (G and L), then a quiet run of 1-5
bays (B and V), lengths drawn from `Plan.seed(ledge id)` with the pattern's weights:
| pattern | house mix | quiet mix | planting |
|---|---|---|---|
| GALLERY | G-heavy | B and V | ferns, flowers, a palm group per house |
| LOGGIA | L-heavy | B | low shrubs, vines in clumps |
| HANGING GARDEN | rare houses | V-heavy | heavy curtains with gaps, maroon flowers |
| CORNICE | balcony groups only | B | narrow planting |
**Lit windows** are chosen per face as 3-6 loose groups per lap, each with its porch lamp and palm group; the rest
stay dark (SKILL.md:65-66 "lit windows spread evenly everywhere" is a DON'T). The verify checks stacking and the
limit (1.4). Private ledges carry no doors.

### 5.3 Streets
Programme from `laps` and `shops`: kinds, widths, clusters with garden runs between; four front types (wide window,
double door, kiosk, cafe), neighbours always differ; names in upper case (BRIEF 229). Arcade per lap: lap 1
square piers, lap 2 awnings and cafes, lap 3 a colonnade, lap 4 pergolas. **Lap 5** has no shops (`laps["5"]`
kinds []): villa gates with lamps, planted forecourts and pergola runs that narrow the 9.5 m walk, benches and
lookout niches; its ledges are private.

## 6. Walking (decision 8)

### 6.1 Colliders (`regions/nav.gd`, at start)
- One StaticBody3D per piece (layer 1, `collisions.gd:12`) with one ConcavePolygonShape3D: floors, ramps (shared
  corners, BRIEF 125) and every barrier as a closed 0.3 m prism (rail, planter, parapet 1.3 m; wall 4 m behind every
  walk, since the walker on nav ignores visible geometry, `collisions.gd:152-159`; glass 4 m, open at doors). About
  100 nodes instead of thousands, which also keeps `cam_collide.gd`'s one-second tree walk (`:62-73`) short. M1's
  nav stub measures this against server-only bodies (`PhysicsServer3D.body_create`, no nodes) at the verify's real
  counts; M3 uses the faster. Lift doors stay closed (decision 10).

### 6.2 Barriers from the walkable edges
`plan_game.py` walks the boundary of the walk floors (flat rects and ramps) per height. Each segment is a junction
(no edge), a planter (blocker on its inner face), a wall, glass or a door, or a rail (`draw: true`). Kits draw rails
only from this list, nav blocks only from it, the shell's barrier boxes come from it: visible barrier and collider
agree, corners join, junctions stay open (AGENTS.md railings).

### 6.3 Cameras and access
- The play camera sweeps a 0.30 m sphere on mask 8 (+4 walking, `speeder/camera.gd:233-248`); the legacy camera
  queries 1<<20 (`cam_collide.gd:14`). The `surfaces` vault holds the play camera inside (`backface_collision`);
  the clear low bays get camera shells, 0.4 m boxes on layer `8 | (1 << 20)`, gaps at doors.
- Arcades 5.5 m; corner flights 24 degrees (BRIEF 139); band and well flights are shell solids (2.2 item 11).
  Public ledges give 1.75 m clear (3.25 m minus the 1.5 m planter, DATA); facing out the boom needs 5.8 m (BRIEF
  138) and pulls in: judged in the play-rig frames.
- Private ledges (`game.private_ledges`): a solid parapet at every band landing and junction, no doors, planted
  terraces, not walk floors. Residents' cores: one locked dark door per home group at most.

### 6.4 Walk and camera proof
`gardens/tools/routes.py` writes `gardens/walk/<name>.txt` ("x d" world pairs from `site.world_centre`) and parses
the logs of `python C:/code/darkdeco/screenshots/_tools/godot_slot.py --wait 1500 -- python
openworld/tools/walk_check.py --route gardens/walk/r1.txt --at X,Y,Z,YAW --timeout 900`, on the worktree's existing
local install (no shared edit: the site offset places any preset).
- **Routes** ("WALK PASS"): r1 S4 into hall A and up its well to the back-hall ceiling (the next street after
  MODEL-3); r2 band_S2 S0 to S12, onto a gallery and back (after MODEL-1); r3 ring, corner 0, S0, corner 1; r4 (M4)
  hall B's well.
- **Barrier routes**: the last waypoint 3 m beyond an edge of each kind (planter, rail, parapet, glass, band landing
  end, bridge side, private parapet). Pass = the run ends "WALK FAIL stuck: no progress toward waypoint N" there
  (`openworld/walk/selftest.gd:157`) and every waypoint line's y (`selftest.gd:213`) stays within 0.2 m of the
  floor. One `--fall-test` only over the S0 edge above the ring (64 m; `FALL_LIMIT` 15, `openworld/walk/rig.gd:18`).
- **Play-rig check** `gardens/tools/play_check.gd`, a SceneTree script after `openworld/speeder/yard_check.gd`: the
  walker under `speeder/camera.gd` on a gallery facing out, under an arcade, on a band up and down, at a clear bay
  in hall A, pitch -0.35, 0, +0.45; frames plus camera distance. walk_check always runs the legacy rig and camera
  (`openworld/actors/speeder.gd:6-21`), so only this proves the owner's view. Its run form is open decision 12.1.

## 7. Budgets (each row matches one log line; gate = row plus a 20 % margin already inside the number)
| item | budget | log line, measurement |
|---|---|---|
| plan load | 50 ms | `[gardens] plan mid loaded in N ms` |
| shell, including tone | 150 ms | `[world] built region shell` (stand-alone) and the region timing in `[buildings] gardens built` |
| nav | 50 ms | the nav region timing |
| actor setup | 20 ms | inside `[buildings] gardens built`: total minus regions |
| collision copy | 50 ms | `[speeder collision] ... ms` with minus without `--gardens=0` (`openworld/lots/handbuilt.gd:14`) |
| start total | 320 ms (400 less 20 %) | the sum; open world without `--pose` (BRIEF 182) |
| detail vertices resident | 2.0 M | the 5 s stats line; about 1.5 M derived (below) |
| detail video memory | 160 MB | the stats line's MB; once cross-checked by the engine total with minus without `--gardens-detail=0` |
| plant instances | 120,000 built, 30,000 in range | stats line; lab density projects 520,000 (check_plants.md:36) |
| draw calls, Gardens | 500 provisional, set at M2 | engine total with minus without `--gardens-detail=0`, same pose; derived: 25 light units x 2 + about 40 mid pieces x 6 + 12 near x 10 = about 410 before the depth prepass |
| primitives per frame, Gardens | 2.0 M provisional, set at M2 | `RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME` with minus without `--gardens-detail=0`; 30,000 x 53 triangles (check_plants.md:7) = 1.6 M plants alone; MSAA 8x (`project.godot:26`) |
| worker, one FULL piece | 40 ms | per-job line |
| actor main-thread time per frame | 4 ms | stats line max; hidden-desktop frame times (5-36 ms, do_defer.md:91) are not a measure |
| lit windows share | near the casino's 2.71 % and 1.27 % (BRIEF 190) | `lit_share.py` with hall, shop and wash light hidden |
| overall warm light | about the reference's 12 % (`gardens/tools/lit_share.py:17`) | `measure.py` against `reference_user.png` |
Detail vertices: streets 5.51 km of level street (strips `level_length`) x about 115 per m = 0.63 M; public
ledges about 40 km x 8 per m = 0.32 M; halls 3 x about 40,000 = 0.12 M (check_glass.md); foot, summit, towers
about 0.2 M (UNVERIFIED). About 1.3-1.5 M.

## 8. Milestones
Every milestone ends with frames posted (`python gardens/concepts/post.py IMAGE NAME "one honest sentence"`) and the
timings of its log lines. MODEL-1..4 run beside M1-M2 with the model owner and feed M3.

| | builds | roles | gate | frames |
|---|---|---|---|---|
| **M1** the real shell | `plan.gd`; `plan_game.py` (pieces, light units, soffits, barriers, private ledges, counts, verify); `regions/shell.gd`; a nav stub measuring both collider forms; `scene.gd`; massing deleted; `views.py` from the JSON (front, hero, place, place_alt, corner_sw, foot_up, top, street_s4) | DATA, DATA-PY, SHELL, NAV, TOOLS | export `--verify` OK x 3 and every plan_game line. `views.py --name m1 --only front,hero,place,corner_sw,foot_up,top,street_s4 --inside-check --verbose`: 0 magenta (hall skies close the halls); plan, shell, nav rows of section 7; 0 errors and warnings. Front view also with `--extra=--gardens-preset=compact` and `=broad` | game_shell_01 (front, beside `_work/spiral2_front_mid.png`); _02 (three presets); _03 (street_s4: the hall fronts and the sign from the street) |
| **M2** one finished piece | `detail/jobs.gd`, `actors/detail.gd`, `detail/pieces.gd`; kits street, ledge, patterns, flight (corner), prim, light; flora split and shrink; `kit/hall.gd` front; `actors/figures.gd`. Pieces: the S lap-2 runs on S4 west of hall A (a 54-245, ledges m14-m19 reached by band_S2 and band_S3) and HALL_A | ACTOR, COMPOSER, STREET, LEDGE, STAIRS, FLORA, LIGHT, HALL, FIGURES | `render.py ... --scene gardens --verbose --extra=--gardens-pieces=<ids>`: worker ≤ 40 ms per piece, actor frame ≤ 4 ms, 0 errors; `views.py --name m2 --only place,place_alt,street_s4 --inside-check` taken after "all requested pieces attached": 0 magenta; draw calls and primitives measured as differences (sets the two rows); both lit-share measures | game_piece_01 (place); _02 (walker's eye on S4 with figures); _03 (hall A front from the street). Says that band flights wait for MODEL-1 if they do |
| **M3** walking | walk lists with verify; `regions/nav.gd` full; camera shells; rails; `tools/routes.py`; `tools/play_check.gd`; furniture blockers. Needs MODEL-1 to -3 | DATA-PY, NAV, TOOLS, STREET, LEDGE, SHELL | verify reach line: 0 unreached public floors. `--extra=--nav-show` place view: cyan on every drawn barrier. WALK PASS r1-r3; every barrier route passes; the S0 fall test passes. Open world without `--pose`: start rows of section 7 | game_walk_01 to _03 from the play-rig check (gallery, band, hall); walk_check shots only as proof sheets |
| **M4** halls and summit | `kit/hall.gd` inside and railway; `kit/crown.gd` | HALL, CROWN, FLORA | views hall_a_street, hall_a_inside, hall_b_above, summit, front with `--extra=--gardens-railway=0` and `=1`; inside check 0; WALK PASS r4 | game_halls_01 (front); _02 (inside: palms against the glow, the painted sky); _03 (railway off and on) |
| **M5** the whole mountain | every piece kind, the four compositions, budgets and freeing, the stats line | COMPOSER, LEDGE, STREET, FOOT, TOWERS, ACTOR | every row of section 7, stand-alone and open world; primitives from a street, a gallery and the city; `measure.py --profile hero`; tone pair 0.7 and 1.0 from the E\|F canyon mouth, worker times at both | game_whole_01 (front), _02 (hero), _03 (north and west), _04 (open world from the city) |
| **M6** site choice | lift slots against `lifts`; three site frames (`tools/site_frames.py`, lot labels off); the lab retired (`gardens/lab/`, `chunks.gd`, `terrace.gd`, `glasshall.gd`; the two lab lines in `scripts/main.gd` are a shared edit named in the PR) | TOOLS | site frames posted | site sheet |

## 9. Who writes what
| role | files (only these) |
|---|---|
| MODEL (the model owner, via the manager) | `gardens/concepts/spiral2_model.py`: MODEL-1 to MODEL-4 (1.3), then a re-export |
| DATA | `gardens/plan.gd` |
| DATA-PY | `gardens/tools/plan_game.py`, plus its one call in `export_plan.py` (agreed with the exporter) |
| SHELL | `gardens/regions/shell.gd`, `gardens/scene.gd` |
| NAV | `gardens/regions/nav.gd` |
| ACTOR | `gardens/actors/detail.gd`, `gardens/detail/jobs.gd` |
| COMPOSER | `gardens/detail/pieces.gd`: `static func steps(piece, pass_, ctx) -> Array[Callable]`, the only caller of the kits |
| STREET / LEDGE / STAIRS | `gardens/kit/street.gd` / `kit/ledge.gd`, `kit/patterns.gd` / `kit/flight.gd`, `kit/prim.gd` |
| FLORA / LIGHT / HALL | `gardens/flora.gd`, `gardens/shaders/flora*.gdshader` / `kit/light.gd` / `kit/hall.gd` |
| CROWN, FOOT, TOWERS | `gardens/kit/crown.gd`, `kit/foot.gd`, `kit/towers.gd` |
| FIGURES | `gardens/actors/figures.gd` |
| TOOLS | `gardens/tools/views.py`, `routes.py`, `play_check.gd`, `site_frames.py`, `gardens/walk/*.txt` |
Kits take `(b, ctx, item)`, append to the `ctx` lists and never touch nodes. `kit.gd`, `terrace.gd`, `glasshall.gd`,
`chunks.gd` stay frozen for the lab. Shared interfaces (Plan accessors, Job and Ctx fields) change only through
DATA and ACTOR.

## 10. The open world
- **Now** nothing shared is edited. The worktree's uncommitted install (`openworld/plan.gd:83-86`: centre (150,
  795), 570 m square) stays; the site offset puts mid's centre at d 812, and its foot reaches past the cleared
  square east, west and north (warning line); the S-face routes do not.
- **After the owner picks the site** (BRIEF 8): `openworld/plan.gd` GARDENS_CENTRE = `site.world_centre`,
  GARDENS_RECT from `footprint.plinth_foot` plus SIDE 30 (`:18`; not square), GARDENS_AT; the skip line in
  `openworld/gen/backdrop_outer.gd`; the entry with `"tone"` in `openworld/lots/handbuilt.gd`; the rows in AGENTS.md
  and `docs/SCENES.md`. The offset is then zero. check_site.md: the 30 m canyon is about 8 m at the ground; a rail
  on x 149.6 meets hall A (site A) or the south face (site B). Agree first with police-move, background-towers,
  high-society-street, citypass (halt, E|F canyon, FOOTBRIDGE_L4), level-link (lifts), the owner (FAR_KEEP_CLEAR).

## 11. Contradictions (measured fact against a decision)
**THE FIXER OF MODEL ROUND 4 AND EVERY MODEL BUILDER AFTER IT: read section 16 first. It holds the manager's
rulings on the form check of that round (10 December, 05:15) and overrules the checker's proposed cures where
they differ.**
1. **Decision 8 / model access.** 87 mid ledge runs (6.62 km) reach no band; band flights cannot land on ledges and
   do not fit the groove; the wells rise through solid cells (1.3). Until MODEL-1 to -3 those ledges are private.
2. **Decision 8 / ledge kinds.** N ledges (mid 2.25 m) and all compact ledges (2.35 m) are "planted cornice with
   balconies" (`spiral2_model.py:1357`), about 1 m behind the planter: private. Galleries leave 1.75 m against the
   boom's 5.8 m (BRIEF 138).
3. **Decision 1 / missing geometry.** Band flights, well shafts and cores have no plan geometry (README 87); making
   it in `plan_game.py` would break decision 1, so it waits for MODEL-1 and MODEL-3.
4. **Decision 2, 400 ms.** Derived shell 115-255 ms plus collision 45-74 ms before nav, parse and tone (2.3): the
   rows hold only at the low end. M1 measures; fallbacks in 2.3.
5. **Decision 9.** Platforms outside hall A's glass and FOOTBRIDGE_L4 depend on the viaduct but are not all marked
   (MODEL-4); until then railway off cuts the platforms at the glass and leaves FOOTBRIDGE_L4 out.
   (Ruling of 10 December in section 15.4: the galleries and the footbridge stay in both states once the next model is in.)
6. **Decision 12.** walk_check runs only the legacy rig and camera, without layer-8 copies
   (`openworld/actors/speeder.gd:6-21`): it cannot prove the owner's camera; the play-rig check needs a new run form.
7. **Decision 1, `layer_y()`.** A tuned layer gap (`building.gd:131-135`) makes `ok()` false and the Gardens vanish
   until a re-export; refused in version 1 rather than remapped.

## 12. Open decisions
1. **Manager:** approve the play-rig check's run form, `python C:/code/darkdeco/screenshots/_tools/godot_slot.py
   --wait 1500 -- python tools/hidden_run.py --timeout 900 -- GODOT --path . --script
   res://gardens/tools/play_check.gd -- --scene=openworld --no-hud --buildings-watch=0` (as the header of
   `openworld/speeder/yard_check.gd`). Without it, M3 shows only the legacy camera.
2. **Manager:** assign MODEL-1 to MODEL-4 to the model owner (the checker is in the model now), and accept private
   terraces for unreached ledges, N cornices and lap 5 until then (decision 8).
3. **Owner:** the railway default (`railway.default` is true; he never asked for it). Recommend off in his frames,
   with one on/off pair in M4.

## 13. Reviewed and decided
- R1-1 site offset: taken (0, 1.2, 10); M3 needs no shared edit.
- R1-2 recompile under running jobs: taken (3.3, drain on file change, waiting `_exit_tree`, resume after 3 s); key U noted.
- R1-3 draw calls: taken (LIGHT per face and lap, one MultiMesh per kind, row set by difference at M2).
- R1-4 fall tests: taken (barrier routes, one real fall test over 64 m, 6.4).
- R1-5 inside check: taken (twins at attach, shot after the "all attached" line; painted hall sky closes the vault).
- R1-6 GPU cost: taken (primitives row by difference, three poses in M5); GPU frame time stays unmeasurable on the hidden desktop.
- R1-7 start budget: taken (rows per log line, 20 % margin, collision by difference, tone once per job, tone pair in M5).
- R1-8 nav nodes: taken (one body and one concave shape per piece; both forms measured in M1).
- R1-9 statics in workers: taken (mtime only in `ok()`, `ctx.data`, fog calls forbidden, first job on first `_process`).
- R1-10 builder traps: taken (rule 0; `lit_window` restores `view_origin`; `glow` forbidden).
- R1-11 measures: taken (actor frame time, own MB, local-frame distance).
- R1-12 stale numbers: taken (02:11 numbers, verify prints counts, model cited by function).
- R1-13 barrier lag: taken (barrier boxes in the shell; FULL under 150 m before LIGHT; soffits counted by the verify).
- R1-14 recompile order: taken (no cross-file constants, rule 0).
- R2-1 bands: confirmed and taken as MODEL-1 (not plan_game).
- R2-2 unreached ledges: confirmed (87 runs, 6.62 km on mid); MODEL-2, reach check, private ledges, M2 moved west of hall A.
- R2-3 wells in solid: confirmed; MODEL-3, shafts in the shell, r1 and r4 shortened until then.
- R2-4 play camera: taken (play_check.gd; its run form is open decision 1).
- R2-5 barrier tests: taken with R1-4.
- R2-6 inside check of detail: taken with R1-5; detail meshes named `detail_*`.
- R2-7 camera in band and well flights: taken (flight slabs in `surfaces`, 2.2 item 11).
- R2-8 keep-out rule: taken (near-camera shrink, high crowns on ledges, nothing on the walk).
- R2-9 N face: taken (axis at band_N2, hanging-garden spine, two or three balcony groups).
- R2-10 periodic patterns: taken (run-length grammar, lit windows in 3-6 groups per lap, stacking check).
- R2-11 street lamps: taken (lamp halos in FULL mid, 900 m).
- R2-12 lap 5: taken (programme in 5.3; its ledges private).
- R2-13 ramp edges and planter tops: taken (sloped edges, planter-top samples excluded).
- R2-14 lit share: taken (two measures).
- R2-15 frames: taken (M1 street frame, figures from M2); M3 frames from the play rig.
- R2-16 smaller gaps: taken (cores as locked doors, rimmed fan); the install owner question is gone with R1-1.
- check_terrace.md and check_plants.md: folded in (concrete tone, blockers, ramp, pools, fern blades, far cards, vine yaw, halo cut, palette, frame time unmeasured).

## 14. Facts from the other sessions (10 December; nothing of theirs is on main yet)
- **Rail (city-pass session, branch `rail`, data only).** Deck top 262.4, rail top 262.65, the line on world x 149.6
  in the E|F canyon (the Gardens' axis is on x 150.0: move the centre if the stop is ever wanted). The train is 52 m
  long and its top is at y 267.95: keep everything of the Gardens above y 268 over the track. NORTH HILL is THEIR
  terminus inside the grid's north edge (platform d 400..458), not the stop in the Gardens: the Gardens' sign must
  not carry that name. The stop at the Gardens is their candidate entry `GARDENS_A`, off and "not agreed"; neither
  side counts on it. The railway stays off by default here (the manager's decision until the owner says otherwise).
- **Lift (city-pass session, branch `level-link`, head 01d4928).** One slot on one face. Per stop: y, name, stand,
  look, zone (default 2.0 m), and optionally arrive (where the walk-out ends, further out than stand), apron, next.
  The lift closes every stop's mouth to walking itself; the building's nav must give every stop a floor out to
  stand and arrive and leave no hole beside the slot's cheeks. The ride camera stands outside the face (38 m at the
  plaza's top stop), so the face needs that much free air in front of the slot, and `clear_from` (default 1.2 m)
  must lie beyond the stop's own floor edge and railing. The call zones of two lifts must not overlap. The far mark
  is a thin lit line (0.45 m) up each cheek of the slot; a door word, if any, is LIFT at 1.2 m. The Gardens keep
  their lifts as plan data until that branch is on main; `lift.gd` is never copied.

## 15. The manager's rulings on the M1 check (10 December, 03:55; they overrule sections 2.3, 3.4, 7 and 11.5 where they differ)
1. **Tone in the open world: the Gardens tone their own colours.** Measured: `[buildings] gardens built in 322 ms`
   with the shell region at 206 ms, of which about 80 ms is `building.gd`'s per-vertex tone loop. So:
   - `gardens/plan.gd` gets `const OPEN_WORLD_TONE := 0.70`, `static func tone() -> float` (the argument
     `--gardens-shade=K` if given; else 1.0 stand-alone; else `OPEN_WORLD_TONE` when the scene is hosted by the open
     world, the same test `site_offset()` uses) and `static func toned(c: Color, k: float) -> Color`, a copy of
     `openworld/lots/buildings/building.gd` `_tone` for one colour (its four constants copied by value, the source
     named in a comment).
   - The shell tones each of its colour constants ONCE with `Plan.toned(c, Plan.tone())` before it builds (the
     hall_sky ramp too), never per vertex.
   - The Gardens entry in `openworld/lots/handbuilt.gd` gets `"tone": 1.0`, which makes `building.gd` skip its
     loop. This one key in the line that is already this branch's local test install is the ONLY edit outside
     `gardens/` that M1's fixer may make.
   - The detail actor and every kit take their tone from `Plan.tone()`, not from `world.get("tone")` (which is 1.0
     from now on). `jobs.tone()` stays the per-job palette step, with `Plan.tone()` as its factor.
   - `--gardens-tone=K` belongs to `building.gd` and starts its loop again: never use it. The tone pair of M5 is
     made with `--gardens-shade=0.7` and `--gardens-shade=1.0`.
   - The gate gains the open-world rows: the shell region inside `[buildings] gardens built` (150 ms), that line's
     total (320 ms), and the collision copy by difference.
2. **Plan load (48-67 ms against 50): not M1's fixer.** The stair halls of the next model add half again as many
   cells, so leaner JSON is not enough. The integration round moves the large number tables (cells, barrier boxes,
   and the new stair pieces) into a binary file beside the JSON (`plan_PRESET.bin`, little-endian float32 rows, a
   header in the JSON naming each table's row width, row count, byte offset and field order); `plan.gd` hands them
   out as packed arrays with small accessors, and the shell and nav read rows, not Dictionaries. Until then the row
   is a known FAIL.
3. **Nav on broad (52 ms against 50): M1's fixer cuts the triangle work** (barrier prisms without bottoms, merged
   collinear boxes) and measures with the railway on and off. The concave form stays the default; the server form
   is not proven in the open world.
4. **Hall A without the railway.** The data's note stands: the two side galleries and the cross gallery at 263.5
   and their stair are the palm house's own, in both states. Railway items are only the track, the viaduct and its
   piers, the portal frame, the buffers, the train and the platform edges. FOOTBRIDGE_L4 stands in both states on
   its own piers. All of this comes with the next model, which lists the railway's pieces explicitly; then
   `plan_game.py`'s geometric rule (`_railway_paths`) goes. **M1's fixer changes nothing here:** today's shell
   without the galleries and without the footbridge is a known gap until the model swap.
5. **Shared floors in nav** (a rect that no owner's face matches gets no floor): fix it now, with the coverage
   check in `plan_game.py`, as the checker proposes. The same for the four missing check kinds, the five parapets
   inside street planters, the typed-in numbers and the stand-in constants.

## 16. The manager's rulings on the form check of model round 4 (10 December, 05:15)
These bind the fixer of model round 4 (the copy `gardens/concepts/next/spiral2_model.py`) and the builders of
model round 5. Where a checker proposed another cure, this section wins. Say in your report what you did per item.

1. **Ledges over the corner flight notches (44 per preset, 28 of them public): cure now**, as the checker says:
   clip every ledge rect and its planter at the notch, flag again, rebuild the public runs and the walk graph,
   and assert that every sample point of a ledge rect lies on the ledge's level within 0.05 m.
2. **Hall closure at the haunches (wedges of air up to 0.56 m from the back wall to the glass): cure now.** A hall
   is closed to the outside everywhere except its doors and, with the railway on, the portal. Extend the haunch
   check to sample outside the arch line along the whole depth.
3. **The crown's hidden door and steps: do NOT cure it in the fix of round 4.** No higher podium, no moved block.
   Round 5 moves the guild hall to the south edge of the summit and brings an axis stair up to its door, which is
   the reference picture's own answer (the stair ends at the temple's lit door). The fixer leaves the crown as it
   stands and lists the defect as left for round 5.
4. **The footbridge at L4: one arch bridge, no pier at all.** FB_PIER_3 (445 m tall, standing on nothing) goes, and
   so do the piers that stand on the lower ledges and the plinth on the axis: round 5 builds a great stair up the
   axis from the market ring to the lowest palm house, and nothing may stand in front of it. The deck springs from
   the mountain's own face just below the lowest palm house's street and from the city's edge on ONE segmental
   arch (a rise of about a quarter of the span, a rib as wide as the deck, a solid parapet on both sides). Assert:
   every footbridge solid touches the mountain's face or the city abutment, and none stands on a ledge, the
   plinth, the ring or in the gap. The deck keeps its level, its width and its landing on the street.
5. **The railway's defects (thin canyon piers 451 m tall; piers on the lowest palm house's floor): the railway is
   off, and the line in the city belongs to the rail builders of another session.** Cure only this, cheaply: with
   the railway on, no pier stands on the lowest palm house's floor within 6 m behind a door or on a door's axis,
   and the hall's floor joins the viaduct's no-pier test. Leave the canyon piers as they are and say so.
6. **"Every public run is reached" must be able to fail:** assert that the cut-off runs equal an explicit list
   per preset (today empty, on broad one run), and fail on any other.
7. **Not the model fixer's work:** `gardens/tools/plan_game.py` does not read the new tables yet; a game builder
   is doing that now (the exporter's exit code 1 from its hook is expected until then). The compact preset's long
   street run on foot is noted and left (compact is not the default). The letters of the sign are drawn as real
   letterforms by the painters and by the game; the model's blocks stay.
8. **Order of work for the fixer:** what stops a walker or opens the mass first (items 1 and 2 and whatever the
   walking check finds), then item 4, then 6, then 5. Validate all three presets with the railway off, and mid and
   broad with it on; export again into the round's own folder.

## 17. Notes for the shell and collider builders from milestone 2's kits (10 December, 05:20)
The builders of the detail kits measured these on the mid preset; they bind whoever next edits `regions/shell.gd`
and `regions/nav.gd`.

1. **Every walk ramp lies on `prim.step_walk()`**, the stair line moved half a tread down the flight, for corner
   flights as well as for the stair halls and wells of the new model. The stairs kit puts each tread's inner corner
   on the stair line, so with the ramp on that line the tread noses stand one rise (0.147 m on S4) above the
   walker's feet. Landings keep their level; the stairs kit paves them flush.
2. **A thin line of inside faces shows along the top edge of a corner block's cut wall** seen from the flight's
   foot (magenta in `screenshots/gardens/_work/game/m2/stairs/r2_foot_up.png`, upper middle, along the wall's
   sloping edge). Find the open seam between the cut wall and the tier above it and close it.
3. **The planter's soil top is near-black and reads as a black ribbon between the plant clumps from 60 m**
   (`m2/stairs/r2_near34.png`). Draw every planter's soil top in a dark moss green close to the plant kit's
   darkest leaf colour (`flora.gd` G_DARK and G_LOW), toned like the rest, so that a gap between two clumps
   reads as ground cover and not as a hole.
4. **The walk floor of a public ledge is near-black** (the shell's DEEP colour) and reads as a black strip from
   the walker's eye (`m2/ledge/r7_ledge_eye.png`). Public ledge walks, stair landings and hall forecourts take
   the same floor tone as the streets. Private ledges and every top face nobody walks on stay as they are (from
   afar a top face must not light up as a band).

## 18. A known fault of the walking camera, not ours to work round (from the city-pass session, 10 December, 05:35)
- **Low rails collapse the walking camera everywhere in the open world.** `speeder/camera.gd` sweeps a 0.30 m
  sphere from the detective's focus (about 1.05 m over the floor) to the camera on the flight layer (layer 8, the
  trimesh copies of every region's "surfaces" mesh). A rail or parapet top at about 1.1 m is inside the sphere at
  once when he stands at it with the camera on its far side, so the 5.5 m boom drops to 0.2 to 0.8 m.
- A repair is being tried on that session's own branch (`walk-camera`): the sweep starts about 0.5 m higher while
  walking. It is not on main and not in this worktree.
- **Do not work round it in the Gardens.** Never draw a rail, a parapet or a planter into a buffer without a flight
  copy (the speeder would then fly through it), never lower or thin a barrier for the camera's sake, never move
  the walk away from an edge for it.
- The Gardens' barrier tops today: street planter lips about 1.15 m, ledge planters about 1.2 m, parapets 1.3 m
  above the walk (`game.barriers`). The manager has told that session these numbers; if their check settles on a
  tallest top that the repaired sweep clears, the parapets follow it through `plan_game.py`, in one place.
- Whoever judges a walker's-eye frame or a play-rig frame taken at a parapet: a camera pulled in close there is
  this known fault. Name it once in your report and judge the place from a pose two metres off the edge.

## 19. The lift module, state of 10 December 05:50 (from the city-pass session; place no stop yet)
- Branch `level-link` at 3b8a700 (`openworld/lift/lift.gd`, its header documents the spec): rides, calls, a reset
  and a rebuild mid-ride work; the camera stays outside the shaft for the whole ride. One more round is running;
  its final commit and port notes will be sent. Until then the Gardens place NO lift stop; the lift slots stay
  dark closed doors (decision 10).
- How a lift is found, their ruling until the owner says otherwise: by its LIT DOORWAY at each stop and the lit cab
  travelling in a dark slot. The thin lit shaft lines (spec "edge") are off unless a spec asks, and are only for a
  lift that stands alone on a plain face and must be found from across a canyon. A front that already carries
  rich light, as every Gardens front does, gets none. "rail" and "edge" are never both set.
- For every Gardens stop: in front of a door with a deep railed floor (a street, a forecourt, a gallery), the
  spec's camera "clear_from" must lie past that floor's edge and its railing, or the ride shot collapses onto the
  cab. New optional spec keys are coming (a per-stop answer for a floor that reaches out past the ride camera, a
  flight-layer box over the slot's mouth, a ride-start cut to the door-facing yaw).

## 20. The detail actor's default and the plain hall fronts (the manager, 10 December 06:35)
- **For every builder and checker who is NOT working on the detail kits** (the shell, the colliders, the data
  tools, the model, the walking checks): pass `--gardens-detail=0 --no-figures` on every render of yours
  (`views.py --extra=--gardens-detail=0 --extra=--no-figures`). Between about 06:00 and the end of milestone 2's
  fix round the detail actor is ON by default (the composer flipped it; I have ruled that it goes back to off
  until milestone 5). With it on, a plain render builds 73 detail pieces (5 million triangles, 5 seconds), no
  longer matches milestone 1's reference frames (`views/m1b_*.png`), and on a `--gardens-data=` folder of the
  new model the kits meet tables they do not read yet. A frame that differs from an M1 reference, or an error
  from `gardens/kit/` or `gardens/detail/`, is first of all a sign that this switch was forgotten.
- **For the shell builder:** the plain front of a palm house (the warm quads above the hub line and on the
  vault, section 2) is the undressed form. From a city roof three bare fronts read as "a setting sun glued
  on" (the owner's-eye review of milestone 2). Tone the plain front and vault to about 0.7 of their present
  brightness. The dressed front (the hall kit's panes, 0.05 m in front of the shell's glass) covers it, so
  nothing else changes. Draw no steel in the shell.

## 21. Model round 4 is closed; what its last export holds, and what round 5 will change (the manager, 10 December 07:10)
For every game builder who reads the new model's data (`C:/code/darkdeco/screenshots/gardens/_work/next/data/`).
1. **The export of 06:42 to 06:52 is round 4's last** (model sha256 `70072beb...`, written into `game.about`; packs
   and `.bin` files made with it). Earlier exports in that folder (05:56, 06:21) differed: if you read counts before
   06:52, read them again. Mid now: 75 pieces, 3566 barrier boxes, 6185 walk floors, 14379 walk edges, 1084 walk
   links, 592 ledges (363 public runs, all reached on foot), 728 rail pieces, 330 closing parapets, 4 court bridges.
   Broad: 85 pieces, 4046 barrier boxes, 7253 walk floors, 16832 walk edges, 1242 walk links, 660 ledges (426 public
   runs), 815 rail pieces, 355 closing parapets, 6 court bridges.
2. **What changed in the last hours of round 4** (the fix's report:
   `C:/code/darkdeco/screenshots/gardens/_work/c4_results/fix_model-round.md`): closing parapets (`band_parapets`,
   new key `kind`: "end parapet" or "corner block") stand OUTSIDE the end of a private run; new top-level tables
   `rail_pieces`, `public_runs`, `cut_off_runs` (empty); `walk_graph` has `closed`, `passages`, `note`; ledges are cut
   at the corner flight blocks; the tower galleries and the lift doors moved to the bridge side and the tower bridges
   are 7 m shorter (broad's towers are 16 m wide); the footbridge's pier that stood on nothing is gone; the crown's
   door is 12 x 22 m (sill 573.4, roof 625); the sign's THE stands beside GARDENS (`arrangement`).
3. **Known and open in this data** (cured in round 5, do not work round them in game code): five points on palm-well
   landings on mid (hall B's landings at y 322 and 346, hall C's at 480) may have a drop of 6 to 8.5 m with no
   barrier record (unverified); a walk test that falls there has found the model's defect. The stub ledges kept
   open as passages (`walk_graph.passages`) still say `public: false`; treat a passage as public.
4. **Round 5 is running** (pure Python on the model copy; its export goes into `_work/next/data5/`, expected about
   noon). It changes the city face and the summit: a great stair up the axis from the market ring to the lowest palm
   house's street (y 244), built from the same piece kinds as the stair bands (flights, landings, spines, lintels,
   rail pieces: no new table); the footbridge at L4 moves off the axis or becomes a pair; the city face's other
   bands are placed again (their ids and counts will change); the guild hall moves to the summit's south edge with
   a porch and an upper stair from the street above the top palm house (y 480); new data-only tables `lit_bays`
   (tall lit slots beside each hall, the two stairs as lit strips), `halls[].fan` (the one sunburst every drawer
   uses) and the painters' cameras. So: **no piece id, band id, ledge id or count in code or in a test**; read every
   position from the data. The game chain is run again on `data5` when it lands.
5. **Defects in this data found by the collider builder at 07:20** (its report:
   `C:/code/darkdeco/screenshots/gardens/_work/game/integ_results/nav_new-model.md`; `regions/nav.gd` works round
   the first two by cutting the openings itself, which stays until the data is right):
   - the walk floors `HALL_B#0` and `HALL_C#0` cover the shafts of the palm wells that rise into them (at y 316 and
     412; the slab would roof the top well flights, 2.0 m of head room at `well_pieces:103`);
   - `SUMMIT_S#1` covers the trench of the last corner flight at y 568 (0 to 2.45 m of head room on `CORNER_20#f7`
     and `f8`), and the `SUMMIT_S` rects cover the summit garden's basins and beds;
   - the walk-edge slivers of the well rail at the top of the last well flight carry the wrong normal (mid
     `walk_edges` rows 3333 and 3423, broad 3849 and 3939).
   **Who cures what:** the fixer of the integration round makes `gardens/tools/plan_game.py` subtract every opening
   the model names (`wells[].rect` at the well's top level, `crown.trench.rect`, the summit solids) from the walk
   floors it writes and gives the well-rail slivers the right normal, with a check that fails when a walk floor
   covers a stair piece with less than 2.6 m of head room; model round 5 rebuilds the summit anyway and lists the
   openings of its hall and summit floors explicitly. Until both are in, nav's own cuts stay.
6. **For every walk test:** the colliders of stair bands, wells, ledges and rock walls are built late, piece by
   piece, nearest the camera first; they are complete about one second after the start (mid: 181 bodies in 47
   frames, broad: 214 in 55). A test that puts the walker straight onto the Gardens waits for the log line
   `[gardens] nav: complete` before it moves or drops the walker.

