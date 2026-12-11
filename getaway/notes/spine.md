# Spine notes (remarks for the lead and the next spine agent)

## Round 3 (2026-12-10)
- **The film** `python getaway/tools/movie.py` (DESIGN.md section 6): director flags `--gw-film=DIR`,
  `--gw-film-end=T`, `--gw-film-q`, `--gw-film-veil`, and `--gw-auto=miss`. Every tick's frame is
  saved (the clock and the speeder stand while it saves), so the clock moves exactly 1/fps per
  frame; at a gate `idle` moves instead. Proof on the hall, t 0-20 at 25 fps: 552 frames, 116 s
  (0.21 s a frame), film 577 frames = 23.08 s with the 1 s hold (`hall20_01.mp4` in the watch
  folder, frames posted as spine_09). Film frame vs still at t 8 and t 19.54 (`--gw-idle=2.02`):
  mean 0.00 once the still is put through the same JPG; the raw difference is only the JPG.
  Times off the frame grid: the gates sit at 12.9 / 16.9, a 25 fps grid from 0 reaches them in a
  part step, so after the gates the frames lie at x.x2 / x.x6 and idle ends at 2.02 (correct: the
  clock still moves 0.04 per frame). ffmpeg: the JPGs' full range to video range, BT.601 tags
  (the BT.709 conversion decoded 3 levels darker); the height padded 941 -> 942.
- **EARLY**: ui and fx now say `const EARLY := true` (the car too, by its owner); fx forwards
  `city_ready(d)`; glass builds its tower side in `city_ready` (and `_tube()` for GLASS_TUBE).
  mood still goes through `EARLY_IDS` (mood.gd has no const yet). ext is not EARLY.
- **Prompt line**: the key ends it at once (FLASH 0.08 s: bright, fading out, 2 frames at 25 fps);
  a tap fades in over 0.12 s, a miss out over 0.25 s; at a holding gate the text breathes toward
  HOT with c.idle (BREATHE 0.45, period 1.8 s; 0 in a still). ui `_process` / `_input` do nothing
  in a fixed-step run's process frames / the opening. The panel is NOT offset: measured in the
  film and in real play, panel x 466..1206 (centre 836), text 770..901 (centre 835.5); the 2 px
  rim on its left only is what reads as a shift. Variant B (`--gw-prompt-bar=1`, the hairline)
  stays off by default; both posted side by side for the user.
- **Nits**: the cover picture is freed when play starts (`d.cover_img = null`; a real test run
  keeps `d.cover_test`; realplay checks it). realplay's snap names have three decimals
  (`NAME_t012.900.png`, first live frame `_t000.000.png`). The warm-up, shots_events.py,
  shots_board.py (shot list) and sheet.py take the shots from timeline.gd; nothing of mine names
  the last shot. shots_board.py's CITY map has no S28 (defaults to full; port's rows).

## Fourth shift, fix round (2026-12-10, after the checker)
- **No pop when play starts.** `mood` is EARLY now through the director's `EARLY_IDS := ["mood"]`
  (mood.gd is the shots owner's file; the id can go once it says `const EARLY := true` itself).
  The painting has S01's dark surround; cover vs first live frame: mean 0.000, max 0, 0 % (was
  15.3 / 72 / 62.6 %). realplay.gd now FAILS on it ("the first live frame is the cover": the
  first live frame read back in the game and compared with `d.cover_img`, every 2nd pixel, mean
  under 1, under 1 % of the pixels off by more than 8).
- **A second pop it found: arriving by a scene switch.** main.gd fades in from black over 0.63 s
  when a scene is entered by a switch (the menu, a digit): the painting was grabbed inside that
  fade, so the cover was much darker than play (second entry of a trip: mean 13.5, 100 %). The
  opening now presents painting frames until main's fade is at 0 (`_arrival_fade()`, at most
  `PAINT_WAIT` 120 frames; measured 89 frames, about 0.4 s) and only then grabs the cover.
  `opening_log` has `fade_frames` / `fade_a`. After: 0.000 on both entries of a trip.
- **The opening holds the scene keys.** Reproduced first with `--gw-no-keylock`: a digit in the
  warm-up switched to undercity, `_warm()` resumed outside the tree (SCRIPT ERROR get_tree() null,
  vehicle.gd direct_space_state null) and no verdict. Now the scene menu's input is off from the
  first frame until play starts and the director's `_input` eats digits and M (`opening_keys`,
  one log line each); after each await the opening returns if the director left the tree.
  realplay `--gw-open-keys` / `realplay.py --open-keys` (default `card:1,painting:2,warm:3,warm:M`,
  so both real-play runs test it); a run whose getaway is left without a trip FAILS at once.

## State after the fourth shift (2026-12-10)
- **The opening (real play).** `director._opening()`: card (2 frames) -> hall + car mount + hall
  props + EARLY modules -> the live frame at the start time under the veil (CARD_BG at 0.55) and
  the title, 2 frames, grabbed as presented (`d.cover_img`) and shown as an opaque TextureRect on
  layer 107 -> the city, the open-world actors, the speeder, the other modules, `city_ready(d)` ->
  the warm-up behind the cover -> `_reset`, the cover dropped and the frame at the start time
  drawn in the same frame (`_hold`: the clock moves from the frame after) -> veil fades over
  0.8 s, title over 1.6 s (`veil_alpha(t)`, `title_alpha(t)`). Backspace: the veil again, no title.
  Measured (flight city, 8-10 Godot processes): the painting stands 1.1 s after start, the city
  and the late modules take 11.7 s behind it, the warm-up 0.34-0.55 s, play at 13.4 s.
- **Cover against the first live frame:** with only EARLY modules (`--gw-mods=cast`) identical
  (mean 0.000, max 0). With every module: mean 15.3, max 72, 62.6 % of the pixels differ by more
  than 8: the whole frame is the S01 dark surround of `mood` (wash + screen frame + grade), which
  is set up only after the city. The car is not in the S01 frame.
- **What each module needs to become EARLY** (their owners; none edited by the spine):
  - `mood` (shots): only `const EARLY := true` (setup uses stage.fx_hall and a canvas layer, no
    city). Done meanwhile by the director's `EARLY_IDS` (fix round above).
  - `car` (car): only `const EARLY := true` (setup uses d.car_mount, d.world, d.clock). Not in
    the t 0 frame, but the stand-in is swapped for the hero car at play start otherwise.
  - `ui` (ui): only `const EARLY := true` (setup reads the timeline, makes the prompt line; its
    _process / _input already ignore d == null). Nothing shows at t 0.
  - `fx` (glass / fx): `const EARLY := true` in fx/fx.gd plus a `city_ready(d)` there that
    forwards to the effects; glass.gd setup builds the city side `if d.stage.city != null`
    (lines 55-56): move `_make_side("city", d.stage.fx_world, d.stage.win_city)` and the
    GLASS_TUBE uniforms for that side into `city_ready(d)`. sparks / spill / streaks / cards use
    fx_world / fx_hall only.
- **--hide / --only** for the hall in `stage.build_hall` (casino names; getaway hall files as
  `gw_<file>` or `<file>`): a region left out is not built. `getaway/hall/zz_hide.gd` deleted.
- **Leaving and coming back** (`realplay.py --trip T:KEY`): tested at t 10 (hall, to casino),
  t 32 (dive slow motion, to speeder) and 5 s after the hand-over (free flight, to casino); the
  second entry of the run plays the default script and passes every check. `_saved` in real
  play holds the game's values (not frozen, no shot mode). The stage puts `Plan.tune["labels"]`
  back (it was left off for the open world after a getaway).
- realplay checks added: the opening (painting before the city, cover over every warm frame,
  first live frame at the start with veil 0.55 / title 1), the fades as pure functions of t,
  M during the fade holds it, the veil after Backspace, sets built once / modules set up once
  (`stage.built`, `d.setups`), the trip checks. The hitch table tags a read-back one row late
  (the snap asked for in the opening's last tick) as `snap`.

## State after the third shift (2026-12-10)
- **The real play path is tested unseen.** `--gw-real` (inside a tools/shot.py run) takes the
  game's own path: Sim.shot_mode off, the title card, the build behind it, the warm-up, the clock
  moved by `director._process` with the real frame delta (time scale 1, 60 physics ticks/s), real
  InputEventKey events. `getaway/tools/realplay.gd` plays the player and checks;
  `getaway/tools/realplay.py` wraps it (render cap, checks, hitch tables), its default script is
  built from `timeline.gd`. `python getaway/tools/selftest.py --real` = the second self-test
  (about 90 s, 17 checks + no SCRIPT ERROR). The fixed-step self-test has 26 checks (+ (g)).
- **Differences found between the real path and the fixed-step path, all fixed in the real path:**
  1. The first live frame after the build had a 128 ms delta, the second 122 ms (the hall's
     pipelines compiling): the clock jumped 0.25 s at the start. Now: `MAX_DT` 0.05 s clamps the
     scripted clock per frame, and the warm-up behind the title card (63 still frames, 0.4 s)
     compiles everything before the first live frame. After: no frame over 17 ms from t 0 on.
  2. The HUD showed 0 km/h for the whole grace (get_real_velocity is only set by move_and_slide)
     AND showed stale text in the hand-over frame itself (the speeder camera's set_process(true)
     inside a frame starts its _process only with the next one). Now: the grace is real motion
     (director `_grace_move`: `vehicle.move_and_slide()` each physics step), the slide is primed
     at the hand-over (one step back, slid onto the pose; the step is the PROCESS delta when it
     runs in _process: move_and_slide uses that outside a physics frame), and the director calls
     `controller._update_hud()` at the hand-over. Measured: HUD 144 km/h vs car 144.4 from the
     first frame, worst 0.3 %.
  3. The release into the speeder's physics was done inside _process in real play and carried
     on in closed form until the vehicle's physics stepped (a possible jump after a collision in
     the grace). Now the release happens in the director's physics step (before the vehicle's)
     with the velocity the slide left; the closed-form carry is gone.
  4. The real-play driver itself: keys must be recorded before they are sent (Backspace restarts
     and M pauses synchronously inside Input.flush_buffered_events).
- **Hitches (this machine, hidden desktop, about 240 fps, 6-12 Godot processes running):** see the
  report tables; after the fixes no frame over 40 ms between t 0 and 5 s after the hand-over
  except the frames that save a PNG (a read-back stall of about 135 ms, tagged `snap`). The cut
  to the city (show_set 0.7 ms, colliders 0.1 ms) and the hand-over (director 3.5 ms, colliders
  not refreshed) are below a normal frame. Left: `mod fx` costs 5-6 ms in the frame of every key
  press (glass / cards rebuild on a q change? fx owner) and on the restart.
- The flight colliders: `collision.refresh()` costs 0.1-0.3 ms when nothing is new (it only sets
  layers and transforms), so it stays at every set switch; at the hand-over it is skipped when the
  city has been shown since (`stage.colliders_for`).
- `--gw-cam` accepts `win:` / `car:` / `carh:` (eight or nine numbers as `hall:`; the shot's set
  is shown). `Cam.heading_xf(car_xf)`. `--gw-captions` / `--gw-bars` / `d.captions` / `d.bars`
  are removed (nothing read them). Module `mood` (res://getaway/mood.gd) is loaded after `ext`,
  before `ui`. Optional module hook `warm(d)`.
- A still must stay at its time: the director prints `[getaway] STILL MOVED ...` once if `t`
  changes during a still (not in the warm-up). None seen since the lead's fix.

## Workarounds for code outside getaway/ (no file outside getaway/ was edited)
- `tools/shot.py` / `scripts/main.gd` count PROCESS frames for the shot and quit; a live or real
  run erases `opts["shot"]` (main's opts dictionary, shared by reference) in the director's setup
  before its first await, and saves the PNGs itself. Hook wanted in scripts/main.gd `_ready`:
  ```
  if opts.has("shot") and not (rig != null and rig.has_method("takes_shot") and rig.takes_shot()):
      _take_shot.call_deferred()
  ```
- `speeder/camera.gd` setup() captures the mouse: the director restores the mouse mode after it.
- speeder/camera.gd: a controller woken by `set_process(true)` inside a frame shows its old HUD
  text for that frame; the director calls `controller._update_hud()` itself. Hook wanted: a public
  `controller.wake()` = `_update_view(0, true)` + `_update_hud()`.
- The vehicle is driven from outside (`_flight_frame`, `_flight_ready`, `heading`,
  `_visual_pitch`, `_visual_bank`, `roll`, `_steering_idle`, `_update_visual`, `move_and_slide`
  in the grace): a hook trio in speeder/actors/vehicle.gd would make this safe against renames:
  ```
  func set_scripted(on: bool) -> void      # physics + input off / on, state Flight
  func place(pivot_xf: Transform3D) -> void
  func release(velocity: Vector3) -> void  # aim, limit, steering idle, physics on
  ```
- The HUD's telemetry text is parsed by the checks (`hud._telemetry.text`, "%.0f km/h ..."):
  hook wanted in speeder/hud.gd: `var shown_speed := 0.0` set in `refresh()`.
- In Flight state the speeder's assembly bobs 3.2 cm with Sim.t (vehicle.gd `_update_visual`):
  the body keeps its world transform at the reparent, its offset in the assembly is that frame's
  bob (measured 1.4-2.9 cm), permanently.

## Not done / not tested
- The user's real screen: fullscreen, his monitor's vsync and refresh, a focused window, a real
  mouse (40 px of travel ends the grace; mouse steering). The hidden desktop renders at about
  240 fps with no compositor; a slower machine or 60 Hz vsync is not measured.
- Leaving with a digit key during the sequence and coming back through the menu: tested (fourth
  shift). Keys in the opening (card, painting, warm-up) are held off and tested (fix round).
  Not tested: leaving with the menu while the menu itself paused the getaway; a click on the
  (closed) menu during the opening. Esc quits (not tested on purpose, also not in the opening).
- In the trip test the other scene runs under a shot run (main.gd puts it in shot mode during
  its _ready; the driver undoes it right after): actors that read Sim.shot_mode in their setup
  saw it on.
- The grace colliding with something (the route is clear; a collision in the grace is untested).
- The speeder camera's boom sweep is not in `Cam.chase` (a wall within 10.8 m behind the car at
  T_HANDOVER would make the camera jump in): not on today's route.
- `place_hall("tower")` untested; the ghost phase (no home berth) not reached in any run.
- `--gw-real` with `--gw-city=full`: see the fourth shift's report (run once end to end).
- The prompt panel looks offset to the left of its text in the real-play frames (ui owner).
