# Spine notes (remarks for the lead and the next spine agent)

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
- Leaving with a digit key or the menu (scene switch) during the sequence: `_exit_tree` restores
  the globals, never run. Esc quits (not tested on purpose).
- The grace colliding with something (the route is clear; a collision in the grace is untested).
- The speeder camera's boom sweep is not in `Cam.chase` (a wall within 10.8 m behind the car at
  T_HANDOVER would make the camera jump in): not on today's route.
- `place_hall("tower")` untested; the ghost phase (no home berth) not reached in any run.
- `--gw-real` with `--gw-city=full` (about 40 s more build behind the card) not run this shift.
- The prompt panel looks offset to the left of its text in the real-play frames (ui owner).
