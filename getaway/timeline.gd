extends RefCounted
## PLACEHOLDER by spine: the shots owner replaces this file (getaway/DESIGN.md section 8).
## The getaway's timeline: beats, shots, the story clock's rate keys and the quick-time events
## (format: getaway/DESIGN.md section 5). t = screen seconds from the start of the sequence.
## The beats are DESIGN.md section 2; the shots are static poses from the scouts
## (screenshots/getaway_work/recon/scout_hall.md, scout_tower.md); getaway/shots.gd returns them.

## [id, t0, t1]
const BEATS := [
	["TABLE", 0.0, 6.0],
	["RUN", 6.0, 12.0],
	["IGNITION", 12.0, 17.0],
	["HALL", 17.0, 23.0],
	["VESTIBULE", 23.0, 26.5],
	["GLASS", 26.5, 34.0],
	["DIVE", 34.0, 43.0],
	["PULL-OUT", 43.0, 49.0],
	["HAND-OVER", 49.0, 52.0],
]

## [id, t0, set]: a shot lasts until the next one starts (the last one until T_HANDOVER)
const SHOTS := [
	["table", 0.0, "hall"],        # the casino's --pose=table: down onto the poker table
	["entry", 6.0, "hall"],        # the concept frame: the car on its plinth lower right
	["chase", 12.0, "hall"],       # scout_hall 4.0,1.5,-22,-4,0,1250,836,500 pulled back: behind the car spot
	["arch", 21.0, "hall"],        # scout_hall 2,0.6,-58,0,0,900,836,470: low in the arch, toward the far wall
	["b4", 26.5, "city"],          # scout_tower b4 --pose=-125,486,35,5,-4: the window, close
	["f10", 28.5, "city"],         # scout_tower f10 --pose=-20,455,40,330,-35: the hero from below
	["c1", 31.0, "city"],          # scout_tower c1 --cam=-75,530,-35,0,-80,70: the drop
	["d3", 34.0, "city"],          # mid dive, looking down the face from above the car (scout d3 is below it)
	["e3", 43.0, "city"],          # scout_tower e3 --pose=-230,280,0,90,-5: the pull-out, east
]

## [t, rate]: the story clock's speed, piecewise linear (getaway/clock.gd). 1 = real time.
const RATE := [
	[0.0, 1.0],
	[18.9, 1.0], [19.3, 0.3], [20.0, 0.3], [20.4, 1.0],      # HALL: the hop over the table
	[25.6, 1.0], [26.5, 0.08],                                # VESTIBULE: time slows at the glass
	[30.5, 0.08], [33.0, 0.6], [34.0, 1.0],                   # GLASS: the burst, then back to 1
]

## [id, kind ("hold"|"tap"|"dodge"), key, t_open, t_close, hold_seconds, label]
const QTES := [
	["Q1", "hold", "SPACE", 12.6, 16.4, 1.2, "HOLD SPACE"],
	["Q2", "tap", "SPACE", 17.8, 19.2, 0.0, "SPACE  LIFT"],
	["Q3", "tap", "SPACE", 24.6, 26.3, 0.0, "SPACE  PUNCH IT"],
	["Q4", "dodge", "D", 36.0, 37.4, 0.0, "D"],
	["Q5", "dodge", "A", 39.0, 40.4, 0.0, "A"],
	["Q6", "hold", "E", 43.2, 46.0, 1.0, "HOLD E  PULL UP"],
]

## Sim.t = SIM_T0 + s while the sequence runs (the train on the viaduct is timed by it)
const SIM_T0 := 0.0
## the car's nose reaches the hall's glass
const T_GLASS := 26.5
## the player has the car
const T_HANDOVER := 52.0
