# Lantern Quarter

Press **1**, pick **Lantern Quarter** in the M menu, or pass `-- --scene=lantern` to Godot 4.7.2. This is the working scene for the compact city experiments. **7** opens the full city and **8** opens the three-car test pier.

The [macOS desktop starter](../cornertest_b/launch.applescript) opens this quarter directly. To rebuild it from the project root, run `osacompile -o "Art Deco Game.app" cornertest_b/launch.applescript` and move the resulting app to the Desktop. The script expects this checkout at `~/Documents/ChatGPT/art deco game` and Python at `/opt/homebrew/bin/python3`. Adjust those paths in the source before compiling if needed.

![The detective beside Atlas at Café Lune](reference/cafe.png)

## Look up from the street

On foot, press **V** to switch between the detective's eye level and third person. Move the mouse up or down in either view to look almost straight overhead or at the ground. In third person, the camera drops beside the detective as you look up. **R** resets the starting position and levels the view.

![Looking up at the casino from Café Lune in third person](reference/walk-up.png)

In a car, **V** switches between chase and cockpit independently. Hold the right mouse button to look around without steering. Release to centre the view.

## Scout a view

Press **K** on foot or in either car. The detective and cars stay in place while you fly the camera. From the cockpit, the camera starts outside the car. Move with **WASD**, look with the mouse, climb with **E** and descend with **Q**. The wheel changes speed and holding **Shift** triples it. **Tab** releases or recaptures the mouse.

Press **P** to park the camera and play from that fixed viewpoint. Press **P** again to adjust the shot. **K** returns to the usual walking, chase or cockpit view at the player's current location. The compass and **G** map track the detached camera. **F3** hides the overlays and grid for a clear shot.

![Free camera above the Atlas and Speedster looking across to The Courier](reference/freecam.png)

## Choose a building site

The compass at the foot of the bridge points north toward THE COURIER. The lower-right display shows the current cell and the camera's compass direction on foot and in flight. **F3** hides or restores both the grid and the instruments.

Press **G** with the instruments visible to pause and open the north-up plan. Hover for a cell code. Click a square to mark its centre or right-click to clear the mark. **G** or **Esc** returns to play. The gold dot on the compass points to the marked cell and the distance is horizontal. The mark lasts until cleared or the scene is reloaded.

![The district plan with Q16 marked southeast of Café Lune](reference/plan.png)

Each cell is 25 × 25 m. Columns A–Y run west to east and rows 1–25 run north to south. The centre of M13 is the world origin. Q16 is 100 m east and 75 m south. For a new building, give the centre cell and the direction its entrance should face. The rectangles show approximate building envelopes. The index lists the cell containing the centre of each envelope. Outside this 625 × 625 m plan, flight continues freely and the display reads “Außerhalb”.

## Walk the circuit

Start at MERIDIAN. Walk into Café Lune, turn toward the illuminated COURIER marquee and cross the level bridge. At the sign, take the left bridge to the casino or the right one to VALMONT. The stairs by VALMONT lead back over a lookout, 3.6 m above the direct route. Use WASD and the mouse, with Shift to run.

![The bridge to the newspaper court](reference/bridge.png)

The three level spans are each 19 m long. One crossing takes about 9.7 s at the quarter's walking speed of 1.95 m/s, or 4.5 s at 4.2 m/s running, excluding acceleration. The two main courts measure 41 × 18 m and 40 × 12 m. The detective, street furniture, café and cars stay at their native scale.

## Look between the towers

On the main bridge, look left past the casino or turn right toward VALMONT. Both views now reach the lower skyline beyond the second row. The entrances and bridge ends stay fixed. The following widths are measured across the main facades, excluding projecting trim, roofs and foundations.

| Landmark | First test | Revised |
|---|---:|---:|
| Casino, east face | 60 m | 37 m |
| VALMONT, podium | 52 m | 35 m |
| THE COURIER, lower offices | 52.8 m | 33 m |
| MERIDIAN, arcade | 58.5 m | 45 m |

[`frontage.gd`](frontage.gd) collects the glass spans and protects the entrance openings before narrowing the intervening wall sections. The two rows of windows at MERIDIAN have separate spacing. The roof lettering and ticker at THE COURIER each move as a unit. The collision meshes use the finished geometry.

![Looking from Café Lune past the casino toward the skyline](reference/vista.png)

## Fly

Press **F** beside either car. Hold **E** to rise clear of the street, then use **W** and the mouse to fly. **Q** lowers the car, **Space** brakes and **F** lands on a suitable surface. When parked, press **F** to exit. **R** restores both cars and the detective at the café. The [city flight controls](../openworld/speeder/README.md) apply here too.

![Atlas on approach to the COURIER clock, between the casino and VALMONT](reference/flight.png)

The promenade is at y = 0. The canyon floor is 280 m below it. The casino rises about 489 m above the promenade, VALMONT 467 m, LYSANDRE 377 m, MERIDIAN 175 m and THE QUORUM 76.5 m. The ten exteriors come from the original building scripts, with separate scaling for footprint, height above the promenade and depth below. The outer city and distant skyline also have collision surfaces. The district adds no flight lanes, altitude cap or whitelist of landing spots.

This is an exterior scale study. Four frontages connect on foot. The other six buildings are destinations by air. Fly south around the east side of MERIDIAN to reach **THE QUORUM** at **N19**. The members' club from lot D2 in the full city has a north-facing arch with a bronze Q above the entrance. The full city's rail service, lifts and story interiors are outside this test.

![The north entrance to THE QUORUM, seen from the air](reference/quorum.png)

## Check

For a repeatable view from Café Lune, use `python tools/shot.py screenshots/lantern-up.png --scene lantern --extra=--on-foot-pitch=53`. Add `--extra=--on-foot-fpv` for eye level. Pitch is in degrees, positive upward, limited to ±86°.

On macOS run `"$GODOT" --path . --position -2500,-2500 --script res://lantern/check.gd -- --no-hud` from the project root. This checks the walking circuit, bridge and arcade barriers, 100 m sightlines from both crossings, both launches, diagonal clearance past MERIDIAN, passage through THE QUORUM's arch, clearance above and below the quarter, an unregistered landing and reset. The landing test places the Atlas on final approach. Run the menu self-test in normal game mode with `-- --scene=lantern --menu-selftest` so the walking camera captures the mouse. On Windows follow the repository's hidden-desktop instructions.
