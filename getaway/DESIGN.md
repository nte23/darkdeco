# The Getaway (scene `getaway`): design notes

A scripted, playable set piece. The detective sits at the casino's poker table, is found out,
runs to a prize car, starts it, drives through the hall, crashes through the casino's front
window in slow motion, dives down the tower's south face, pulls out under the train viaduct and
is handed the controls in free flight over the open world. Quick-time events on the way. One
scene, nothing loads after the start.

**Read this whole file before touching anything.** Then your own section of the ownership table
(section 8) and the notes of the owners you depend on (`getaway/notes/*.md`). The recon reports
this design rests on are in `screenshots/getaway_work/recon/*.md` (git-ignored, local): read the
one for your subsystem, it has the line numbers.

## 1. What the user asked for (their words), and the lead's calls
- "a scene where ur inside the casino and u drive a car and then crash epic through a window and
  race straight down the building. like as a scripted camera movement etc scene. the inside
  casino scene already looks soooo so good. we gotta do something like that with a fancy car"
- "we need some quicktime like events etc. like really make this feel like a polished game. and
  work with the camera angles. it should look like a painting/comic. take scene 1 as reference.
  epic camera etc. all seamless no loads from cutscene to starting engine to jumping into
  freefly and the slow mo detailed glass break etc."
- On the first prompt mock-up (`screenshots/getaway/ui_mockup_01.png`: key caps in rings, HOLD /
  TAP / DODGE labels, a bar strip, a score card): "ui mockup looks bad and not what i want. i
  want simpler in line like u sit in the car and then press f to ignite engine etc". Section 11
  is the answer to that; `getaway/notes/qte.md` was written before it and is OUT OF DATE in
  everything that concerns the look, the keys and the grading.
- They steer from pictures and keep `C:/code/darkdeco/screenshots/getaway/` open. Post early
  and often (section 9). They have had "agents going rogue and creating a 3D model or something
  super weird": the style rules of section 7 are not optional.

Calls made by the lead (the main session), NOT yet confirmed by the user; do not present them
as the user's decisions:
1. "Scene 1" is the city junction look (`reference/concept.jpg`, the Kreuzung): flat layers,
   teal haze, near-black edge masses, painted light, red only in the sky.
2. The window is a new entrance window at the hall's far end on the axis (through the great
   arch). Outside, the car comes out of the tower's real front window (south face, terrace
   level). Inside he drives north, outside he leaves south; the cut hides it.
3. He goes OVER the poker table, under the chandelier (cards fly), then through the arch.
4. Prompts are the game's own one-line prompt (section 11). Two of them wait for the key (in
   the car: F starts the engine, then W sets off). The ones during the ride never stop it and
   never end the scene: without the key a rougher variant plays (sparks, a scrape, a clipped
   chandelier).
5. The car is a new hero car built for close views, not the speeder's body; after the
   hand-over the player keeps flying it with the speeder's flight model.
6. The dive ends under the Kreuzung's train viaduct while the train crosses, then free flight
   eastward toward MERIDIAN and THE COURIER.
7. No sound in the first build (nobody here can judge it by ear).
8. Prompts are German like the speeder's HUD ("F · Einsteigen"). No caption boxes in the first
   build; at most one title in English capitals like the world's signs.
9. The scene needs about 40 s to build at its start, like the open world today.

## 2. The sequence (v0; `getaway/timeline.gd` is the source of truth once it exists)
t = screen time in seconds. Slow motion changes the story clock, never t.

| beat | t | what happens | set | prompt (section 11) |
|---|---|---|---|---|
| TABLE | 0-6 | the close view down onto the poker table (the casino's `table` pose), a caption; two house men appear at the head of the grand staircase; he looks up, lays down his cards | hall | |
| RUN | 6-12 | he stands and runs to the car on its plinth (a high crane view by lens shift, then low at the car); he vaults in | hall | |
| IGNITION | 12-17 | close on the car: turbines spin up, lamps flare, the beams sweep the hall, guests and players scatter | hall | G1 `F · Motor starten` (the scene waits), then G2 `W · Gas geben` (waits) |
| HALL | 17-23 | the car leaves the plinth, charges the dais, hops over the poker table under the chandelier (cards and chips in the air, a short slow motion), goes through the great arch | hall | T1 `E · Hochziehen` |
| VESTIBULE | 23-26.5 | the run across the far zone, climbing to window height; the sunburst window grows; time slows as the nose reaches the glass | hall | none: the glass is to be watched |
| GLASS | 26.5-34 | slow motion: the glass bursts in detail. Cut on the impact to the outside of the real tower: close on the window, the hero view from below, the wide painting with a freeze and the title, then the car's view tipping over the terrace edge; time returns to 1 | city | |
| DIVE | 34-43 | straight down the south face, nose first, the wall at arm's length; the pier heads at y 400 and y 304 come up like teeth | city | T2 and T3, both `D · Ausweichen` |
| PULL-OUT | 43-49 | he pulls up, threads an opening of the train viaduct while the train crosses above, climbs east | city | T4 `E · Abfangen` |
| HAND-OVER | 49-52 | the camera settles into the speeder's chase camera and the speeder's own HUD comes in; the player has the car at t 52, and it keeps cruising until the first key | city | |

Priorities. P0: the whole chain plays live from t 0 into free flight without a load or a script
error, every shot reads as the game's painting, every prompt works, the glass break
is detailed. P1: the breakout as ONE continuous shot through the glass (section 4, "placing the
hall on the tower"), damage that stays on the car, a result card, replay without reloading.
P2: a title card while the city builds, skipping the opening, sound.

## 3. Facts and numbers (measured by the recon readers at origin/main 92d03cf; verify before
you build on one, and correct this file through the lead if it is wrong)

### The hall (`casino/`, its own coordinates: entry camera (0, 3.1, 0) looking -Z, floor y 0, depth d = -z)
- Lens of the entry frame: F 2600 px, principal point (1068, 450), frame 1672 x 941
  (`casino/regions/kit.gd`, helpers `K.*`; the builder's `*_px` helpers are WRONG here).
- Floor x -45..40, z +5..-70. Far zone (through the arch): x -22..52, d 65.1..165.
- Dais centre (0, -48.8), step radii 5.9 / 5.6 / 5.3 / 5.0, top y 0.6. Table top y 1.45, oval
  2.06 x 1.5. The detective's chair: index 2, about (-1.42, 0.6, -47.36).
- Chandelier on the axis at d 48.8: tiers y 4.92..8.49, radius up to 1.42, stem to y 20.
  Clear air between the seated players' heads (about y 2.0) and the chandelier: about 2.9 m.
- Great arch: wall front d 63.5, 1.6 m thick; opening x -6.05..6.38, springs about y 9.5, inner
  apex y 14.15.
- East piers: inner face x 8.1 (P1 d 38.7..43.2, P2 d 50.6..58.8); bay wall x 9.7.
- Slot machines at about (7.1, -37.9), (6.6, -38.6), (6.0, -39.2); the gambler at the middle one.
- Grand staircase: first riser from (-11.2, d 38.3) to (-7.7, d 49.5), landing y 3.5.
- Far wall d 143.5 (x -20.9..52, y 0..34). The central recess is an alcove x -9..10, d 143.5..165;
  its back wall at d 165 is plain today. THE NEW WINDOW GOES THERE.
- Not built (magenta in `screenshots/getaway/scout_hall_0*.png`): everything south of z 0, the
  west wall south of the stair foot, the far zone's south side, any ceiling (walls stop at
  y 32 / 34). The built camera envelope looks north, at most 40 degrees right.
- The floor is mirrored about WORLD y = 0 by `casino/actors/reflection.gd` (two SubViewport
  cameras). Things on visual layer 1 mirror by themselves. Layers 19 and 20 are reserved; floor
  paint added later (lamp pools, skid marks, fallen shards) must set `layers = 1 << 19`.
- People today: the detective (start (-5.25, 0, -26.9)), the gambler, two balcony watchers, five
  seated players. All rigs are detail 0, flat and dark (`casino/actors/people.gd`, `players.gd`).
- Car display spot (lead's pick): about (4.5, 0, -25), the empty floor right of the medallion,
  in front of the slot machines.
- The casino's table view gets its dark surround from the casino's own camera rig
  (`casino/camera_rail.gd`: a ring wash and a screen frame on canvas layer 90). This scene does
  not run that rig, so the same pose shows the floor around the dais bright orange (first tile
  of `screenshots/getaway/spine_04.png`). The shots owner rebuilds that mood or opens elsewhere.

### The tower's front (world coordinates; tower-local x - 75, y, z - 105; d = -z)
- Layers: L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568. Ground -450. Main canyon
  d -45..45. Lot D3 x -135..-15, d 45..165; the tower's axis x -75.
- Front window (`tower/regions/portal.gd` `_glass`): glass plane d 76.94 (z -76.94),
  x -78.5..-71.5, y 480..491; transom y 483.96, arch springs y 487.5; doors x -76.45..-73.55,
  y 480..483. It is merged into the mesh `portal/surfaces`; 0.06 m behind it stands the solid
  core wall. There is no room behind the glass.
- Nested arch around it: 8 rings, opening 50 m wide and 86 m high at the face (d 69).
- Terrace: floor y 480, half disc radius 8, outer edge at d 61 on the axis; balustrade 1.05 m.
  Four figures (`tower/actors/terrace_people.gd`, nodes `terrace_figure_0..3`): a woman and a
  man in the doorway at about (-76.5 / -73.7, 480, d 75), two men at the rail. A palm at
  (-77.75, 480, d 76.2) with fronds to 2.5 m.
- THE FALL LINE on the axis, top to bottom: corbel y 469.5..478.5; a pier under it to y 440
  (d 65); the flat shaft top at y 440. Ring 1 of fluted piers, front face d 55.5: centre pier
  (x -84.5..-65.5) head at y 400, then 384 / 360 / 330 toward the corners, corner cells 292.
  Ring 2, front face d 45.5: centre head y 304, then 276 / 242 / 200 / 150, corners 96. Face
  pipes at x -50 (top 176) and x -110 (top 128), corner trunks to 212 / 190. Lit slit runs on
  the pier fronts (they stay bright in haze). Nothing crosses the canyon in front of D3.
- The Kreuzung's train viaduct (`cornertest/regions/train_bridge.gd`, with its train): deck top
  y 262.4, arcade soffit 259.9, openings 23.75 m wide, piers 6.78 m wide down to y -356. It runs
  33.7 degrees north of east: its front face enters the main canyon at about (x -30, d -45),
  crosses d 0 at about x 37 and leaves at d 45 near x 105. NOT measured in a render: verify.
- Other things near the route: the spawn bridge C3-C4 at x -225 (L4 and L8), MERIDIAN's bridge
  at L4 near x 225, the plaza's flight deck in E3 at y 244, the start berth on MERIDIAN's
  forecourt at about (243, 244.6, z 29). Generated free towers may stand in the north half of
  the main canyon in columns D and E, tops at most y 218: not verified.
- Haze: looking down from L7 the fog reaches its cap of 70 % about 200 m below the eye, so
  everything under y 280 is flat teal silhouettes plus unfogged slits. The ground is never seen.
- The other session keeps this air clear for us: x -135..-15, d 45..0, y 80..480, and the main
  canyon from there east to the viaduct. Its lower-level trials add things to the tower's face
  only from L3 (y 144) down.

### The vehicle (`speeder/actors/vehicle.gd` -> `roadster.gd` -> `openworld/speeder/vehicle.gd`)
- Node "WorldSpeeder", group `speeder_vehicle`, a CharacterBody3D without gravity. Its true
  attitude is `_flight_frame` (a Basis, -Z is the nose); everything visible hangs under
  `vehicle.assembly` (model space: nose at -X), which carries pitch and roll around
  `BODY_PIVOT (0.3428, 0.93, 0)`. The speeder's body is `assembly/Model` (scale 0.8), the seated
  detective `assembly/Driver`. Hull collider: a cylinder 6.7 m long, radius 1.31.
- It can be driven from outside without editing any speeder file: physics and input off,
  `_flight_frame`, `heading`, `rotation`, `global_position` written each frame; at the hand-over
  `reset_attitude()`, then frame, `aim_yaw`, `aim_pitch`, `velocity`, `speed_limit_index`,
  physics and input on, mouse captured, `camera._update_view(0, true)`. The exact recipe is in
  `recon/read_vehicles.md` section 4. Traps: an uncaptured mouse brakes; without W held the car
  brakes at 32.5 m/s2; R teleports to MERIDIAN; self-righting levels a dive in about 1 s.
- The chase camera the player ends in (`speeder/camera.gd`): position = pivot + F.z * 10.8 +
  F.y * 3.1 for the flight frame F, the scene-1 lens (F 1000 px), a frustum offset onto the car.
- Do NOT edit `speeder/` or `openworld/speeder/` (another session and another person work
  there). If a hook is really needed, write the exact lines into your notes and stop: the lead
  clears it with the other session first.

### The framework
- One scene config; `scripts/main.gd` builds Look, World (regions), Actors, then the camera rig
  (`CAMERA_RIG`, a Node with `setup(look, cfg, opts)`). A builder can build onto any node
  (`world.new_builder(node, name)`, then `commit()`); `openworld/lots/buildings/building.gd` with
  `world_shim.gd` is the precedent for building another scene's regions and actors under a node.
- The open world is ONE region (`openworld/regions/city.gd` creates `CityGen`, group
  `openworld_city`); it builds synchronously: about 38 s for everything today (casino tower 6 s,
  police 8.5 s, store 4.4 s, mail yard 4 s, press 3 s, Kreuzung 2.9 s, generated city 0.6 s).
  The hall's regions build in 0.3 s. A hall render takes about 4 s, a full city render about 50 s.
- Fog is 14 global shader uniforms plus `Builder.fog_params`; background, fog and post filter
  can all be switched in one frame. The hall has fog 0 and final colours (`K.begin`: fog 0,
  light 0); the open world has the city haze (`Haze.apply`, and `outskirts_fog` rewrites it).
- The post filter (`shaders/postfx.gdshader`) has blur, lift / gamma / gain, contrast, saturation,
  vignette; no outline pass. All looks use blur 0.45 px and everything else neutral.
- Time: `Sim.t` advances by the frame delta unless `Sim.frozen`. `tools/shot.py --time T`
  freezes it at T and saves one frame. Nothing uses `Engine.time_scale`; do not start.
- Input is raw physical key codes. Taken: Esc (quits), 1-7 (switch scene), M (menu, pauses),
  F1 / F2 / F12, and by the speeder W S A D Q E arrows Space F L V Tab R F3, mouse, wheel.
  The speeder reads keys only while the mouse is captured.

## 4. Architecture
**One scene, two sets, one director.**
- `getaway/scene.gd` is the config. Its `CAMERA_RIG` is `getaway/director.gd`.
- `getaway/stage.gd` owns the SETS and what is shown:
  - `hall`: the casino's regions and the actors the sequence needs, built under one node that
    stands at the world origin, plus the getaway's own hall regions (`getaway/hall/*.gd`);
  - `city`: the open world (`CityGen`) and the speeder actor, in their normal world coordinates;
  - `studio`: an empty dark stage for sheets (car, poses, effects), built only on request.
  Showing a set means: its node visible, the other hidden, fog globals, background, post
  values, the mirror floor on or off, the city's flight colliders refreshed, all in one frame.
- `getaway/director.gd` owns the clock, calls the path, the shots and the modules every frame,
  applies the camera, runs the quick-time windows and does the hand-over.
- **Everything is a pure function of time.** There are two clocks: `t` screen seconds, and `s`
  story seconds (`getaway/clock.gd`: `s_of(t)` integrates the RATE keys of the timeline; slow
  motion is a rate below 1). The camera may use `t` (it keeps moving while the world crawls);
  the car, people, shards, cards and sparks use `s`. No module may keep state that builds up
  frame by frame (no springs, no `+= delta` positions, no particles with a history): a frame at
  any t must render the same alone as in a live run. That is what makes stills, sheets, slow
  motion and replay work. Closed-form motion only: p0 + v0 * u + 0.5 * g * u * u, with fixed seeds.
- While the sequence runs the director freezes `Sim.t` and sets it to `SIM_T0 + s`, so the
  ambient actors that read `Sim.t` (the players' idle motion, the gambler, the train on the
  viaduct) slow down with the story and can be timed (the train is where we need it at the
  pull-out by the choice of `SIM_T0`). At the hand-over `Sim.t` runs free again.
- Prompts (section 11) come in two kinds. A GATE holds the clock: when `t` reaches a pending
  gate it stays there and `c.idle` runs instead (seconds waited, summed over all gates, never
  reset, 0 in a still), so that a waiting picture can breathe: idle motion is f(`c.idle`) times
  a weight that is 1 at the gate's time and falls to 0 within half a second after it, so
  nothing jumps when the key comes. A TAP has a window in t and never changes the timing; its
  result (`hit` or `miss`) is kept in `director.q` and every function takes it as an input, so
  variants are also pure. Stills default to all hits (`--gw-q`). A frame is a function of
  (t, idle, q) and of nothing else.

**Coordinates.** Hall things are authored in HALL-LOCAL coordinates (the casino's own: entry
camera at (0, 3.1, 0)), city things in WORLD coordinates. `stage.hall_xf` maps hall-local to
world; it is the identity while the hall stands at the origin. The WINDOW FRAME joins the two
spaces: origin on the glass plane at the middle of the window's foot line, +Y up, -Z the way
the car goes OUT. In the hall that is (0, 0, -165) with -Z = hall -Z; on the tower it is
(-75, 480, -76.94) with -Z = world +Z (south). Glass, shards and the breakout camera are
authored in window space, so they work on both sides.

**Placing the hall on the tower (P1).** `stage.place_hall("tower")` sets `hall_xf` so that the
hall's window frame lies exactly on the tower's: hall-local (x, y, z) -> world
(-75 - x, 480 + y, -76.94 - (z + 165)). With the casino's painted city and backstop hidden and
the mirror off, the real terrace and city are then seen through the hall's window, the car's
path is continuous in world space, and the camera can follow it through the glass in one shot.
The hall is hidden the moment the camera is outside (it is larger than the tower tier). P0 is
the simple version: the hall stays at the origin and the picture CUTS on the impact.

**The car is one object from the plinth to free flight.** Through the whole scripted part it
hangs under the director's own `d.car_mount` (a child of `d.car_pivot`, which the director moves
to `c.car` every frame; the mount is the model space of the speeder's assembly: nose at -X,
`BODY_PIVOT` at the pivot). The speeder's vehicle stays hidden and parked until the hand-over.
At the hand-over the director puts the vehicle exactly on the car's pose and velocity, hides
the speeder's own body (`assembly/Model`), moves the hero car's node from `d.car_mount` under
`vehicle.assembly` (the same model space, so nothing jumps), shows the speeder's own seated
driver in place of the cast's, and gives the picture to the speeder's chase camera, which the
last scripted shot has already reached. So the hero car is built around the speeder's hard
points (seat, grips, eye line, pivot, hull length), and the cast's driver ends in the speeder
driver's rest pose. A hall-only or studio build never needs the vehicle.

**Who draws the new window.** Its shape is data in `getaway/window_plan.gd` (window space; taken
from the tower's real front window so that inside and outside are the same window). The hall
set builds the wall, the stone frame, the reveal, the doors and what is seen through the
glass. The glass owner draws every pane and every thin glazing bar, intact, cracked and
broken, and everything that flies. Outside, the tower's own window cannot be changed (it is
merged into one mesh): the glass owner covers it from the moment of the break with a card of
the broken window a hand's width in front of it.

## 5. Interfaces (the contract; the spine owner implements it and keeps this section true)
```
python tools/shot.py OUT.png --scene getaway --time T [--extra=--gw-...]     # the frame at screen time T
```
| game argument | meaning |
|---|---|
| `--gw-set=auto\|hall\|city\|both\|studio` | which sets to BUILD. `auto`: live play builds hall and city; a still builds only the set its first frame needs (the set of the shot at T, or the space of `--gw-cam`: hall -> hall, style / free -> city). A set that is not built is never shown: the frame falls back to a built one (one log line) |
| `--gw-city=full\|lite\|flight\|tower` | how much city: everything; without police and mail yard; `flight` = the generated city, the casino tower and MERIDIAN (where the speeder's home berth is; the self-test's default); `tower` = only the generated city and the casino tower (no press, store, VALMONT, plaza, police, mail yard, Kreuzung: fast, for close work on the tower). The speeder is built in every mode in live play (its berths come from the plans, not from the built store: in `tower` its home berth floats where MERIDIAN would stand); only if it has no home berth at all does the hand-over fall back to the "ghost" phase. The live building watch is always off, the lot labels too (unless `--ow-labels=...` is given) |
| `--gw-cam=hall:x,y,z,yaw,pitch,f,ppu,ppv[,roll]` | camera override in the casino's pose format (hall-local; yaw to the RIGHT and pitch DOWN in degrees, focal length in px, principal point in frame px; roll clockwise in degrees). Shows the hall |
| `--gw-cam=win:...`, `car:...`, `carh:...` | the same eight (nine) numbers in the window frame of the set on screen (yaw 0 = looking out, 180 = back at the glass), in the car's pivot frame (`car:0,3.1,10.8,0,0,1000,836,183.46` is exactly the speeder's chase camera), or in the pivot with its heading only (`Cam.heading_xf`: +Y world up; nose straight down: the roof's direction in plan). They do not choose a set: the shot's set at T is shown |
| `--gw-cam=style:x,y,z,yaw[,pitch]` | override in the open world's `--pose` format (z = -d, yaw degrees right of north, pitch down as a lens shift capped at 1.3 frame heights, verticals stay vertical). Shows the city |
| `--gw-cam=free:x,y,z,yaw,pitch[,vfov[,roll]]` | override as a free perspective camera in main's `--cam` format (yaw 0 = north, +90 = west, pitch positive UP, vfov default 55). Shows the city. With `--gw-set=studio` the override is in studio (= world) coordinates and the studio is shown |
| `--gw-q=all-hit\|all-miss\|Q1:hit,Q2:miss,...` | quick-time results (a still defaults to all-hit; ids not named stay hit). Live play without this argument starts every event `pending` (events that ended before the start time count as hits) |
| `--gw-idle=X` | a still's `c.idle` (default 0) |
| `--gw-film=DIR` (with `--gw-live=STEP`) | the film (`tools/movie.py`): the frame of EVERY tick saved as `DIR/f_NNNNN.jpg` (the clock and the speeder stand while it saves, so the clock moves exactly STEP per frame; during a gate's hold `idle` moves instead), one log line `FILM n t s idle phase shot err` per frame; no PNG after N ticks: the run ends with the frame at `--gw-film-end=T` (screen time). `--gw-film-q=0.92` JPG quality; `--gw-film-veil` the opening's veil and title fade from the start time as in real play (no cover, no card phase) |
| `--gw-auto` | watch mode: a gate opens by itself after 1.0 s of waiting, a tap still pending when its window closes is a hit (`--gw-auto=miss`: a miss, the rough variant; the film's `--q all-miss`). The director resolves prompts by itself ONLY with this flag or when no ui module is loaded (then it also answers a fresh press of the event's key itself), so the scene never hangs; with the ui module loaded the ui alone resolves them |
| `--gw-mods=a,b` / `--gw-mods=` / `--gw-no-mods` | load only these modules (ids of `director.MODULES` or `res://` paths) / none / none |
| `--gw-prop=res://path.gd@x,y,z,yaw[,look]` | build a prop script (`static func build(world, parent: Node3D, look: String) -> Node3D`) at that place in the frame of the FIRST shown set (hall-local, world, or studio = world at the origin), yaw degrees to the RIGHT; repeatable. `look` (default: that set's name) is passed through. The prop hangs under the set's node (`stage.fx_hall`, `stage.props`, `stage.studio`), so it shows and hides with the set |
| `--gw-hall=origin\|tower` | where the hall stands (`tower`: built, NOT tested) |
| `--gw-from=T` | live play starts at screen time T |
| `--gw-live[=STEP]` | inside a `tools/shot.py` run: play LIVE from `--gw-from` instead of a still. The clock steps by STEP (default 1/60 s) per physics tick (Engine.time_scale 10, physics ticks 10 / STEP, so the speeder's own physics steps by STEP too), `Sim.shot_mode` is off, gates hold like in play, and the director saves the PNG itself after `--frames N` ticks: it shows t = from + N * STEP (plus the time any gate held; add `--gw-auto`) |
| `--gw-snap=T1,T2,...` | with `--gw-live`: also save `OUT_t<T>.png` when the clock reaches each T (the clock and the speeder stand still for it) |
| `--gw-keys=W@52.3-54.2,F@12.9` | with `--gw-live`: press a key (name as `OS.find_keycode_from_string`) at the first time, release it at the second (default 0.1 s later) |
| `--gw-selftest` | the self-test (section 6); a fixed-step live run |
| `--gw-real` (= `--gw-live=real`) | inside a `tools/shot.py` run: the REAL play path (section 6, `realplay.py`): `Sim.shot_mode` off, the opening (below: the card, the painting under the title while the city builds, the warm-up behind it), the clock moved by `director._process` with the real frame delta (Engine.time_scale 1, normal physics rate), real key events. `getaway/tools/realplay.gd` plays and watches: `--gw-keys=KEY@T[+WAIT][-T2][~HOLD],...` (pressed in list order once the clock is at T and WAIT wall seconds passed; released at clock T2 or after HOLD wall seconds, default 0.1; M opens and the next M closes the scene menu; Backspace restarts), `--gw-snap=card,cover,T1,T2,...` (PNG `OUT_t<T>.png` in the first frame at or past each T, in list order; a smaller T waits for a restart; `card` the first drawn frame, `cover` the opening's painting exactly as grabbed, `OUT_cover.png`), `--gw-end=T` (when every key and snap is done and the clock is at T: checks, the main PNG, quit 0 / 1), `--gw-wall=S` (safety, wall seconds after the build). One log line per frame `RP\|...` (before play its set column is the opening's phase: `card`, `painting`, `build`, `warm`) |
| `--gw-trip=T:KEY` | with `--gw-real`: leave and come back. The first entry plays itself (gate keys after 0.3 s, taps 0.1 s into their windows) and presses KEY (a digit: main.gd switches scene) at clock T; the driver waits at the tree's root, checks the other scene (the globals the getaway left behind, `Sim.t` running, no node of the getaway; it undoes the shot mode main.gd gives that scene), saves `OUT_trip.png`, opens the scene menu and picks the getaway; the second entry is played with `--gw-keys` / `--gw-snap` / `--gw-end` and checked as a first one |
| `--gw-warm=0` | real play: no warm-up frames behind the cover |
| `--gw-open-keys=PHASE:KEY,...` | with `--gw-real`: press KEY (a digit, M) in the first frame the opening is in PHASE (`card`, `painting`, `warm`); the check wants the scene kept, the menu shut and play started |
| `--gw-no-keylock` | real play: the opening does not hold the scene keys (the test of that check only) |
| `--only=a,b` / `--hide=a,b` (main's) | honoured by `stage.build_hall()` as `scripts/world.gd` does: the casino's region names (`backstop`, `outside`, ...; an OPTIONAL one only through `--only`) and the getaway's hall files as `gw_<file>` or `<file>`; a region left out is not built at all |
| `--gw-info` | print the timeline (beats, shots, rate keys with s, quick-time windows, T_GLASS, T_HANDOVER) |
| `--gw-standin=0` | no stand-in car under the car mount (for the car owner) |

Example: `python tools/shot.py OUT.png --scene getaway --time 0 --extra=--gw-set=studio --extra=--gw-prop=res://getaway/standin_car.gd@0,0,0,30 --extra=--gw-cam=free:6,2.2,11,28.6,-6,40`

The frame context `c` (`getaway/ctx.gd`, one object the director fills every frame; read it,
never keep it):
| field | meaning |
|---|---|
| `t`, `s`, `dt`, `ds`, `rate` | screen time, story time, their steps this frame (0 in a still), ds/dt |
| `idle` | seconds waited at gates, summed over all gates, never reset (0 in a still unless `--gw-idle`); while a gate holds, `t` and `s` stand still and `idle` runs |
| `beat`, `bu` | id of the beat and its progress 0..1 |
| `shot`, `st`, `su` | id of the shot, seconds since it began, its progress 0..1 (to the next shot, or T_HANDOVER) |
| `set_id` | `"hall"`, `"city"` or `"studio"`: the set on screen (NOT `set`: that is Object.set) |
| `hall_xf`, `win_xf` | hall-local -> world; the window frame of the set on screen -> world (the hall's in the hall and the studio) |
| `car` | Transform3D of the car's pivot frame in WORLD space: -Z nose, +Y up (the pivot is the speeder's BODY_PIVOT, 0.93 m above the car's floor line) |
| `car_v`, `car_k`, `car_space` | world velocity (m per story second); `{engine, lamps, hover, boost, damage}`; the space path.gd keyed this frame in |
| `cam` | this frame's camera as a WORLD pose `{space, origin, basis, f, pp}` (after shots.gd; a module may replace it, the director applies it after the modules) |
| `q` | quick-time results: id -> `{state: "pending"\|"hit"\|"miss", grade: 0..1, t: press time}` |
| `still`, `free_flight` | rendering a still; true after the hand-over (NOT `free`: that is Object.free) |
| `phase` | `"script"` until T_HANDOVER; `"grace"` (the speeder carries the car straight on with the hand-over velocity under its own camera and HUD: real motion, the director calls `vehicle.move_and_slide()` in every physics step while the vehicle's own physics and input are off, so the HUD shows the true speed and the car collides; a slide keeps its result, until the first flight key W S A D Q E Space (a Space already held at the hand-over does not count) or 40 px of mouse travel, at most 4 s); `"free"` (the speeder's own physics and input); `"ghost"` (no speeder built: the car cruises on in closed form under `Cam.chase`) |
| `hit(id)` | `q[id].state == "hit"` |

Scripts the director calls, in this order every frame (all loaded defensively: a script that is
missing or does not compile is skipped with one log line, the frame still renders):
1. `getaway/path.gd`: `static func car(s: float, q: Dictionary) -> Dictionary` returning
   `{space: "hall"|"world", xf: Transform3D, v: Vector3, k: Dictionary}`.
2. `getaway/shots.gd`: `static func pose(c) -> Dictionary` returning a pose
   `{space: "hall"|"world"|"win"|"car", origin, basis, f, pp}` built with the helpers of
   `getaway/cam.gd`: `Cam.hall(x, y, z, yaw, pitch, f, ppu, ppv, roll = 0)` / `Cam.hall_arr(a)`
   (= the casino's `--pose`), `Cam.style(x, y, z, yaw, pitch = 0)` (= the open world's
   `--pose`), `Cam.free_cam(x, y, z, yaw, pitch, vfov = 55, roll = 0)` (= main's `--cam`; NOT
   `Cam.free`: that is Object.free), `Cam.look(from, at, f = 1000, at_px = centre, pitch = 0,
   space = "world", roll = 0)` (yaw toward `at`, pp solved so `at` lands on `at_px`),
   `Cam.chase(car_xf)` (EXACTLY the pose `speeder/camera.gd` shows for a vehicle on that pivot
   frame after `_update_view(0, true)`: origin pivot + F.z 10.8 + F.y 3.1, basis F, f 1000,
   pp (836, 183.46); not modelled: its boom sweep against walls), `Cam.from_camera(camera)`,
   `Cam.diff(a, b) -> {pos, ang, lens}`, `Cam.mix(a, b, u)` /
   `Cam.ease_mix`, `Cam.shake(pose, t, amp)` (deterministic, amp in degrees), plus
   `Cam.apply(camera, pose)`, `Cam.to_world(pose, hall_xf, win_xf, car_xf)`,
   `Cam.project(pose, p)`, `Cam.parse(spec)`. Spaces: "win" = the window frame of the set on
   screen, "car" = the car's pivot frame.
3. The modules of `director.MODULES`, in this order: `car` `res://getaway/car/car.gd`, `cast`
   `res://getaway/cast/cast.gd`, `fx` `res://getaway/fx/fx.gd`, `ext` `res://getaway/ext/ext.gd`,
   `mood` `res://getaway/mood.gd`, `ui` `res://getaway/ui/ui.gd`. Each is a script with
   `func setup(d) -> void` (once, after the sets and the car mount exist; see EARLY below), `func update(c) -> void`
   (every frame) and optionally `func city_ready(d)` (once, when the city set exists and the
   module is set up: in real play's opening after the city build, in a one-step build right
   after setup if the city was built; never in a build without the city), `func warm(d)` (real play only, once, behind the cover
   before the warm-up frames: create and show every piece you will ever draw, so that Godot
   compiles its pipelines there and not in play; the director then draws one still frame at
   the start and middle of every shot, at every prompt, at the glass and at the hand-over with
   the speeder and its HUD, and calls `restart(d)` after them), `func release(d)` (at the
   hand-over) and `func restart(d)` (after `d.restart()` and after the warm-up). A module that extends Node is added as a child of the
   director (`mod_<id>`; it may have its own `_input` / `_process`); any other script is kept as
   a plain object. A missing file, a script that does not compile or one without `update` is
   skipped with one log line `[getaway] module X skipped: ...`. GDScript has no try / catch: a
   runtime error inside `update` aborts that call only (the others still run), but it is not
   detected; keep `update` simple.
   **EARLY (opt-in):** a module whose script declares `const EARLY := true` promises that its
   `setup(d)` works while `d.stage.city` is still null; real play sets it up before the city is
   built, so it is already in the opening's painting. Everything it does with the city goes into
   `city_ready(d)`. The other modules are set up after the city exists; until a module is set up
   the director calls nothing of it (a Node module joins the tree only at its setup). Stills and
   fixed-step runs set every module up in one step. `d.setups` counts the setups (once each).
   Today EARLY: `car`, `cast`, `fx`, `ui` (their own const; fx forwards `city_ready(d)` to its
   effects, and the glass builds its tower side there) and `mood` (the director's `EARLY_IDS`,
   until mood.gd says so itself: it draws S01's dark surround at the start time). `ext` is not
   EARLY (its owner decides). The cover picture (`d.cover_img`) is freed once play has started
   (a `--gw-real` test run keeps it as `d.cover_test`).
4. Then the camera is applied (`c.cam`, or the `--gw-cam` override, or the studio's own view).
   From `T_HANDOVER - 1.2 s` the director itself eases whatever `c.cam` is into
   `Cam.chase(c.car)` (smoothstep), so the hand-over never depends on shots.gd. The car pivot
   node is moved to `c.car` before the modules run (hidden in the studio).

**The opening (real play only; stills and fixed-step runs build in one step and show none of it).**
The wait for the city reads as a title over the opening picture, and play starts from that very
picture with no cut. `director._opening()`, in this order: (a) the dark card (`CARD_BG`) with the
small line THE GETAWAY, two frames; (b) only the hall, the car mount, the hall's props, the
modules loaded and the EARLY ones set up; (c) the live frame at the start time (the hall, frozen as
at that t in play) under the veil (the card's colour at `VEIL_A` 0.55) and the title, two frames
presented (more while main.gd's fade-in from black after a scene switch into the getaway still
darkens the frame, at most `PAINT_WAIT` frames: the cover must not keep that black), that picture grabbed exactly as presented (`d.cover_img`) and kept as the cover (an
opaque full-screen picture on the card's layer 107, pixel for pixel); (d) the city, the open
world's actors and the speeder in one blocking call (the last presented frame, the painting,
stays on the screen), the other modules set up, `city_ready(d)`; (e) the warm-up behind the
cover; (f) `_reset`, the cover dropped and the live frame at the start time drawn in the same
frame (the clock moves from the frame after); the veil fades out over `VEIL_FADE` 0.8 s and the
title over `TITLE_FADE` 1.6 s, pure functions of t (`d.veil_alpha(t)`, `d.title_alpha(t)`: a pause
holds them). After a Backspace restart the veil fades again (it softens the jump back to the
table), no title. `d.opening` is the phase (`card`, `painting`, `build`, `warm`, `""` in play),
`d.opening_log` the times. A module that is not EARLY is missing from the painting and appears in
the first live frame: it must draw nothing at the start time, or play starts with a pop (real
play checks it: the first live frame against the cover, mean under 1 of 255, under 1 % of the
pixels off by more than 8; today 0 and 0 %).
**The opening holds the scene keys.** `_opening()` and `_warm()` wait at awaits; a scene switch
then would remove the director in the middle of them (a key pressed during the blocking city build
is buffered and arrives in the warm-up). So from the first frame until play starts the scene menu
does not read input (`set_process_input(false)` on main.gd's menu) and the director's `_input`
eats the digit keys and M (`d.opening_keys` lists them, one log line each); both work again from
the first live frame. After every await the opening also returns if the director has left the
tree. `--gw-no-keylock` turns the hold off (only to show that the real-play check catches it).

**Leaving the scene.** The director's `_exit_tree` puts back what it changed globally (`Sim.frozen`,
`Sim.t`, `Sim.shot_mode`, Engine.time_scale, the physics tick rate, max physics steps per frame,
the mouse mode, `Builder.fog_params`); in real play the values the game had before the scene
(no shot mode, the clock running). The stage puts `Plan.tune["labels"]` back (the open world's lot
labels). Everything else of the getaway hangs under the director and goes with it.

**Gates and time.** A QTES entry of kind `"gate"` (t_close = t_open) holds the clock at t_open
while `d.q[id].state` is `"pending"`; `c.idle` runs meanwhile. Kind `"tap"` never holds. The ui
module sets `d.q[id] = {state, grade, t}` on a key. Ambient time: `Sim.t = SIM_T0 + s + idle`
while the hall is on screen, `SIM_T0 + s` on the city (the step happens at the cut, where
nothing shows it), free after the hand-over.

**The hand-over** (at T_HANDOVER, live only). The car's pose and velocity are taken from the path
at `s(T_HANDOVER)` and never asked for later; after it the vehicle carries the car (the grace
slides it on with that velocity; "ghost" alone moves in closed form, pose + velocity *
(t - T_HANDOVER)). The vehicle gets the car's pivot frame (`_flight_frame`,
`heading`, `rotation`, position), the velocity and the smallest speed limit that does not brake
it; the registered car body moves from `d.car_mount` to `vehicle.assembly` keeping its world
transform; the speeder's own body (`assembly/Model`) is hidden and its seated driver shown; the
slide is primed (the vehicle put one step back and slid onto the pose, so its real velocity, the
HUD's speed, is right in the first frame); the flight colliders are NOT refreshed again (they
follow the city's visibility since the cut, `stage.show_set`; only if that did not happen);
the mouse is captured; the speeder's camera and HUD wake (`controller._update_view(0, true)` and
`controller._update_hud()`: its `_process` starts only with the next frame); the modules get
`release(d)`; then the grace (see `phase`); the release into the speeder's own physics happens
in the next physics step with the velocity the slide left (no jump). Real play: a long frame
moves the scripted clock by at most `MAX_DT` 0.05 s (a hitch never jumps a window), and while
the scene menu (M) pauses the tree the clock, `idle` and `Sim.t` stand. `d.handover_log` holds what was measured in that frame
(`cam`: the jump between the last scripted camera and the speeder's, `body`, `release`).
`d.restart(t := 0.0)` puts everything back (the set of the shot at t, the car body on the mount,
the speeder hidden and parked, q cleared, idle 0); the key Backspace calls `d.restart(0)` after
the hand-over.

What a module may use on the director `d`: `d.world` (`.mats`, `.registry`,
`.new_builder(node, name)`), `d.look` (`.camera`, `.env`, `.post_mat`), `d.opts`, `d.stage`
(`.hall`, `.hall_regions` (the casino regions, direct children), `.hall_actors`, `.city`,
`.citygen`, `.studio`, `.fx_hall` for moving things in hall-local space, `.fx_world` (world,
always shown), `.hall_xf`, `.win_hall`, `.win_city` (world transforms), `.shown`,
`.show_set(name)`, `.place_hall(mode)`, `.set_xf(name)`, `.add_prop(...)`, `.reflection`,
`.hall_people`), `d.car_pivot` (world: the pivot frame) and `d.car_mount` (its child: model space
of the speeder's assembly, nose at -X, BODY_PIVOT at the pivot; the hero car hangs here),
`d.set_car_body(node)` (register the car's body, a Node3D in that model space: it hangs under
the mount until the hand-over and under the speeder's assembly after it; a newly registered body
replaces the one before, the stand-in registers itself), `d.car_body`, `d.standin` (the stand-in
car), `d.vehicle` (the speeder, WorldSpeeder; null in stills and in the studio), `d.controller` (its
camera and HUD, `speeder/camera.gd`), `d.phase`, `d.idle`, `d.auto`, `d.restart(t)`,
`d.t_handover()`, `d.handover_log`, `d.hit(id) -> bool`, `d.q`, `d.clock`
(`s_of`, `t_of`, `rate_at`), `d.c` (the context), `d.timeline` (the constants of timeline.gd),
`d.shot_at(t)`, `d.beat_at(t)`, `d.still`, `d.real` (a `--gw-real` run). (`d.captions` and
`d.bars` are gone with `--gw-captions` / `--gw-bars`: no bars, no caption boxes, section 12.5.)

Prop scripts (`--gw-prop`): `static func build(world, parent: Node3D, look: String) -> Node3D`;
build under `parent` (its own node, already placed and turned); return your node. The stand-in
car (`getaway/standin_car.gd`) is one, drawn in the car's model space: at yaw 0 its nose points
to -X.

Data in `getaway/timeline.gd`: `BEATS` `[id, t0, t1]`, `SHOTS` `[id, t0, set]`, `RATE`
`[t, rate]` (piecewise linear; `getaway/clock.gd`: s(0) = 0, closed form), `QTES` `[id, kind
("gate"|"tap"), key, t_open, t_close, hold_seconds, label]` (a gate has t_close = t_open; key:
the physical key's name for `OS.find_keycode_from_string`), `SIM_T0`, `T_GLASS` (the nose
reaches the glass), `T_HANDOVER`.

The city set is the whole open-world game: besides CityGen it holds what `openworld/scene.gd`
lists as ACTORS (figures; the speeder with its berths and flight colliders, live only: it adds about 6 s to the build) under
`stage.city/actors`, and the speeder's camera rig (`speeder/camera.gd`, as
`openworld/speeder/rig.gd` makes it) as `d.controller`, passive until the hand-over. Nothing of
the open world's screen furniture shows before it.

## 6. Tools (run from the worktree root; scratch renders in `screenshots/getaway_work/OWNER/`)
**Never start Godot yourself**: no editor, no exe, no `--headless`, never `--visible`. The user
plays fullscreen on this machine. Render only through `tools/shot.py` or the wrappers below.
**The render cap is shared with two other sessions: at most 8 Godot processes on the machine.**
Before every render: `tasklist | grep -ci godot`; if it prints more than 8, wait 20 s and look
again; render anyway after 5 minutes. One render at a time per agent. The wrappers do this
for you (`getaway/tools/gwrender.py`): since 2026-12-10 they take one of the machine's four
render slots through the queue all sessions share (`C:/code/darkdeco/screenshots/_tools/godot_slot.py`)
and end dead Godot processes of this checkout that are older than 30 minutes. For a raw
`tools/shot.py` call use the queue too:
`python C:/code/darkdeco/screenshots/_tools/godot_slot.py -- python tools/shot.py OUT.png ...`.
A render that hangs keeps two of the machine's eight places: never leave one behind (give
every call a timeout that fits, and check `tasklist` if a call of yours was cut off).
```
python getaway/tools/at.py 12.5 [26.6 ...] [--owner OWNER] [--out DIR] [--name PREFIX] [--extra=--gw-...]   # stills at screen times
python getaway/tools/sheet.py --times 0,3,6 | --from 26 --to 34 --n 12 [--cols 4] --out OUT.png [--title "..."] [--owner OWNER] [--extra=...]
python getaway/tools/post.py IMG OWNER "what it shows; what is still missing"           # captioned copy into the watch folder
python getaway/tools/live.py --from 50 --at 50,51,52,54 [--keys W@52.3-54] [--city flight] [--owner O] [--name N] [--extra=...]   # LIVE frames, one run
python getaway/tools/movie.py [--from 0] [--to END] [--fps 25] [--city flight|tower|lite|full|none] [--q all-hit|all-miss] [--name preview]   # THE FILM
python getaway/tools/film_sheet.py --name preview --list | --shots | --at T,T | --from T --to T [--every N|--n N] | --cut S16 | --frames A-B:STEP [--pair rough] [--crop u0,v0,u1,v1]   # sheets from a film's frames, no render
python getaway/tools/selftest.py [--city flight] [--extra=...]                              # the self-test
python getaway/tools/selftest.py --real                                                    # the second self-test: the real play path
python getaway/tools/realplay.py [--script default|gates] [--keys ...] [--snap ...] [--end T] [--open-keys PHASE:KEY,...|none] [--name N]   # REAL play, one run, checks + hitch tables
python getaway/tools/realplay.py --table LOG                                               # only the hitch tables of an earlier run
python getaway/tools/realplay.py --trip 10:5 | 32:1 | ho+5:5 [--name N]                     # leave at t (a digit key), check the other scene, come back, play the second entry
```
`at.py` writes `PREFIX_t<T>.png` plus the full Godot log `.log` into
`screenshots/getaway_work/OWNER/` (OWNER default `misc`) and prints the render time, t, s, beat,
shot, set and every SCRIPT ERROR / Parse Error from getaway files. `sheet.py` renders one still
per time (frames in `screenshots/getaway_work/OWNER/sheet_<name>/`) and labels every tile with
t, s, beat, shot, set and its render time. `post.py` writes
`C:/code/darkdeco/screenshots/getaway/OWNER_NN.png` (the main checkout, also from a worktree)
with the caption burned in under the picture; NN counts up per owner.
`live.py` plays the scene live (`--gw-live`, fixed step) from `--from` in ONE run and saves a
frame at each `--at` time (keys held with `--keys`), then a labelled sheet
`screenshots/getaway_work/OWNER/NAME_sheet.png`. Use it for anything that depends on play:
gates, the hand-over, free flight.
`movie.py` makes a FILM of the sequence: one fixed-step live run (`--gw-live=1/fps --gw-film`)
that saves every frame as JPG into `screenshots/getaway_work/movie/NAME/` (with `index.txt`: frame,
t, s, idle, phase, shot), then ffmpeg (H.264, yuv420p, BT.601 tagged, the height padded to 942)
into `C:/code/darkdeco/screenshots/getaway/NAME_NN.mp4`; it prints the path, the frame count and
the length. The gates hold as in play and open by themselves after 1 s (`--gw-auto`; the waiting
frames are in the film); each tap's key comes a third of a second into its window (`--tap`; keys
and times read from `timeline.gd`); `--q all-miss` presses none (`--gw-auto=miss`); END defaults to
T_HANDOVER + 4 with W held from 0.25 s after the hand-over; from t 0 the veil and title fade and the
first frame stands 1 s (`--hold`). `--city` defaults to `flight`, or `none` (the hall only) when
the film ends before T_GLASS. `--encode-only` re-encodes the frames of the last run. A film frame
equals the still at its t (the hall's ambient time needs `--gw-idle` = the film's idle there):
measured at t 8 and 19.54, film against the still saved as JPG: mean 0.00. Cost: it holds ONE
render slot for the whole run; measured on the hall (t 0-20, 552 frames): 116 s, 0.21 s per
frame. The whole sequence with `--city flight` (about 1450 frames) should take about 5-7 minutes
once it has a slot: give the shell call a timeout of 1800000 ms.
`--city flight` leaves out the press house (COURIER), VALMONT, the plaza and the Kreuzung, which
S18, S27 and S28 show: a film for looking at is made with `--city lite` (everything but the police
and the Mail Yard, both far out of sight).
`film_sheet.py` cuts contact sheets from a film's saved frames without rendering anything: the
shot list with frame ranges (`--list`), one tile per shot (`--shots`), frames at screen times
(`--at`), a strip (`--from --to` with `--every` or `--n`), both sides of a cut frame by frame
(`--cut S16`), frames by number (`--frames`; the frames a gate holds share one t), two films side
by side at the same t (`--pair rough`: hit against miss) and a crop for looking closely. It writes
`screenshots/getaway_work/OWNER/film_NAME_TAG.png` and prints the path.
`realplay.py` plays the scene on the REAL path (`--gw-real`): the opening (section 5), the
frame-delta clock, real key events. Its default script is built from
`timeline.gd` (never hard-coded): M at t 0.3 for 1 s (a pause during the opening's fade), F and W at the gates after a wait, T1 T2 T3 hit 0.2 s into their
windows, T4 missed, M twice between T2 and T3 (1.2 s of menu), W held in the grace, Backspace in
free flight, the hall again to t 1; scene keys in the opening (`--open-keys`, default
`card:1,painting:2,warm:3,warm:M`); snaps of the card, the cover, t 0 / 0.4 / 0.8 / 1.6, the gates, the hop, the glass, the dive,
the hand-over, free flight and the restart. It prints the checks (card, sets built once and modules set up once,
the opening: the painting stands behind the title while the city builds and play starts from it,
the first live frame is the cover (no pop: mean under 1, under 1 % of the pixels off by more
than 8, compared in the game), the opening holds the scene keys (no switch, no menu, play
starts), the fades as pure functions of t, the gates on
real keys, every tap window, the cut in one frame, no camera jump, the grace ends on W, the HUD
within 5 % of the car in the grace, Backspace into the hall with the veil again, M holds the clock (and the fade), no step back, no
SCRIPT ERROR; a run whose getaway is left without `--trip` fails at once), the cover against the first live frame from the PNGs (mean / largest pixel difference), then the hitch tables (the opening's phases apart): the machine's load (Godot processes at the start), mean /
median / worst frame time per beat, and every frame over 40 ms with what happened in it (frames
that save a PNG stall on the read-back: marked `snap`, left out). About 90 s with `--city flight`.
The hidden desktop is not the user's screen (no fullscreen, its own vsync, about 240 fps here):
judge frames against the run's own median.

**The self-test** (`python getaway/tools/selftest.py`, about 40 s with `--city flight`) prints one
line per check `[getaway-test] PASS|FAIL what: numbers`, then `GETAWAY SELFTEST PASS|FAIL`, and
exits 0 or 1. Run it before the lead commits. TO ADD CHECKS (every owner): put a script
`getaway/<your folder>/selftest*.gd` (or `getaway/selftest_<name>.gd`) with `func run(st) -> void`
(it may `await`); it runs after the spine's checks, in file-name order, after `st.d.restart(0)`.
`st` gives `st.d` (the director), `st.check(ok, what, numbers)`, `await st.tick(n)`,
`await st.seconds(x)`, `await st.until(callable, max_s)`, `st.press(key)`, `st.release(key)`,
`await st.tap(key)` (key: a name like "F" or a keycode), `st.restart(t)`, `st.info(text)`. The
spine's own checks and the helpers are in `getaway/selftest.gd`.

Render times measured: a hall still about 5.5 s, a studio still about 4 s, a city still with
`--gw-city=tower` about 13.5 s, with `full` about 57 s (52 s of it building the city).
Godot prints script errors into the shot log (`SCRIPT ERROR`, `Parse Error`): fix yours first.
Other owners work in the same worktree at the same time: their modules may be half done; judge
your own pixels. Use `--gw-mods=` to render without them.

## 7. The look (measured; every frame is judged against it)
1. Low key: median luma about 0.14, 95 % of pixels below 0.37.
2. Stone is blue-slate and teal: `#1e2c32`, `#223238`, `#283840`, recesses and every face that
   looks up or down `#10181d`, haze `#3c5764`. "Black" is `#0d141a`, never `#000000`. In the hall
   use the constants of `casino/regions/kit.gd`.
3. Amber only on things that give light: `#d08e4d`, hot `#f6c27a`, over-exposed `#ffd08a`,
   never white. Warm pixels stay under about 6 % of a frame.
4. Red only in the sky (and the poker felt). No red car, no red flash.
5. A dark proscenium: about a quarter of the frame near-black, most of it at the edges.
6. Layers: 5-7 flat depths, each a little lighter than the one in front, haze rising from below.
7. Flat paint: one tone per face plus at most a soft vertical ramp. No gloss, no texture, no
   outlines, no motion blur, no engine lights (`b.omni`, `b.spot`, SpotLight3D), no shadows.
8. Thin things are 1-2 px lines at their depth; nothing modelled is finer than that.
9. One warm focus per frame; halos are small and tight; never a round pool on a floor.
10. People are the game's rig only (`scripts/actors/person_rig.gd`), faceless, dark, simple
    hands. New poses go into `getaway/cast/poses.gd`; the rig file is not edited.

Painted light: `b.glow`, `b.glow_poly` (cones and beams, additive, per-vertex alpha),
`b.overlay_poly` (washes), in the hall `K.amber` and `K.light_shape`; outside `tower/light.gd`
(`Light.area`, `Light.lit`, `Light.stone`) and `tower/paint.gd` (`Paint.point`, `Paint.spill`).
A light must visibly fall on what stands next to it and end within a few metres.

Recipes for the new things (the lead's proposals unless marked):
- **Car**: 5-8 large closed solids; body near-black blue-slate (`#101617`..`#142528`, sampled
  from the cars in `tower/reference/concept_exterior.png` and `concept_service_dock.png`); top
  and fender rims one cool step lighter (`#344d53`); ONE thin warm chrome line; flat lamp lenses
  (core `#ffecb6`, rim `#dd933e`) with a small two-ring glow; the driver is the rig.
- **Head-lamp beams**: one additive `glow_poly` trapezoid per lamp, alpha about 0.5 at the lens
  falling to 0 within 15-25 m, cooling from `#d7a56b` to `#636a66`; a painted spill where a beam
  meets a wall, the floor or a person.
- **Glass**: flat convex shards, one tone each (`#283a46` / `#364c57`), a 1 px rim of amber on the
  edge that faces the light as the only glint; a few large shards, many small ones; one hot
  flare at the point of impact for about 0.3 s; cracks follow the sunburst's rays.
- **Sparks**: 1-2 px streaks, hot amber fading out, each lighting the stone beside it a little.
- **Speed**: thin pale streaks (`#6f8b93`) toward the vanishing point and lit slits passing as
  dashes. No blur.
- **Dust and haze**: flat veils (`overlay_poly`), teal outside, warm `#534237` in the hall.
- **The dive** looks straight down, so verticals converge; that breaks the usual lens rule on
  purpose. It must still be ONE vanishing point, no second one from camera roll during a hold,
  the far end the lightest teal, the wall a dark mass on one side, the car's lamps the one warm
  focus. The form gate fails such frames by construction; they are judged by eye.
- **On screen**: only the prompt line of section 11, in the speeder HUD's own look. No cinema
  bars, no rings or meters, no caption boxes, no score card: the user rejected a designed
  mock-up of those. At most one small title in deco capitals (`press/letters.gd` `shapes()`).
  No onomatopoeia, no halftone, no white flash. The user has rejected "overly large letters".

What gets a frame thrown away: grey or default-shaded boxes, faces lit by a lamp, bright or
saturated frames, many small modelled parts, anything that reads as a 3D render instead of the
painting. **Never post a grey blockout**: a first frame is already in final colours.

Gates (they are a floor, not a verdict; the user's own concepts fail them):
`python tools/style_check.py IMG`, `python openworld/tools/style_gate.py IMG` for city frames;
for hall frames compare luma grids with the casino concepts (`casino/tools/rail_mood.py` has
`grid()` / `luma()`). Verdicts come from blind judges and the user.

## 8. Who owns what (one owner per file; never edit another owner's file)
| owner | files | what |
|---|---|---|
| lead (the main session) | `getaway/DESIGN.md` | the brief, the calls, the order of work, commits |
| spine | `getaway/scene.gd`, `director.gd`, `stage.gd`, `clock.gd`, `cam.gd`, `ctx.gd`, `selftest*.gd`, `standin_car.gd`, `tools/*`, the two registry lines in `scripts/main.gd`, section 5 and 6 of this file | the scene, sets, clock, camera math, module loop, hand-over, self-test, tools |
| path | `getaway/path.gd`, `notes/path.md` | where the car is at every story second, in the hall and outside; clearances and collision check |
| shots | `getaway/shots.gd`, `getaway/timeline.gd`, `notes/shots.md` | the cameras, the cuts, the rate keys |
| car | `getaway/car/*` (concept stage: one builder per file `concept_a.gd`, `concept_b.gd`, `concept_c.gd`) | the hero car, its driver seat, lamps, beams, turbines, damage |
| hall set | `getaway/hall/*` (regions built with the casino kit) | the wall, stone frame, reveal and doors of the new window in the recess (not its glass), what is seen through it, the plinth, anything new the hall needs |
| glass | `getaway/window_plan.gd`, `getaway/fx/fx.gd` (only a dispatcher that loads the effect files next to it), `getaway/fx/glass*` | the window's shape as data; every pane and glazing bar intact, cracked and broken; shards, flare and dust of the break, from inside and outside |
| cast | `getaway/cast/*` | poses and people: the detective, the house men, guests, players, the terrace figures |
| fx | the other files of `getaway/fx/`, one file per effect (`cards.gd`, `sparks.gd`, `streaks.gd`, ...) | cards and chips, sparks, speed streaks, dust |
| outside | `getaway/ext/*` | the hole and its glow on the tower, anything added on the tower or in the canyon, the train's timing |
| ui | `getaway/ui/*`, the `QTES` list in `getaway/timeline.gd` (until the shots owner takes that file over) | the prompt line and its input (section 11), the title |

Need something in a file you do not own? Work around it locally and write it into your notes
(`getaway/notes/<owner>.md`), with the exact lines you want. Files outside `getaway/` are not
edited, with two allowed exceptions that need a before / after render proving the casino or
tower scene is unchanged: a default-off hook in `casino/regions/arch.gd` so that the recess wall
can have a real window opening, and nothing else without the lead.
Agents do not commit; the lead commits at checkpoints. Godot's `.uid` files are committed.

## 9. Posting frames for the user (mandatory)
The watch folder is `C:/code/darkdeco/screenshots/getaway/` (in the main checkout, git-ignored).
Post with `getaway/tools/post.py`; it writes `OWNER_NN.png` with your caption on it. Post your
first frame within your first three renders, then at least every second render that changed the
picture. Say in the caption what is still missing. Look at every frame you post (read the PNG)
before you go on, and compare it with `reference/concept.jpg` or the casino concept: if it reads
as a 3D model and not the painting, fix that before anything else.

## 10. Checks before the lead commits a part
- No script errors from your files; the scene still renders at t = 0, T_GLASS and T_HANDOVER.
- Your part renders the same as a still and inside a sheet (purity), and under slow motion.
- Hall frames: nothing unbuilt shows (`--extra=--gap-color=#ff00ff --hide=backstop` on a copy).
- City frames: the car's path keeps 3.2 m from every flight collider (the path owner's check).
- `python getaway/tools/selftest.py` (once it exists) prints PASS for every line.

## 11. Prompts (after the user's correction; replaces the look, the keys and the grading of `notes/qte.md`)
The user's words are in section 1. The lead's reading: the player gets the game's ordinary
interaction line at the moment the figure would act, with the key the game already uses for
that, and nothing else.

- **The line** is the speeder HUD's own prompt (`speeder/hud.gd`, `_panel` and `_label`): a dark
  panel `Color(0.025, 0.04, 0.05, 0.88)` with a 2 px left border `#526b72`, amber text `#f6c27a`
  18 px, font Avenir Next / Arial, bottom centre (offsets top -188, bottom -144, at most 740
  wide), canvas layer 105. Text is `KEY · Verb` in German, as the game writes "F · Einsteigen".
  After the hand-over the speeder's own HUD shows its own line in the same place.
- **Keys are the flight model's**: F interacts, W is the throttle, E lifts (Q sinks), A and D
  roll, Space brakes.

| id | kind | line | when | with the key | without the key |
|---|---|---|---|---|---|
| G1 | gate | `F · Motor starten` | he sits in the car, the house men are on the stairs | turbines spin up, lamps on | the scene waits (the men come to the foot of the stairs and stop there) |
| G2 | gate | `W · Gas geben` | the engine runs | the car leaves the plinth | the scene waits, the engine idling |
| T1 | tap | `E · Hochziehen` | charging the dais | a clean hop over the poker table | a late, low hop: chairs fly, the chandelier's lowest tier is clipped |
| T2 | tap | `D · Ausweichen` | the dive, the pier head at y 400 comes up | a clean roll past it | a scrape with sparks, one lamp dies |
| T3 | tap | `D · Ausweichen` | the dive, the pier head at y 304 | a clean roll past it | a scrape with sparks |
| T4 | tap | `E · Abfangen` | the bottom of the dive | a clean pull-out through the viaduct opening | a late pull-out that scrapes the opening's edge |

- Both dodges are D: on the real path the car dives with the wall on its left and passes both
  pier heads to its right, away from the wall (section 12).
- Nothing is asked at the glass: the break is to be watched.
- A tap needs a fresh press inside its window; a key that is already down does not count.
  Wrong keys do nothing. Time may slow while a tap's line is up (rate keys of the timeline);
  it never stops.
- `--gw-auto`: gates open by themselves after one second and every tap hits (watch mode,
  tests, and whenever the ui module is not loaded, so that the scene can never hang).
- Open: whether a timed line should show how long it stays (a hairline under the text that
  runs out). Both variants go to the user on real frames.

## 12. Decisions after the specs (lead; where the notes disagree this section wins, then `notes/path.md` for geometry and story time, then `notes/shots.md` for cameras)
1. **The route is the path notes'.** Display spot, the hop, the climb to the glass above the
   doors (window y 4.3..5.9), the terrace, the dive with the nose down, the ROOF TO THE EAST and
   the wall on the car's left, both dodges away from the wall, the pull-out heading a little
   south of east through viaduct opening 2 at about (36.7, 251, d 2.1), left past the canyon
   tower N2, east along d 16..20, the hand-over at about (196, 276, d 20) with about 40 m/s.
   The shots notes' own route (under the viaduct at (-1, 249, z 25), hand-over at (110, 284,
   z 12), roof to the south and the wall at the bottom of the frame) is void: its cameras are
   re-fitted to the real path, most of them keyed relative to the car.
2. **One time base.** The path is keyed in story seconds and exports its events as data
   (`Path.EVENTS`: ignite, launch, take-off, apex, landing, glass, rail, tip, dodge 1, dodge 2,
   lowest, viaduct, hand-over). The timeline's rate keys start from the path notes' list; cuts,
   prompt times, T_GLASS and T_HANDOVER are placed on those events through the clock, and
   `--gw-info` prints every event in t and s so that a mismatch shows.
3. **Prompts**: section 11; both dodges are D.
4. **The display spot** is (4.0, 0, -26.5) (it keeps the car inside the entry frame); the path
   owner fixes the heading.
5. **No cinema bars, no caption boxes** (the user's correction on the mock-up; the storyboard
   sheets still show them and the old prompts: ignore those). One title, THE GETAWAY, on the
   wide painting stays as a proposal.
6. **The glass beat is built as the match cut first** (storyboard S15 / S16: the same window
   outline on the same pixels from inside and outside). The single shot through the glass is a
   later stretch.
7. **The pull-out flies through the scene-1 painting** (`style:0,249.2,137,0,0`), the car
   going through opening 2 while the train is above it. The shared train is only drawn on a
   short span and appears whole: the outside owner solves that inside `getaway/ext/` (timing,
   or an own stand-in for the unseen stretch), never by editing the shared train.
8. **The players leave the table when the engine starts**, so the hop only has to clear the
   chairs, the table and the chandelier (0.38 m under its lowest pendant: keep it that tight).
9. **Hall facts corrected by the path notes**: the recess is x -6.09..7.21 (not -9..10); the
   great arch springs at 8.55 on the right and is clear below 1.6 m only from x -5.76 to 6.08.
   The far zone needs a south wall at d 65.1 for the reverse view S14, and two specks of
   unbuilt area are to be patched (poses in `notes/shots.md`).
10. **Camera spaces**: `win` and `car` exist in `cam.gd`; `carh` (the car's position and heading
    only, no pitch or roll, so the hall never tilts) is computed inside `shots.gd`.
11. **After the hand-over the director lets the car cruise straight on for up to 4 s** until
    the first flight key. The path's collision check covers that line too.
12. **Fit for the planned high line** (agreed with the city-pass session on 2026-12-09; its
    plan is a proposal the user has not approved yet: `screenshots/citypass/RAIL.html` in the
    main checkout). It keeps the arcade from pier -3 to pier 2, removes everything east of pier
    2 and lays a curve from there: radius 125 m from (25.3, d -8.3) to (94.6, d 12.7), then
    radius 55 m north into the E|F canyon, deck top y 262.4. That curve lies on the route's
    line east of the opening. So the route is to work in both worlds: through the first span
    east of pier 2 as planned (that opening stays), then a steep climb, crossing x 60..125 at
    y 272 or higher (nothing of the line will stand above y 268 there), east at y 272..276 to
    the hand-over. Its train will run on a timetable that is a pure function of `Sim.t`, both
    ways, and no longer appears whole; until it exists the getaway hides today's pop-in itself.
    STATUS (2026-12-10): DONE in `path.gd` (`notes/path.md` A.8). Only the stretch after the
    viaduct opening changed (story s 34.607 to the hand-over; the hand-over point, velocity and
    time are the same). The car climbs 25 m in a hard banked turn (peak 6.1 g at s 35.40, nose up
    35 degrees, bank -70 then +70 degrees between s 35.6 and 36.3), crosses the planned line at
    x 87..115 at y 275..276 and is level again by s 37.3. The city-pass session accepted: nothing
    above y 268 and no mast, signal, gantry or wire over x 80..125; the first span east of pier 2
    built as today's arcade continued. The last scripted shot must be re-fitted to this climb
    (section 13).

## 13. State on 2026-12-10 and round 3 (lead; this section wins over older text where they differ)
**Built and committed on branch `casino-getaway`:** the spine (director, stage, clock, the real play
path, the opening), the route with its new last stretch (decision 12), the hall set and its great
window (the night city in depth behind translucent glass, `hall/night_city.gd`), the people, the
glass break, 27 shots, the hero car (a 1930s teardrop roadster; `notes/car.md`), the small effects
(cards, sparks, streaks, spill; all five listed in `fx/fx.gd`), the prompts. The module `ext`
(`getaway/ext/ext.gd`) does not exist yet.

**More calls of the lead, not confirmed by the user:** the car is the teardrop roadster (the three
concept files stay until the user has seen it); the title THE GETAWAY shows twice (small on the
opening picture, and in the sky of the wide painting S18); the driver's face is dark in every
frame; there is no sound; the opening picture stands for as long as the city builds.

**The dive was cut again.** Three treatments competed, two blind judges scored them, and the cut
merged from them is `getaway/lab/dive_final.gd` (+ `dive_final_paint.gd`, notes `dive_final.md`,
board `C:/code/darkdeco/screenshots/getaway/dive_01.png`). Round 3 ports it into the real cameras
and then the lab folder goes. The shot ids from t 32.0 on are from now on:

| id | name | t0 | what | was |
|---|---|---|---|---|
| S19 | BRINK | 32.00 | side-on from the west: over the rail, it tips, the broken arch window | S19 |
| S20 | DROP | 33.30 | held over the terrace edge: it falls away down the face | S20 |
| S21 | NOSE1 | 34.25 | from ahead of the nose back up at him: the lamps, the red sky | new |
| S22 | FALL1 | 35.20 | over his shoulder straight down the fall, tooth 1 under the nose; T2 | S21 |
| S23 | LEDGE | 37.85 | the stepped pier heads in profile, the clock tower, the red sky | S22 |
| S24 | FALL2 | 39.30 | down the fall again, tooth 2; T3 | S23 |
| S25 | NOSE2 | 40.92 | from the nose: dodge 2, T4, the pull-out begins | S24 |
| S26 | the pull-up chase | 43.30 | the world swings round the car | S25 |
| S27 | scene 1 | 45.60 | the reference painting: the car through opening 2 under the train | S26 |
| S28 | the hand-over | 47.10 | into the speeder's own chase camera | S27 |

**What the two judges still missed in every treatment** (their words, shortened):
- No frame shows a ledge coming and then the car jinking past it. "The quick-time cause and effect
  (the threat, the tap, the near miss with a scrape of sparks) is never on screen, and the second
  dodge is the weakest beat on every board."
- "None shows which way to dodge": the ledge plainly in the car's path with a clear open side.
- "None shows the ground rushing up: the street and the viaduct below never grow over the 230 m,
  so the fall has speed but no end, and the pull-out does not yet show the viaduct it threads."
- No frame holds the whole tower, the car and the street or viaduct below at once.
- "None keeps the casino tower's own face identifiable on the way down (all three show generic
  piers)"; "the ledges are never drawn as readable deco forms, so they do not look dangerous".
- Painting and speed are never in one frame (red sky, signs and lit strips with the car big,
  nose down and streaking). The down-the-fall frames are "one teal radial burst with two or three
  depths, not five to seven".
- "No board shows what a missed tap looks like."
- The prompt needs "a fixed calm band that the cameras compose around" (frame px u 466..1206,
  v 740..800): no car, beam or figure under it while a line is up.
- The car from the belly side is "a black lozenge with a flame, not a car"; close up its grille
  and lamp bloom "lean toward a model on a backdrop"; the driver close up goes "glossy and
  pale-faced".

**Round 3 owners** (this table replaces section 8's for this round; one owner per file or per
named part of a file):

| owner | files | task in one line |
|---|---|---|
| port | `shots.gd` (S19 on), `timeline.gd` (SHOTS from S19), `mood.gd` (grade, haze and frame of S19..S25), `getaway/ext/*` (new), the label rows of `tools/shots_board.py`; runs first, camout and outside start when it is done | the lab's cut moved into the real cameras under the ids above, pixel for pixel |
| camout | after the port: `shots.gd` (S19 on), `timeline.gd` (SHOTS from S19, RATE from t 32, T2..T4), `mood.gd` (its shots' entries), `notes/shots.md` (its part) | the dive, the pull-out and the hand-over as cameras: the judges' list, the new last stretch |
| outside | after the port: `getaway/ext/*`, `fx/sparks.gd`, `fx/streaks*.gd`, `fx/spill.gd`, `notes/fx_out.md` | what stands and flies outside: depth below the fall, the teeth as deco forms, the viaduct and its train, sparks and streaks |
| camin | `shots.gd` (S01..S18), `timeline.gd` (SHOTS to S18, RATE before t 32, G1 G2 T1), `mood.gd` (S01's surround, the title, S01..S18), `notes/shots.md` (its part) | the hall and the glass beat as cameras |
| inside | `getaway/hall/*`, `fx/cards.gd`, `fx/glass*` (the hall side only; never the break's motion or the outside view), `notes/fx_hall.md` | the hall set's defects, the cards |
| cast | `getaway/cast/*`, `notes/cast.md` (new) | the people: hard points on the final car, one driver, a dark face, the dodges in his body |
| car | `getaway/car/*`, `notes/car.md` | the car from every side the cameras now see it; its light |
| spine | `director.gd`, `stage.gd`, `cam.gd`, `ctx.gd`, `clock.gd`, `selftest*.gd`, `tools/*`, `ui/*`, sections 5 and 6 of this file, `notes/spine.md`; this round also `fx/fx.gd` and the setup of `fx/glass.gd` (the city side into `city_ready`) | the film mode and the preview tool, every module in the opening picture, the open nits |

**Files with two owners** (`shots.gd`, `timeline.gd`, `mood.gd`, `notes/shots.md`, `fx/glass.gd`): change them only with small
exact replacements (the Edit tool), never by writing the whole file, and only inside your own
rows and branches; the other owner is editing the same file at the same time. A helper both
need is added once, at the end of the file, by whoever needs it first.

**The blackboard.** The builders of one round cannot talk to each other; they share
`getaway/notes/board.md` (append only): what others must know from you, what you need from them.
