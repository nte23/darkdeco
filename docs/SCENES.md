# Scenes

The game has several scenes that share one framework (camera, look, builder, actors).
`scripts/main.gd` keeps the registry:

| name | config | what |
|---|---|---|
| `city` | `scripts/scenes/city.gd` | the concept-art vignette (walkways, viaduct, shop) |
| `rooftops` | `rooftops/scene.gd` | the snowy high levels: rooftops, a skywalk, a super-red sky |
| `undercity` | `undercity/scene.gd` | the snowy street at the canyon bottom: black foundations, mist, a thin sun shaft, a kiosk (key 3) |
| `interior` | `interior/scene.gd` | first time inside: a Hopper-style room seen through a doorway, the murder scene (key 4) |
| `casino` | `casino/scene.gd` | the grand casino hall with the poker table; its own long lens and a rail camera that travels with the walker (key 5; notes: `casino/DESIGN.md`) |
| `charsheet` | `charsheet/scene.gd` | dev only (menu, no key): the figure's character sheet (a turnaround row on a studio wall), rendered with `python charsheet/sheet.py OUT.png` |
| `openworld` | `openworld/scene.gd` | the open-world skeleton (key 7): a procedurally generated, to-scale city of 8 x 6 lots: ONE tall stack of 8 walkable layers (L1..L8, about 80 m apart, uneven) carried by different towers at different heights, bridges where neighbours share a layer, stair doors (a one-storey stair to a lit doorway; the way up is inside) and elevator shafts; the towers run 450 m down into a deep cloud bank, a thin veil above the top. It starts at the city vignette's location (the hand-built lots D4 / E4: the city vignette's camera, looking north up the D|E canyon, `openworld/plan.gd` START_*, user decision 2026-12-01; the generated spawn bridge C3-C4 stays but is no longer the start). Flown with `openworld/fly_cam.gd` (style lens by default, mouse up/down shifts the lens; keys in the HUD: T / B top / lowest layer, PgUp / PgDn one layer, G ground, H home (the start pose), V free lens, L names, K decoration buildings, arrows tune, R reset, U rebuild the installed buildings). Whole buildings from their own scenes stand in their lots (`openworld/lots/handbuilt.gd` BUILDINGS: the casino tower of `tower` in D3, THE COURIER of `press` in F3; `--casino=0` / `--press=0` leave a lot empty, `--<name>-tone=k` their dark-colour tone) and follow their files live: about a second after a building's scripts were saved, they are recompiled and that building is rebuilt in place (HUD line "buildings: ..."; a file that does not compile keeps the old building; `--buildings-watch=0|1`). The plan is `openworld/plan.gd`, the generator `openworld/gen/`. Tune from the command line with `--ow-layer_gap=`, `--ow-depth=`, `--ow-veil_up=`, `--ow-seed=`, `--ow-decor=`, `--ow-bank_density=`, `--ow-bank_half=`, `--ow-bank_soft=`, `--ow-base_density=`, `--ow-cloud_cover=` (and the other `cloud_*`); game args `--pose=x,y,z,yaw,pitch`, `--free`, `--fly-selftest`. Check: `python openworld/tools/views.py` |
| `tower` | `tower/scene.gd` | WIP (menu, no key): one building, the casino tower, complete from the crown down to the ground at the open world's scale, alone under its own red sky, with NO fog on the geometry (`tower/look_params.gd`, `tower/haze.gd`); `--tw-fog=1` or key F previews the open world's city haze. Plan: `tower/plan.gd`; bands `tower/regions/shaft.gd`, `dock.gd`, `portal.gd`, `crown.gd`. Flown with `tower/fly_cam.gd` (the open world's fly camera, home pose south of the front face, H). Check: `python tower/tools/views.py` (`--inside-check`, `--only`, `--post`) |
| `press` | `press/scene.gd` | WIP (menu, no key): one building, the newspaper house THE COURIER, from the radio mast down to the ground at the open world's scale, under the tower scene's red sky with NO fog on the geometry (reuses `tower/look_params.gd`, `tower/haze.gd`, `tower/regions/env.gd`). Plan: `press/plan.gd`; parts `press/regions/hall.gd`, `body.gd`, `front.gd`, `top.gd`. Flown with `press/fly_cam.gd` (home pose south of the entrance, H). Check: `python press/tools/views.py` (`--inside-check`, `--only`, `--post`) |
| `blank` | `blank/scene.gd` | template (menu, no key; `--scene=blank`): ONE EMPTY BUILDING at the open world's scale (foot, three body tiers, setback block, cap, mast; the stone gradient and light corner edges, no windows, lights or signs), under the tower scene's red sky with NO fog (reuses `tower/regions/env.gd`, `tower/fly_cam.gd`). Copy the folder to start a new building: `docs/BUILDING_GUIDE.md`. Plan: `blank/plan.gd`; one region `blank/regions/massing.gd`. Check: `python blank/tools/views.py` (`--inside-check`, `--only`, `--post`), `python blank/tools/lit_share.py` |
| `vale` | `vale/scene.gd` | Vale House, a private Jazz Age tower. Study the street, archive, gallery, two inhabited terraces and arched penthouse at city scale. Press 1 in game, use F6 in `vale/vale_house.tscn` or launch with `--scene=vale`. H full building, Z lower half, X arrival, J reception, C penthouse. |
| `backdrop` | `backdrop/scene.gd` | (menu, no key) five plain background buildings in a row (works, slab, octagon, twin, ziggurat), each buildable alone round x 0, d 0 for later placement in open-world lots; free fly |
| `station` | `station/scene.gd` | WIP (menu, no key): one building, the department store MERIDIAN with the train station STATION WEST at its foot; free fly. Installed in open-world lot F4, facing THE COURIER across the main canyon, with a plaza and a street bridge to the Courier's doorstep |
| `station_hall` | `station_hall/scene.gd` | WIP (menu, no key): inside STATION WEST, walkable, with its own rail camera (notes: `station_hall/DESIGN.md`) |
| `powerplant` | `powerplant/scene.gd` | WIP (menu, no key): the power plant, a megastructure on the city's outskirts; free fly |
| `cornertest` | `cornertest/scene.gd` | a test for an open world without scene switches (key 6): the city vignette rebuilt as closed 3D solids on a shared plan (`cornertest/plan.gd`), with a camera that travels and turns with the walker up the junction stairs and into a new street behind the right building. F3 is a free camera. Checks: `cornertest/tools/orbit.py` (closed solids from all round), `rail_holes.py`, `match.py`, `sheet.py` |

> **Never start Godot yourself.** The user is often playing fullscreen on this machine, and any
> visible Godot window takes focus and kicks them out. Run the game only through
> `python tools/shot.py ...` and `python tools/holes.py ...`. They render on a hidden Windows
> desktop (tools/hidden_run.py), so nothing appears on screen. Do not call the Godot exe
> directly (no `--headless`, `--quit-after`, `--editor` or check runs), and never pass `--visible`.

## Scene config (a script of constants)
| constant | meaning |
|---|---|
| `TITLE` | display name |
| `REGION_DIR`, `REGIONS`, `OPTIONAL_REGIONS` | static world: `REGION_DIR/<name>.gd`, each `func build(b)` with a DecoBuilder `b` (scripts/builder.gd), built in order |
| `LOOK` | path of a script with `FOG`, `POST`, `BACKGROUND` (format: `scripts/look_params.gd`). Sets the fog globals, the post filter and the background, and the builder's fog math (`Builder.fog_params`) so `unfog()` / `fogged()` use this scene's fog |
| `ACTOR_DIR`, `ACTORS` | actor modules `ACTOR_DIR/<name>.gd` with `func setup(world, opts)` |
| `CONCEPT` | image for the F1/F2 compare overlay, `""` = none |
| `PLAYER_HOME`, `FOLLOW_GAIN`, `PARALLAX`, `DRIFT_MIN`, `DRIFT_MAX` | camera rig: the camera never rotates; it slides by an offset that follows the walker (`FOLLOW_GAIN` × walker displacement from `PLAYER_HOME`) plus mouse parallax (`PARALLAX` m max), clamped to `DRIFT_MIN..DRIFT_MAX`. That whole offset box must render without holes |
| `CAMERA_RIG` | optional: path of the scene's own camera rig script (a Node with `setup(look, cfg, opts)`), used instead of `scripts/camera_rig.gd`. Only the casino has one (`casino/camera_rail.gd`) |
| `PORTALS` | `[{"center": Vector3, "size": Vector3, "to": "city", "spawn": "from_rooftops"}]`: walking the player into the box loads scene `to` |
| `SPAWNS` | `{"from_city": {"pos": Vector3, "yaw": radians}}`: where the walker arrives; keep spawns outside portal boxes |

Every scene uses the same camera and lens (builder constants: `CAM` (0, 5.2, 0) looking −Z,
F = 1000 px, principal point (530, 440), 1672×941). The horizon is at v = 440. Each scene is
its own world, built after the previous one is freed, so the coordinates may overlap.
The one exception is the casino: its own lens (`casino/regions/kit.gd`) and a moving camera,
see "The casino's rail camera" below.

The player is the node in group `"player"` (a CharacterBody3D using `scripts/actors/player.gd`
with a `scripts/actors/person_rig.gd` rig; see `_make_player` in `scripts/actors/people.gd`).
Pass the player's rig cfg through `PersonRig.detective_look(cfg)`, so every scene shows the
same detective (the detailed coat, no face, his hat brim); add a `"key"` direction toward the
scene's main light for the painted two-tone shading.
After a switch, main.gd moves it to `SPAWNS[spawn]` and sets its `yaw`.

## Switching
- In game: the **scene menu** (key **M** in every scene), the digit keys **1-7** (`SCENE_KEYS`:
  Vale House, rooftops, undercity, interior, casino, cornertest, openworld), or walk into a portal.
  The screen fades, `Sim.scene` / `Sim.spawn` change, and main.tscn reloads. `Sim.t` keeps running.
- The scene menu (`scripts/scene_menu.gd`) lists every scene of `SCENES` with its `TITLE`, a
  one-line description and its key, grouped by `SCENE_GROUPS` / `SCENE_INFO` next to `SCENES` in
  `scripts/main.gd` (a scene missing from `SCENE_INFO` still appears, under "Other", with its
  title only). W / S or the arrows choose, Enter / Space or a click switches, every row has a
  quick key (its digit, or a letter for scenes without one), M or Esc closes it (Esc quits only
  while the menu is closed). While it is open the scene tree is paused (walker, camera rigs, fly
  camera, the clock) and the mouse is visible; both are restored on close.
- New scenes get no digit key (all of 1-7 are taken, 8 and 9 are left free on purpose): add the
  `SCENES` line and a `SCENE_INFO` line, and the menu shows it.
- Command line: `--scene=rooftops`, `--spawn=from_city`, and `--auto-switch=rooftops`
  (switch 1 s after start, for testing); `--menu` starts with the menu open (for a shot),
  `--menu-selftest` drives it with synthetic input and prints PASS / FAIL lines
  (`python tools/shot.py out.png --scene city --frames 900 --extra=--menu-selftest --verbose`).

## Tools
```
python tools/shot.py out.png --scene rooftops                     # render the rooftops start pose
python tools/shot.py out.png --scene rooftops --extra=--cam-shift=-2,0.5,-1.5 --extra=--gap-color
python tools/shot.py out.png --scene rooftops --time 7.5          # actors / snow at t = 7.5 s
python tools/shot.py out.png --scene rooftops --frames 300 --extra=--player-test=left+run:2.5
```
`--extra=` repeats (one game argument each). `--gap-color[=#hex]` paints the bare background
magenta (or the given color), so any hole in the world shows up.

**Hole test:** `python tools/holes.py --scene rooftops` renders the corners, face centers and
center of the scene's drift box, each with a magenta and a green background. Any pixel that
differs between the two is a hole, even a partly covered hairline. It writes `*_holes.png`
maps and exits 1 if anything is found. The city passes with 0 hole pixels. Typical causes and
fixes:
- Geometry stops exactly at a frame edge: extend it well past the edge.
- Two adjacent pieces on different planes share a screen edge: the back piece must reach a few
  px under the front one, or put a backstop surface behind them.
- A step between depths needs a side face. Build it along the original camera's ray so it is
  edge-on, invisible from the rest pose.

## The casino's rail camera
`casino/camera_rail.gd` (config `CAMERA_RIG`) replaces the sliding rig in the casino. The camera
pose is a function of where the walker is, not of time: his progress s (0 at his start, 1 at
the foot of the dais) picks a point on a rail that runs from the concept frame (the entry
pose) in a right-hand curve to a high view down onto the poker table. If he stops, the camera
settles; if he walks back, it glides back; if he wanders off to the stairs or the slot
machines, it holds back so he stays in the frame. The camera turns here, so
`scripts/actors/player.gd` walks relative to its yaw (a camera marked with the meta `walk_yaw`;
no other scene has one, they behave as before). The mouse parallax (`PARALLAX`) and the exact
entry pose in F1 / F2 compare work as in the other scenes; there is no zoom.

The rig has a second stage, `table`: the close view down onto the poker table for the card
game, with a darker mood that fades in with it. Other scripts change the stage through the
group `"casino_camera"`: `get_tree().get_first_node_in_group("casino_camera").set_stage("table")`
(or `"walk"`); the camera glides there in about 3 s. Its public `stage_b` is where the camera
is between the two (0 = walk, 1 = table); `casino/actors/seat.gd` and the stage foreground use it.

The floor is mirrored by `casino/actors/reflection.gd` (a mirrored camera in SubViewports, see
its header). Nothing may be built below y = 0 there except the backstop slab.

Casino debug args (after `--`, or `--extra=` with `tools/shot.py`):
| arg | meaning |
|---|---|
| `--pose=entry\|mid\|end\|table` | a fixed pose: the concept frame, the rail half way, the rail's end, the table stage's view |
| `--stage=table`, `--stage-blend=B`, `--no-mood` | start in the table stage; hold the glide into it at B (0..1); the table stage without its darkening |
| `--pose=x,y,z,yaw,pitch,f,ppu,ppv` | any fixed pose: position (m), yaw to the right and pitch down (degrees), focal length (px), principal point (frame px) |
| `--rail=S` | the walker at progress S (0..1) of his walk and the camera where the rail then puts it |
| `--par=mx,my` | a fixed mouse parallax, −1..1 each |
| `--rail-log[=N\|all]`, `--rail-dump=N` | print the live pose every Nth frame / N + 1 poses along the rail |
| `--no-reflection`, `--reflection-debug=mirror\|height\|streaks`, `--refl=key:value,...` | the mirrored floor: off, its raw images, parameter overrides |

```
python tools/shot.py out.png --scene casino --extra=--rail=0.5                        # half way along the rail
python tools/shot.py out.png --scene casino --frames 600 --extra=--player-test=forward:9   # a scripted walk, the camera follows
python casino/tools/rail_sheet.py [--post "caption"]     # contact sheet s = 0 .. 1, a plan of the rail, the envelope check
python casino/tools/rail_sheet.py --stage --extra=--sit-at=99   # the same for the glide into the table stage
python casino/tools/rail_holes.py                        # the hole test: 9 steps of the rail + 4 of the table stage, x 5 parallax positions
python casino/tools/rail_holes.py --backstop --rest-only # lists what only the backstop shell covers (missing walls), with pixel boxes
python casino/tools/rail_poses.py --ref casino/reference/concept_table.png --pose "label|table|caption" ...   # candidate poses on one sheet
python casino/tools/rail_mood.py                         # table stage against the second concept: 8 x 5 mean-luma grids
```
`python tools/holes.py --scene casino` still tests the parallax box around the entry pose.
