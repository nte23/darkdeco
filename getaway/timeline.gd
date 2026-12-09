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

## [id, kind ("gate"|"tap"), key, t_open, t_close, hold_seconds, label] (DESIGN.md section 11;
## set by the ui owner from the placeholder path, the shots owner retimes them).
## gate: the clock holds at t_open (= t_close) until the key; tap: a window, never stops the clock.
## key: the physical key's name (OS.find_keycode_from_string). label: the line, "KEY · Verb".
const QTES := [
	["G1", "gate", "F", 12.8, 12.8, 0.0, "F · Motor starten"],   # he sits in the car, before the turbines (path: engine from 13)
	["G2", "gate", "W", 15.3, 15.3, 0.0, "W · Gas geben"],       # the engine runs; then the car leaves the plinth
	["T1", "tap", "E", 17.4, 18.6, 0.0, "E · Hochziehen"],       # charging the dais, before the hop (slow motion from 18.9)
	["T2", "tap", "A", 34.2, 35.4, 0.0, "A · Ausweichen"],       # the dive: the pier head at y 400 (car there about t 35.3)
	["T3", "tap", "D", 38.4, 39.6, 0.0, "D · Ausweichen"],       # the pier head at y 304 (car there about t 39.7)
	["T4", "tap", "E", 41.6, 42.8, 0.0, "E · Abfangen"],         # the bottom of the dive, before the pull-out
]

## Sim.t = SIM_T0 + s while the sequence runs (the train on the viaduct is timed by it)
const SIM_T0 := 0.0
## the car's nose reaches the hall's glass
const T_GLASS := 26.5
## the player has the car
const T_HANDOVER := 52.0
