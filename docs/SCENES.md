# Scenes

The game has several scenes that share one framework (camera, look, builder, actors).
`scripts/main.gd` keeps the registry:

| name | config | what |
|---|---|---|
| `city` | `scripts/scenes/city.gd` | the concept-art vignette (walkways, viaduct, shop) |
| `lantern` | `lantern/scene.gd` | Key 1 opens [Lantern Quarter](../lantern/README.md), the compact city for layout experiments. G opens the district plan. K toggles the free camera. P parks or releases it. |
| `pier` | `speeder/pier/scene.gd` | Key 8 opens the [test pier](../speeder/README.md#three-car-test-pier) with Velour, Atlas and Speedster. On foot, P switches between three bays and the full 13-car display (also `--pier-fleet`). F boards, lands or exits. W launches, E climbs, Q descends, Space brakes, B shows the spinning intakes while held and R restores the current lineup. |
| `vale` | `vale/scene.gd` | Vale House under M → MORE. H frames the whole house, Z the archive, X the arrival hall, J the reception terrace and C the penthouse. F6 also works from `vale/vale_house.tscn`. |
| `casino_exterior` | `casino_exterior/scene.gd` | Standalone casino exterior with an orbit camera under M → MORE. R frames the tower, H and J frame the entrances, C the crown and B the foundation. |
| `casino_study` | `casino_study/scene.gd` | Full-height casino study with a free camera under M → MORE. H frames the whole building, J the guest entrance, O the service side and C the crown. The empty template remains in `blank/`. |
| `speeder` | `speeder/scene.gd` | flight trial (M → MORE). W/S forward / reverse, A/D strafe below 60 km/h and roll while held at 60 km/h or faster, hold Q/E for continuous 360° turns, Space or ↑ climb, Shift or ↓ descend, Ctrl brake, ←/→ one roll per press from 60 km/h forward speed. Move the mouse left/right to steer and up/down to pitch. Initial climb is limited to 42°. Hold W and keep steering up for a loop at 250 km/h or after a steep dive. Powered dives can reach 380 km/h. The craft eases out of a bank on a steady course and levels at a hover. Wheel 5–350 km/h, fresh Space press to undock and hold to climb, F dock/exit/enter at one test jetty, R reset, V cockpit, held-right-mouse free look. `--classic-flight` restores the previous controls. `--inspect` (or `--pose` / `--free`) preserves the empty workshop. Controls and scope: `speeder/README.md`. |
| `coachwork` | `speeder/variants/scene.gd` | M → MORE → Tests and dev → Speeder · Karosserie-Werkstatt. Compare 13 bodies with J / K, including ten [new designs](../speeder/variants/README.md#ten-new-bodies). Enter starts the same flight trial with the selected model. Backspace restores the inspection camera. See [workshop controls](../speeder/variants/README.md). |
| `rooftops` | `rooftops/scene.gd` | the snowy high levels: rooftops, a skywalk, a super-red sky |
| `undercity` | `undercity/scene.gd` | the snowy street at the canyon bottom: black foundations, mist, a thin sun shaft, a kiosk (key 3) |
| `interior` | `interior/scene.gd` | first time inside: a Hopper-style room seen through a doorway, the murder scene (scene menu, M) |
| `casino` | `casino/scene.gd` | the grand casino hall with the poker table; its own long lens and a rail camera that travels with the walker (key 5; notes: `casino/DESIGN.md`) |
| `charsheet` | `charsheet/scene.gd` | character studio with the detective, sixteen men and sixteen women. `python charsheet/sheet.py OUT.png` still renders the six-pose turnaround for the art tools |
| `openworld` | `openworld/scene.gd` | The to-scale city (key 7) starts on foot beside Atlas and the original speeder on the MERIDIAN forecourt, next to the hollow bridge toward THE COURIER. Walk to either car’s side and press F to board the nearer one. F also lands, docks and exits. On Atlas, C toggles the roof and T opens or closes the front doors while parked. R resets both cars and returns the detective to Atlas. `--yard-start` keeps the original alone. W or E starts directly from supported ground. Space undocks at an edge berth or brakes to a hover in flight. Both cars use the original Speedster controls. Mouse steers freely, A/D roll, Q/E descend and climb, and ←/→ strafe. Use `--upright-flight` for the alternative flight trial controls. V switches chase/cockpit view. Hold right mouse for free look. Land on any terrace, roof or jetty with enough clearance and a supported exit. See [city flight controls and validation](../openworld/speeder/README.md). The detective uses the existing walking controller. The city has 8 × 6 lots and 8 walkable layers, with live handbuilt buildings and generated massing. Legacy walking/free-camera tools remain via `--no-speeder`, `--pose`, `--free`, `--fly`, `--walk-at` or `--walk-selftest`; these use `openworld/walk/rig.gd` and its original F fly toggle. Existing city tuning, building-watch, `--ow-*` options and `openworld/tools/` checks remain available. |
| `tower` | `tower/scene.gd` | WIP (menu, no key): one building, the casino tower, complete from the crown down to the ground at the open world's scale, alone under its own red sky, with NO fog on the geometry (`tower/look_params.gd`, `tower/haze.gd`); `--tw-fog=1` or key F previews the open world's city haze. Plan: `tower/plan.gd`; bands `tower/regions/shaft.gd`, `dock.gd`, `portal.gd`, `crown.gd`. Flown with `tower/fly_cam.gd` (the open world's fly camera, home pose south of the front face, H). Check: `python tower/tools/views.py` (`--inside-check`, `--only`, `--post`) |
| `police` | `police/scene.gd` | WIP (menu, no key): the police headquarters CENTRAL, a brutalist watch tower (door on L4, four landing decks, the watch head with POLICE, radio masts) with THE DEPOT on the lot either side (motor pool west, holding house east; `--police-depot=both\|e\|w\|0`), 420 m wide; free fly; `police/tools/views.py`. Installed in the open world outside the grid, in the outer city two columns east of column H, rows 1-3, front west (`openworld/plan.gd` POLICE_COL; on H1-H3 until 2026-12-09) |
| `press` | `press/scene.gd` | WIP (menu, no key): one building, the newspaper house THE COURIER, from the radio mast down to the ground at the open world's scale, under the tower scene's red sky with NO fog on the geometry (reuses `tower/look_params.gd`, `tower/haze.gd`, `tower/regions/env.gd`). Plan: `press/plan.gd`; parts `press/regions/hall.gd`, `body.gd`, `front.gd`, `top.gd`. Flown with `press/fly_cam.gd` (home pose south of the entrance, H). Check: `python press/tools/views.py` (`--inside-check`, `--only`, `--post`) |
| `blank` | `blank/scene.gd` | template (menu, no key; `--scene=blank`): ONE EMPTY BUILDING at the open world's scale (foot, three body tiers, setback block, cap, mast; the stone gradient and light corner edges, no windows, lights or signs), under the tower scene's red sky with NO fog (reuses `tower/regions/env.gd`, `tower/fly_cam.gd`). Copy the folder to start a new building: `docs/BUILDING_GUIDE.md`. Plan: `blank/plan.gd`; one region `blank/regions/massing.gd`. Check: `python blank/tools/views.py` (`--inside-check`, `--only`, `--post`), `python blank/tools/lit_share.py` |
| `lineup` | `lineup/scene.gd` | **2** opens the [four new exteriors](../lineup/README.md) at street level. N / P steps between designs, Z / X frames the entrance or roof. H loads the full collection and B returns to the four. The existing city installer builds each exterior from its own scripts. Use `--lineup-at=<name or number>` for a specific building. |
| `backdrop` | `backdrop/scene.gd` | (menu, no key) five plain background buildings in a row (works, slab, octagon, twin, ziggurat), each buildable alone round x 0, d 0 for later placement in open-world lots; free fly |
| `bank` | `bank/scene.gd` | AUREL RESERVE (M → MORE, `--scene=bank`) has rounded setbacks, a six-column Roman rooftop temple, a public terrace at L3 and a sheltered air dock at L4. H overview, J public entry, T temple, B dock, F city haze. See `bank/README.md`. |
| `templebank` | `templebank/scene.gd` | AUREL BANK (M → MORE, `--scene=templebank`) has a rounded base, stacked shopping streets and planted terraces beneath a temple. H upper building, J passage, K base galleries, L shop close-up, T garden terrace, B full building, F city haze. Standalone exterior. See `templebank/README.md`. |
| `station` | `station/scene.gd` | WIP (menu, no key): one building, the department store MERIDIAN with the train station STATION WEST at its foot; free fly. Installed in open-world lot F4, facing THE COURIER across the main canyon, with a plaza and a street bridge to the Courier's doorstep |
| `station_hall` | `station_hall/scene.gd` | WIP (menu, no key): inside STATION WEST, walkable, with its own rail camera (notes: `station_hall/DESIGN.md`) |
| `powerplant` | `powerplant/scene.gd` | WIP (menu, no key): the power plant, a megastructure on the city's outskirts; free fly |
| `valmont` | `valmont/scene.gd` | WIP (menu, no key): one building, VALMONT, a billionaire's party tower; free fly. Installed in open-world lot E2, front south, entrance at L4 (`openworld/lots/handbuilt.gd`) |
| `seraphine` | `seraphine/scene.gd` | SERAPHINE private residences, lot A3 facing south. Land at either end of the L4 entrance court. In the free-flight scene (M → MORE), H frames the tower, J the entrance, B the suspended diamond and T the penthouse loggia. See [building notes](../seraphine/README.md). |
| `lysandre` | `lysandre/scene.gd` | LYSANDRE, two residential wings joined by a sky salon over a fountain court. South-facing on lot A2 and in THE BUILDINGS. M → MORE → LYSANDRE for free flight. H overview, J entrance, K garden, L salon, N canopy, F city haze. See [the building notes](../lysandre/README.md). |
| `plaza` | `plaza/scene.gd` | WIP (menu, no key): THE PLAZA of open-world lot E3: a public square at station level (L2) and an L-shaped flight garage whose roof at L4 is the flight deck shared by the casino's east entry and VALMONT; free fly |
| `mailyard` | `mailyard/scene.gd` | WIP (menu, no key): the Mail Yard, the city's air-mail complex at true size (1,170 x 930 m): depot hall, crate yard and five piers, six sheds, a fortified HQ, the tube exchange. All numbers in `mailyard/plan.gd`, one region per territory (`mailyard/regions/`), views with `python mailyard/tools/views.py`. Installed in the open world off the grid, 2.5 km west of the city (`openworld/lots/handbuilt.gd` `YARD_AT`); game arg `--yard-start` starts beside the speeder on its visitor pad, `--mailyard=0` leaves it out. Outside the city grid the fog thins with the camera's distance (`OpenPlan.outskirts`, tune keys `out_*`) |
| `getaway` | `getaway/scene.gd` | WIP (menu, no key; `--scene=getaway`): THE GETAWAY, a scripted, playable set piece: from the casino's poker table to a prize car, through the hall and the front window in slow motion, down the tower's south face and into free flight over the open world, with a few one-line prompts on the way (F and W wait for the key; the taps during the ride never stop it). One scene that holds the casino hall and the whole open-world city; its own director is the `CAMERA_RIG` (`getaway/director.gd`). Every frame is a pure function of the scene's clock, so `python tools/shot.py out.png --scene getaway --time T` gives the picture at any second. Design, game arguments and tools: `getaway/DESIGN.md` (stills `python getaway/tools/at.py T`, self-tests `python getaway/tools/selftest.py` and `--real`) |
| `cornertest` | `cornertest/scene.gd` | a test for an open world without scene switches (key 6): scene 1 rebuilt as closed 3D solids on a shared plan (`cornertest/plan.gd`), with a camera that travels and turns with the walker up the junction stairs and into a new street behind the right building. F3 is a free camera. Checks: `cornertest/tools/orbit.py` (closed solids from all round), `rail_holes.py`, `match.py`, `sheet.py` |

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
- The Mac **Art Deco Game.app** runs `cornertest_b/run.py --scene=lantern`, which enables
  `--desktop`. This preset limits the menu and shortcuts to **1** Lantern Quarter (start),
  **2** the test pier with the full fleet, **3** the character studio and **4** the four
  building studies. In the studio, Tab switches between street clothes and evening wear.
  Click or use N/P to select a figure in the current group, A/D to turn it,
  S to inspect shoes or return to full height, Space to walk or stop and H to return to
  the group. N/P keeps the viewing angle while comparing shoes. F frames the detective's
  face from either group or any selection. A/D turns him and T toggles his hat until
  you leave the portrait. F returns to the full figure. In the building studies, N/P steps
  through the buildings, B shows all four and Z/X frames the entrance or roof.
  Run the desktop smoke test on macOS with
  `Godot --path . --position -2500,-2500 --script res://charsheet/check.gd -- --desktop --hud`.

### Standard game
- Use **M** for the scene menu, **1** for Lantern Quarter, **2** for the lineup,
  **3** for the getaway, **7** for the open world and **8** for the test pier. You can also walk into a
  portal. The screen fades, `Sim.scene` / `Sim.spawn` change, and main.tscn reloads. `Sim.t` keeps
  running. Without `--scene` the game starts in the open world.
- The scene menu (`scripts/scene_menu.gd`) shows the registered scenes of `SCENE_KEYS` on top
  (Lantern Quarter, the lineup, the getaway, THE CITY and the test pier), then one row
  MORE that unfolds every other scene of `SCENES` with its `TITLE`, a one-line description and a
  quick letter, grouped by `SCENE_GROUPS` / `SCENE_INFO` next to `SCENES` in `scripts/main.gd` (a
  scene missing from `SCENE_INFO` still appears, under "Other"). MORE is folded when the menu
  opens, unless the current scene is under it. W / S or the arrows choose (folded rows are
  skipped), Enter / Space or a click switches (on MORE: folds / unfolds), the quick keys are the
  digits of the top rows and the letters of the rows under MORE (a folded row's letter does
  nothing), M or Esc closes it (Esc quits only while the menu is closed). While it is open the
  scene tree is paused (walker, camera rigs, fly camera, the clock) and the mouse is visible; both
  are restored on close.
- New scenes get no digit key: add the `SCENES` line and a `SCENE_INFO` line, and the menu shows
  it under MORE.
- Command line: `--scene=rooftops`, `--spawn=from_city`, and `--auto-switch=rooftops`
  (switch 1 s after start, for testing); `--menu` starts with the menu open (for a shot),
  `--menu-selftest` drives it with synthetic input and prints PASS / FAIL lines
  (`python tools/shot.py out.png --scene city --frames 900 --extra=--menu-selftest --verbose`;
  run it in a top scene too, e.g. `--scene lineup`, where the menu opens folded).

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
