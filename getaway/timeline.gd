extends RefCounted
## THE GETAWAY'S TIMELINE (owner: shots; getaway/DESIGN.md sections 2, 5, 11, 12; the reasoning
## per shot: getaway/notes/shots.md). t = screen seconds from the start of the sequence, s = story
## seconds (getaway/clock.gd integrates RATE). Read by the director with
## get_script_constant_map(): constants only.
##
## ONE TIME BASE (decision 2). The car's path is keyed in story seconds and exports its events
## (getaway/path.gd EVENTS). Every time below that sits on a path event was computed from
## Path.EVENTS through this RATE when it was written: t = clock.t_of(EVENTS[x]). The comment on
## each line names the event. After a change to RATE or to the path's events run
##   python getaway/tools/shots_events.py
## which prints every event in s and t, every cut and every prompt window, and flags a cut or a
## window that no longer sits where its comment says (tolerance 0.03 s).
## The director's own view: python tools/shot.py X.png --scene getaway --time 0 --extra=--gw-info

## [id, t0, t1]
const BEATS := [
	["TABLE", 0.0, 6.2],
	["RUN", 6.2, 12.2],
	["IGNITION", 12.2, 17.0],
	["HALL", 17.0, 22.7],
	["VESTIBULE", 22.7, 26.5035],
	["GLASS", 26.5035, 33.9],
	["DIVE", 33.9, 43.3],
	["PULL-OUT", 43.3, 48.4],
	["HAND-OVER", 48.4, 51.9969],
]

## [id, t0, set]: a shot lasts until the next one starts (the last one until T_HANDOVER).
## @event: the cut sits on that path event (shots_events.py checks it).
const SHOTS := [
	["S01", 0.0, "hall"],        # the table view, the casino's own (push in on the felt)
	["S02", 3.4, "hall"],        # long lens west: the house men at the head of the stairs
	["S03", 5.2, "hall"],        # close: he looks up, lays the cards down
	["S04", 6.2, "hall"],        # the high crane: he runs for the car
	["S05", 8.6, "hall"],        # low behind the slots: he runs past, the gambler turns
	["S06", 10.4, "hall"],       # low hero at the car: he vaults in
	["S07", 11.9, "hall"],       # seated, close from the right rear, the house men behind: G1 (F) waits here
	["S07B", 13.0, "hall"],      # @ignite: the answer to F, low ahead of the nose: lamps flare, it lifts at us
	["S08", 14.5, "hall"],       # THE concept frame: the lift ends, beams up the hall; G2 (W) waits here
	["S09", 17.0, "hall"],       # @launch: the charge from behind the plinth; T1 (E)
	["S10", 18.613, "hall"],     # @takeoff: low by the slots, the car leaps into the picture
	["S11", 19.7, "hall"],       # profile across the table, slow: the apex under the chandelier
	["S12", 21.2, "hall"],       # high behind the chandelier: down and away through the arch
	["S13", 22.7, "hall"],       # chase across the far zone (car heading only), the window ahead
	["S14", 24.5, "hall"],       # the keyhole reverse: the lamps come at us
	["S15", 25.4, "hall"],       # MATCH A: behind the car, the window; cut on the glass
	["S16", 26.5035, "city"],    # @glass (T_GLASS): MATCH B outside, the glass bursts at us
	["S16B", 27.75, "city"],     # inside the cloud: close beside the nose, the shards, the lamps, his hat
	["S17", 28.85, "city"],      # low beside the rail: it comes over the terrace
	["S18", 30.2, "city"],       # the wide painting: the tower, a speck in a cloud of glass; the title
	["S19", 32.0, "city"],       # BRINK: side-on from the west, over the rail, it tips (rail 32.53, tip 33.24)
	["S20", 33.3, "city"],       # DROP: held over the terrace edge, it falls away down the face
	["S21", 34.25, "city"],      # NOSE1: from ahead of the nose back up at him: the lamps, the red sky
	["S22", 35.2, "city"],       # FALL1: over his shoulder down the fall, tooth 1 under the nose; T2 (D)
	["S23", 38.15, "city"],      # LEDGE: the stepped pier heads in profile, it slides past y 400 (38.66; a T2 miss scrapes there)
	["S24", 39.3, "city"],       # FALL2: from the open side, tooth 2 beside the car; T3 (D), dodge 2 (40.902) jinks right past it, T4 (E)
	["S25", 42.62, "city"],      # NOSE2: from the nose: the pull-out begins (42.656), the world turns
	["S26", 43.55, "city"],      # the chase through the pull-up: the world swings round
	["S27", 45.6, "city"],       # SCENE 1: under the arcade below the train; cut as it goes behind the near tower
	["S28", 47.1, "city"],       # into the chase camera: from behind through opening 2 to the hand-over
]

## [t, rate]: the story clock's speed, piecewise linear (getaway/clock.gd). 1 = real time.
## The path owner's proposal (Path.RATE_PROPOSAL), kept as it is: it puts the nose on the glass
## at t 26.50 and the hand-over at t 52.00 with rate 1 there (the director cruises on with
## v * rate(T_HANDOVER): any other rate there makes the speed jump).
const RATE := [
	[0.0, 1.0],
	[18.4, 1.0], [18.7, 0.3], [20.4285, 0.3], [20.8285, 1.0],  # the hop: slow from the take-off past the apex
	[25.5, 1.0], [26.5, 0.1],                                 # slowing onto the glass
	[30.0, 0.08], [32.0, 0.3], [33.2, 0.7],                   # the burst, the wide painting, the tip-over
	[35.4, 0.7], [35.8, 0.35], [37.4, 0.35], [37.8, 0.7],     # the dip around T2 and dodge 1
	[39.0, 0.7], [39.4, 0.35], [40.9, 0.35], [41.3, 0.8],     # the dip around T3 and dodge 2
	[42.4, 0.8], [42.8, 0.657], [48.0, 0.657],                # the pull-out, the viaduct, N2
	[50.0, 1.0],                                              # real time for the hand-over
]

## [id, kind ("gate"|"tap"), key, t_open, t_close, hold_seconds, label] (DESIGN.md section 11).
## gate: the clock holds at t_open (= t_close) until the key; tap: a window [t_open, t_close),
## never stops the clock. No window opens within 0.4 s after a cut or runs across one.
const QTES := [
	["G1", "gate", "F", 12.9, 12.9, 0.0, "F · Motor starten"],    # S07: seated; ignite s 13.0 = t 13.0 follows the key
	["G2", "gate", "W", 16.9, 16.9, 0.0, "W · Gas geben"],        # S08: idling; launch s 17.0 = t 17.0 follows the key
	["T1", "tap", "E", 17.4, 18.55, 0.0, "E · Hochziehen"],       # S09: closes before takeoff t 18.613
	["T2", "tap", "D", 35.6, 36.75, 0.0, "D · Ausweichen"],       # S22: closes before dodge1 t 36.770
	["T3", "tap", "D", 39.7, 40.85, 0.0, "D · Ausweichen"],       # S24: closes before dodge2 t 40.902
	["T4", "tap", "E", 41.4, 42.6, 0.0, "E · Abfangen"],          # S24: closes before pullout t 42.656
]

## Sim.t = SIM_T0 + s while the sequence runs: the Kreuzung train's locomotive is over opening 2
## when the car passes it (s 34.607; the path owner's number, notes/path.md A.6)
const SIM_T0 := 28.295
## the car's nose reaches the hall's glass: t_of(EVENTS.glass 24.5954) = 26.5035
const T_GLASS := 26.5035
## the player has the car: t_of(EVENTS.handover 38.4568) = 51.9969
const T_HANDOVER := 51.9969
