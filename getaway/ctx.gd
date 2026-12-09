extends RefCounted
## The frame context `c` (getaway/DESIGN.md section 5): ONE object the director fills every
## frame before it calls getaway/path.gd, getaway/shots.gd and the modules. Read it, do not keep
## it (the director reuses the same object every frame).

var t := 0.0            ## screen time, s
var s := 0.0            ## story time, s (getaway/clock.gd)
var dt := 0.0           ## screen step this frame (0 in a still)
var ds := 0.0           ## story step this frame (0 in a still)
var rate := 1.0         ## ds / dt at t
var idle := 0.0         ## seconds waited at gates (summed over all gates, never reset; 0 in a still)

var beat := ""          ## id of the beat (timeline BEATS) at t
var bu := 0.0           ## its progress 0..1
var shot := ""          ## id of the shot (timeline SHOTS) at t
var st := 0.0           ## screen seconds since the shot began
var su := 0.0           ## its progress 0..1 (to the next shot, or T_HANDOVER for the last)

var set_id := "hall"    ## the set on screen: "hall", "city" or "studio" (not `set`: Object.set)
var hall_xf := Transform3D.IDENTITY   ## hall-local -> world
var win_xf := Transform3D.IDENTITY    ## the window frame of the set on screen -> world

var car := Transform3D.IDENTITY       ## the car's pivot frame in WORLD space (-Z nose, +Y up)
var car_v := Vector3.ZERO             ## world velocity, m per story second
var car_k: Dictionary = {}            ## {engine, lamps, hover, boost, damage} (path.gd fills it)
var car_space := "hall"               ## the space path.gd keyed this frame's car in

var cam: Dictionary = {}              ## this frame's camera, WORLD pose {origin, basis, f, pp} (getaway/cam.gd)

var q: Dictionary = {}                ## quick-time results: id -> {state, grade, t}
var still := false                    ## rendering a still (tools/shot.py --time)
var free_flight := false              ## true after the hand-over (not `free`: Object.free)
var phase := "script"                 ## "script" (the sequence), "grace" (after T_HANDOVER, cruising
                                      ## straight on until the first flight key), "free" (the
                                      ## speeder's own physics), "ghost" (no speeder built: the car
                                      ## cruises on under Cam.chase)


func hit(id: String) -> bool:
	return String((q.get(id, {}) as Dictionary).get("state", "")) == "hit"
