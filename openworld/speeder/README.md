# Speeder in the city (scene 7)

Start with **7** or `--scene=openworld`. The detective stands beside the parked
speeder on the MERIDIAN forecourt, just before the bridge with the large central
opening toward THE COURIER. The parking position leaves the portal axis and routes
clear. **The flight physics is identical to scene 1**, including full rolls,
full pitch loops, idle self-righting and the agile acceleration/steering. The city vehicle
inherits the same controller; only parking, landing and collision surroundings differ.

| Input | Flying | Walking |
|---|---|---|
| F | Land / dock / exit when parked | Enter near either side of the speeder |
| Space | Brake; leave an edge hover berth with a fresh press | — |
| Mouse | Local yaw / pitch; full loops and inverted pull-up | Orbit camera |
| Wheel up / down | Raise / lower the speed limit (5–350 km/h) | — |
| V | Switch chase / first-person cockpit camera | — |
| Hold right mouse | Look around without changing mouse steering; release to recenter | Release/capture mouse |
| W / S | Forward / brake then slow reverse | Walk |
| A / D | Full rolls; quiet attitude input recovers upright, even under thrust | Walk sideways |
| Left / right arrows | Strafe | Walk sideways |
| Q / E | Descend / climb | — |
| Shift | — | Run |
| R | Return to MERIDIAN, standing beside the speeder | Same |
| Tab | Release/capture mouse; brakes while released | Release/capture mouse |
| F3 / M | Hints / scene menu | Same |

The mouse wheel selects a **5–350 km/h** speed limit, starting at **125 km/h**.
Wheel up raises the limit; wheel down lowers it, with finer steps near landing speed.
The HUD shows current speed and the chosen limit separately. W still provides thrust;
scrolling alone does not accelerate. Lowering the limit slows the ship smoothly, and
the setting survives landing, re-entry and R reset. Reverse retains its 3.2 m/s target,
sideways thrust and Q/E climb 5 m/s; at very low limits their combined movement is
capped too, for precise manoeuvring.

A/D allows complete rolls in either direction, in hover and at speed. Mouse pitch
is also unrestricted: fly through vertical, inverted and back upright in a full
loop. Both camera modes steer around the craft's local axes. After a half roll,
pulling up first points the nose downward and can complete a descending half-loop
to reverse course. Manual roll speed is 90–130°/s; pitch is limited to 85°/s, with
no restriction on the angle reached.

Stabilisation yields to all deliberate mouse and A/D input. A **0.65-second** quiet
handoff window allows one manoeuvre to connect to the next, then assistance fades
in over **0.45 seconds**, after bounded target catch-up (at most 1.2 seconds).
It levels the combined pitch/roll orientation at every speed, including with W
held. A half loop plus half roll that is already upright is not rolled over again.
Mouse turns add up to 18° of bank. Space brakes translation while pitch and rolls
remain available. Q/E gives world-vertical thrust; RMB free look does not postpone recovery.

The controller uses the same scene-1 acceleration: 32 m/s² forward, 40 m/s² lateral
correction, 20 m/s² vertical and 50 m/s² Space braking. Horizontal mouse steering
becomes progressively stiffer at speed, and yaw rate falls from 35°/s to about
17.4°/s at 350 km/h. Target lead is bounded to 0.6 seconds of attainable rotation,
so a large swipe does not queue a long turn. Both views use the same local flight axes, independent of chase-camera lag. Only actual movement affects steering authority.

The chase camera follows large rolls above about 45° relative bank, then returns
upright with the craft, including at cruising speed. The cockpit and seated
detective follow the ship's actual orientation. The optional `--classic-flight`
flag selects the preceding controller for comparison in both scenes.

The third-person camera stays anchored to the current vehicle position, so it keeps
a constant following distance at full speed and through tight turns. During pitch
manoeuvres the boom follows the actual body attitude, keeping the view above the hull
instead of swinging ahead to the steering target. Camera collision
uses a 0.30 m swept sphere to protect the lens from wall and railing edges. **V**
switches to a 78-degree perspective view from the existing seated detective's eyes.
The cockpit camera follows the actual vehicle pitch and roll. Only the driver's head/hat are hidden; the body, hands, controls and approved
seat fit remain intact. HUD hints move above the windshield to leave the gauges clear.
Hold **right mouse** to orbit the ship or look around from the cockpit. Mouse motion
then changes only the view; thrust, keyboard movement and flight continue. Releasing
right mouse smoothly returns the view without changing the ship’s aim. Normal mouse
steering follows the vehicle’s local axes. Tab releases the cursor. Menus, focus
loss, view changes and exits cancel free look safely. Exiting returns to the walking
camera; re-entering restores the selected flight view.

Land on **any actual terrace, roof or jetty with enough clear space**, including
unmarked generated surfaces and the city's architectural viaducts. Approach from
any direction, within about 14 m horizontally and 6 m vertically, and slow below
2.5 m/s. The marker and F hint appear for a nearby usable surface. The detector
checks real floor support, the vehicle footprint, obstacles and a safe standing exit;
it does not treat bridge holes, railing tops or empty bounding boxes as floors.

On broad surfaces **F** lands the ship; when already hovering low and still over the
floor, **F** exits directly. Enter with **F**, then use **E** to rise or **W** to fly
forward immediately. There is no automatic undocking sequence on supported ground.
Narrow ledges use an adjacent hover berth: **F** assists docking, another **F** exits,
and a fresh **Space** press departs. A blocked approach produces a hint. Existing
railings remain solid. Parking direction is chosen from the available clearance.

![Start beside the parked speeder at MERIDIAN](reference/meridian_start.png)

![Landed beside an unregistered narrow walkway](reference/free_landing.png)

![Ground parking, direct W/E takeoff and selected speed limit](reference/direct_start.png)

![Half-roll entry into inverted flight](reference/maneuver_inverted.png)

![Local pull-up through the descending half-loop; the camera stays above the hull](reference/maneuver_down.png)

![Upright recovery on the reversed course](reference/maneuver_recovered.png)

Earlier reference captures from preceding controllers are retained below:

![Full roll in the city with the earlier restoring spring](reference/spring_roll.png)

![Earlier upright recovery at a fixed city position](reference/spring_recovered.png)

![Stable third-person framing in a 248 km/h curve](reference/chase_curve.png)

![First-person cockpit flight in the same curve](reference/cockpit_flight.png)

![Chase view follows the speeder through a nearly inverted roll](reference/bank_follow.png)

![Held right mouse orbits without changing the flight direction](reference/free_look.png)

![Held right mouse also looks around from the cockpit](reference/cockpit_look.png)

![Speeder and camera level themselves after braking from a steep rolled flight](reference/hover_level.png)

![Wider high-speed turn at 349 km/h with the 350 km/h limit](reference/curve_350.png)

![Cockpit view during the same high-speed turn](reference/cockpit_350.png)

## Implementation

`actors/speeder.gd` creates the berth registry, collision service and vehicle, and
disables the former Kreuzung player. There is one active walking detective. The
vehicle/pilot reuse the existing rig and walker; the city's established 66-degree
stair tolerance is retained. The walking fall guard tracks the last supported floor.

`berths.gd` preserves the MERIDIAN start and named platform references. `landing.gd`
discovers usable positions from nearby physics surfaces. Searches run at approach
speed, cached for 250 ms, and stop early on a suitable close surface. Typical broad
roof queries take about 0.2 ms on the test Mac; an irregular walkway took 3.1 ms.

`collisions.gd` supplies exact triangle copies of existing opaque city architecture,
including decorative viaducts and roofs; clouds and sky remain non-solid. Generated
architecture and service docks use layer9 (world + flight). Handbuilt/decor shells
use layer8. Walking uses those shells where no nearby authored floor exists, keeping
the established smooth navigation ramps elsewhere. Building replacements and city
rebuilds remove stale collision copies. The shared player's fall-reset height remains
-30 m by default; the world speeder pilot overrides it below the city's lowest floor.

`vehicle.gd` inherits `speeder/actors/roadster.gd` directly, adding surface landing
and direct ground starts. There is no separate copy of the flight tuning. Its world-floor
guard accounts for the pitched hull's lowest point, while preserving the original
level hover height. `rig.gd` uses the shared speeder chase/walking camera. `--no-speeder`, `--pose`,
`--free`, `--fly`, `--fly-selftest`, `--walk-at` and `--walk-selftest` preserve the legacy
world camera and walking tools, including their original F toggle. `--start-docked`
and `--start-flight` are capture helpers; a normal scene starts on foot.

## Verification

The native Godot 4.7.2 check instantiates the real city and exercises input, roll,
collision, boarding, assisted docking and safe exits. With the city from GitHub
revision `92d03cf`, the unchanged flight controller passes 524 native city checks
and 109 headless landing/lifecycle checks, including the connected manoeuvres.
On macOS:

```sh
"$GODOT" --path . --position -2500,-2500 --script res://openworld/speeder/check.gd -- --scene=openworld --no-hud --buildings-watch=0
```

A native display is needed for captured-input tests. Windows must use the existing
hidden-desktop runner as required by `AGENTS.md`.

`check.gd` covers all 14 registered platform locations from four incoming
headings, actual keyboard input, full A/D rotations with self-righting under
thrust, seat/scale preservation and safe exits. Floor and exit-clearance probes
include both authored navigation and exact architectural collision, so the new
Mail Yard pad is checked along with the existing destinations. The separate
`free_landing_check.gd` exercises previously unregistered generated roofs, casino
roofs and low-city decor, narrow hover berths, direct W/E takeoff, supported
walking, visibility/rebuild changes and pitched world collisions:

```sh
"$GODOT" --headless --path . --script res://openworld/speeder/free_landing_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
```

The latter also verifies that the city inherits the exact scene-1 controller,
retains A/D on the first ground-takeoff tick, and completes full rolls followed
by upright body/camera recovery under W at 125 and 350 km/h. The pitched-collision
cases actively maintain a measured 50-degree descent at 125 and 350 km/h,
checking hull clearance throughout the descent and after ground contact.
The sandboxed macOS headless run logs an unrelated system-certificate lookup error;
all assertions pass and there are no script errors. The native run has no errors or warnings.

The shared manoeuvre suite also checks full pitch loops, input handoffs between
half rolls and descending reversals, camera continuity at vertical poles and recovery
of the combined orientation. The city suite repeats the full-pitch and connected
roll/pitch cases alongside landing tests. Full-orientation comparison suites in
`speeder/tools/` remain available with `--classic-flight`.

The native Forward+ capture performs the actual A/D half roll and mouse pull-through
at a 125 km/h limit. It reaches nose-down flight, reverses course (forward-vector dot
-0.99990), then recovers fully upright with the camera. The chase camera remains
at least 3.037 m above the hull's local mid-plane during the pull-through. All four
captured phases contain zero magenta opaque vehicle back-face pixels; no errors or
warnings appear in the capture log.

Physics setup copies 28 meshes (~683k triangles), taking about one second after
city generation on the test Mac.

Entry and exit still switch between standing and seated poses; a climbing animation
is not part of this test. The flight model uses fictional repulsor stabilisation.
