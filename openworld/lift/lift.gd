extends Node3D
## THE LIFT: a reusable working lift for hand-built buildings (first user: plaza/actors/lift.gd).
## A building's plan provides a SPEC (a Dictionary, below); its thin actor extends this script and
## calls setup_lift(world, opts, spec). The building's region draws the shaft's SLOT (a dark vertical
## recess cut into one face) with draw_slot(); this node draws and runs everything that moves.
##
## THE MOTIF: a warm lit cab slides in the dark slot. The cab is open to the front with one thin bar;
## its back wall glows (brighter low), its ceiling carries a lit strip, the rider stands in it as a
## dark silhouette. The light travels WITH the cab: additive spill grids on the slot's two cheeks and
## on the face either side of the slot (tower/paint.gd model), and a faint halo crossed in two planes
## (it shows from the side). From far it reads as one small warm light moving up a dark tower. No
## engine lights. Each stop has a pair of dark gate leaves in the slot's mouth: shut, they show a dim
## amber slit and a small call lamp beside the door; when the cab stands at the stop they slide into
## the cheeks and the doorway is lit (a painted spill on the floor in front).
##
## SPEC (building-local node coordinates: x, y, z; a plan's d is -z):
##   "id"      String       unique name (game args below)
##   "at"      Vector3      the slot's centre ON the face plane (y ignored)
##   "normal"  Vector3      the face's outward normal (horizontal)
##   "slot"    Vector2      the slot's width and depth
##   "bottom", "top"  float the slot's foot and head (y)
##   "face_top" float       (optional) where the face round the slot ends (no spill above it)
##   "face_w"  Vector2      (optional) metres of face left and right of the slot that take the cab's
##                          spill (default 7.5 each; clamp it where the face ends, or the spill hangs in air)
##   "face_gain" Vector2    (optional) the strength of that spill left and right (default 0.8 each): the
##                          face takes the cab's light at a grazing angle, so a side with no face at
##                          right angles beside it (no "side_faces") may want more to glow as the cab
##                          passes
##   "side_faces" Array     (optional) faces at right angles to the slot's face that stand beside it
##                          and take the cab's light: {"x": the plane's offset along "right" from the
##                          slot's centre, "facing": +1 / -1 (its normal along "right"), "reach": m out
##                          from the face, "top": y where that face ends (the spill is cut there as
##                          the cab rises; 1 m bands)}
##   "cab"     Vector3      the cab's width, height, depth (inside the slot)
##   "speed"   float        cruise speed m/s;  "ramp": s from rest to cruise (sinusoidal, both ends)
##   "home"    int          the stop the cab waits at first
##   "stops"   Array of {"y": floor, "name": String, "stand": Vector3 (the standing spot in front of
##             the door, on the authored floor), "look": Vector3 (the camera's view direction after
##             arriving here; he turns to face it at the end of the walk-out), "zone": float (call
##             radius round "stand", default 2.0), "arrive": Vector3 (optional: where the walk-out
##             ends, default "stand"; further out gives the camera's boom room), "apron": Vector3
##             (optional: the doorway's floor spill, m left, m right of the slot's centre and m out;
##             keep it on the floor; a pool deeper than the floor it lies on is trimmed to the floor's
##             edge, see FLOOR PROBE), "next": int (the stop the key rides to, default: the other /
##             the following stop), "deck": Vector2 (optional: THIS STOP'S FLOOR IS A DECK the cab
##             passes behind: m it reaches out from the face, m thick under the stop's "y"; see DEEP
##             FLOORS)}
##   "camera"  {"out": m from the face, "side": m to the right, "rise": m above the rider's eye,
##             "lag": s the camera trails the cab, "out_top" / "side_top": (optional) the same at the
##             highest stop (the shot widens as he rises); "clear_from": (optional, default 1.2) m out
##             from the face where the camera's own collision sweep starts (the sweep runs level, at
##             the camera's own height, out to the camera): put it past every stop's own floor edge
##             and railing that lies short of the camera, or a low parapet in front of a door collapses
##             the shot onto the cab; "frame": (optional Vector2, default (0, 0)) where the cab sits in
##             the frame at the lowest and at the highest stop, as a fraction of half the frame's
##             height (+ up): (0.4, -0.4) shows the floor below him low on the ride and the sky above
##             him high (a lens shift only, verticals stay vertical); "deck_ease": (optional, default
##             DECK_EASE 8 m) how far from a "deck" the camera eases from its rise and lag to the cab's
##             eye height; "start_cut": (optional, degrees; default none) THE RIDE-START CUT: a ride
##             that begins with the walking boom more than this far off the door-facing yaw starts
##             from the door-facing yaw (a cut to behind him, looking at the door) instead of swinging
##             the boom round into the face or the slot}
##   "camera_stop" bool     (optional, default false) THE CAMERA STOP: a thin invisible box over the
##                          slot's whole mouth (foot to head) on the flight layer (FLIGHT_LAYER, the
##                          layer the walking camera's boom and the speeder collide with), switched off
##                          during rides. A building whose flight copy has a hole where the slot is cut
##                          (a boom swinging toward the face ends inside the slot) sets it. The walker
##                          collides with the walk layer only: it never stops him.
##   "door_spill" float     (optional, default DOOR_SPILL 0.4) THE DOOR RULE: while the cab stands at a
##                          stop with its doors open, the cab's light on the stone beside the slot (the
##                          face's spill either side, the halo in the face's plane and the crossed
##                          halo's reach out of it, the side faces' bands) is squeezed toward the jambs to this fraction of its travelling reach,
##                          eased with the doors' open value: a door's light is strongest on the reveals
##                          right beside it and the stone is plain again within 2 to 3 m. Travelling
##                          (doors shut) the spill keeps its full reach and "face_gain".
##   "rail"    Color        (optional) the slot's faint lit rail strip (draw_slot), so the slot reads
##                          from far as a warm line with the cab as a bead on it; null: none. "rail" and
##                          "edge" are ALTERNATIVES, never both: a spec with an "edge" draws no rail
##                          (the plaza also says "rail": null)
##
## HOW A LIFT IS FOUND (the session lead's ruling, 2026-12-10; it stands until the owner says otherwise):
## every lift is found by two things: its lit doorway at each stop, and the lit cab travelling in a
## dark slot. The thin lit shaft lines ("edge") are an OPTION, off unless a spec asks for them, and
## belong only on a lift that stands alone on a plain face and has to be found from across a canyon:
## today that is the plaza's public lift. They are no lit ribbon there because there is one thin
## line per cheek, dimmer than the cab close up, beginning above the lowest door, on a dark slot,
## with the stone beside it staying slate. A building whose front already carries rich light gets
## none: the casino and THE COURIER (the foot kit removed its own LINE_WARM lines as "a lit ribbon",
## foot-kit 1bd1546: that stands) and the station's lift (its portal leads).
##
##   "edge"    Dictionary   (optional; absent or null: none; {} takes every default) THE FAR MARK:
##                          one unbroken thin lit line up the face at each of the slot's two cheeks
##                          (draw_slot), so from a few hundred metres the shaft itself reads as a warm
##                          vertical line with the cab a brighter knot travelling on it: the lift is
##                          found without any letters (the casino's foot lift, foot/parts/lift.gd, has
##                          the same look). Painted light: each line throws a soft narrow fall onto the
##                          face beside it; outside the fall the stone stays slate. Keys: "w" the line's
##                          width (m, default 0.45); "w_top" (m, default = "w") its width where it is at
##                          full strength: the line eases from "w" to "w_top" over the same rise as its
##                          brightness (a wider upper part for a far read; no brighter); "col" (default
##                          EDGE_COL); "peak" the lines' top
##                          brightness (0..1 of "col" over the slot's dark, default 0.7: close up, from
##                          the ride camera, they stay under the lit cab, so the cab is the brighter
##                          knot near as well as far); "clear" (m, default 2.0): the lines begin this far
##                          over the lowest door's head (the doorway's own light is the only warm thing
##                          at the foot), rising from "low" (0..1, default 0.0) to full at "full" (a
##                          fraction of the slot's height, default 0.33);
##                          "door" their brightness beside every higher door (default 0.45, eased over
##                          4 m), so they do not glare by the jambs there either;
##                          "fall" how far the fall reaches over the face (m, default 2.0), "fall_s" its
##                          strength (default 0.55); "fall_w" Vector2 (optional) the face's width left and
##                          right that may take the fall (clamp it where the face ends). The call lamps
##                          stand clear of the lines.
##
## DEEP FLOORS (what a building with a deep or railed floor in front of a door must set):
##   - camera "clear_from": past the outer edge and railing of every stop's floor that lies short of
##     the camera (the floor's reach + its rail + 0.75 m). Left at its default 1.2 the sweep starts
##     inside the railing and the shot collapses onto the door.
##   - stop "deck": Vector2(reach, thickness) on every stop above the lowest whose floor the cab passes
##     behind, above all one that reaches out to or past the camera ("out"): near that floor the camera
##     eases from its "rise" and "lag" to the cab's eye height ("deck_ease"), so the camera stays on the
##     cab's side of the floor and the cab never hides under it; away from it the authored rising,
##     lagging shot is kept. (The lowest stop needs none: the cab never goes below its floor.)
##   - stop "apron" no deeper than the floor (or the module trims the pool, below).
##   - "camera_stop": true where the flight copy has a hole at the slot.
## FLOOR PROBE (once, on the first physics frames after setup; printed with the lift's id): along the
## slot's axis out of each door it finds how far that stop's floor reaches on the walk layer, then
## WARNS (push_warning) when camera "clear_from" is left at its default while a floor or railing reaches
## further, and when a floor above the lowest stop reaches to the camera without a "deck"; a doorway
## pool (apron, or a subclass's own pool in gates[i]["spill"]) deeper than its floor is TRIMMED to the
## floor's edge (one line printed). setup_lift WARNS when both "rail" and "edge" are set.
##
## THE NAV CONTRACT: the lift itself closes each stop's mouth to walking (a thin collider on the
## walk layer across the slot's mouth at every stop, door high; the walker never crosses it on foot:
## the ride poses him directly). The building's nav still has to give every stop a floor out to the
## "stand" and "arrive" spots and must not leave a hole beside the slot's cheeks.
##
## ON FOOT (the open world's speeder rig, openworld/speeder/vehicle.gd): standing in a stop's zone the
## HUD prompt offers the lift (vehicle meta META_PROMPT, read by speeder/camera.gd), on the same key
## as every interaction (F). F: if the cab is here the ride starts; else the cab is called (it comes
## empty at CALL_SPEEDUP x speed) and the ride starts when it arrives while he is still in the zone.
## THE RIDE: the walker is frozen (player._active = false) and carried: he walks into the cab (first
## onto the slot's axis outside the face, then straight in), turns round, the gates shut, the cab
## travels (sinusoidal acceleration and braking), the gates open, he walks out onto the stop's
## arrival spot (the authored floor), turns to the stop's "look" and is released. While riding the
## lift takes the key F (the speeder does not board; openworld/speeder/vehicle.gd checks META_RIDE).
## A call made while the cab is on another trip is served when that trip ends. The vehicle's fall
## guard is fed every frame (vehicle._last_floor). While riding the vehicle carries meta META_RIDE =
## this node: speeder/camera.gd then asks camera_pose() for an outside travelling shot (level, lens
## shift only) eased in from the walking boom and back onto it.
## SAFETY (chosen behaviour):
##   - speeder takes the key: in a zone where the speeder's own entry also applies, the lift neither
##     prompts nor answers F (the speeder wins).
##   - he boards the speeder, or something else moves him (R reset, a teleport, a test): the ride is
##     dropped at once: he is not touched again, the camera goes back to its boom (meta removed), the
##     cab finishes its trip empty. THE DROP GUARD: if a dropped ride leaves him on foot in the slot,
##     in its mouth or in a mouth blocker (in_slot_or_mouth), he is set on the nearest stop's standing
##     spot, on its floor, facing out (never held in a blocker on the walk layer or left in the shaft).
##   - a live rebuild (the building re-creates its actors) or any other removal of this node mid-ride:
##     _exit_tree puts him on the destination stop's arrival spot, feeds the fall guard and releases
##     him, and clears the HUD prompt; the new lift starts with its cab at its home stop. He is never
##     left frozen or in the air. On a quit or scene switch (he or the vehicle already out of the
##     tree) nothing is placed. A prompt whose owner lift is gone counts as anybody's to clear.
##
## Game args: --lift-pos=<f>         the cab stands at fraction f between the first and last stop
##            --lift-demo            the cab travels up and down for ever (design scene frames)
##            --lift-ride=<id>:<a>:<b>  (shot mode, open world) the ride from stop a to stop b, at
##                                   time Sim.t (tools/shot.py --time) since the key was pressed
##            --lift-marks           print the screen pixels of points on the stone beside the
##                                   nearest door (measuring the door rule on a frame; _print_marks)
## Axes: the cab's frame is (right, up, normal) = the node's local x, y, z of its holders.

const Sim = preload("res://scripts/sim.gd")
const Paint = preload("res://tower/paint.gd")
const Light = preload("res://tower/light.gd")

const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const DEEP := Color("#10181d")
const FRAME := Color("#0c1216")
const LEAF := Color("#141c21")
const SLIT := Color("#8a5834")
const CAB_FLOOR := Color("#4a2f1c")
const CAB_SIDE := Color("#a16f4d")
const LIGHT_FOG := 0.45
const RECESS := 0.15          ## the cab's front stands this far inside the face plane
const FRAME_T := 0.12         ## the cab's front frame
const HEADER := 0.35          ## the cab's header above its opening
const SILL := 0.25            ## the cab's floor slab
const WALK_SPEED := 1.25      ## boarding / leaving pace (m/s)
const TURN_S := 0.9
const PAUSE_S := 0.7
const CALL_SPEEDUP := 2.0
const AXIS_OUT := 0.7         ## walking in / out he passes the slot's axis this far outside the face
const RAIL := Color("#5a3c24") ## the slot's faint lit rail (about a tenth of the cab's light)
const BAND := 1.0             ## height of the side faces' spill bands (cut where the face ends)
const BLEND_IN := 2.5         ## s after departure the outside shot is fully in
const BLEND_OUT := 1.0        ## s before arrival it starts back to the boom
const META_RIDE := "lift_ride"
const META_PROMPT := "lift_prompt"
const META_OWNER := "lift_prompt_owner"
const WALK_LAYER := 1         ## the walk navigation's layer (openworld/speeder/collisions.gd)
const FAR_HALO_FROM := 60.0   ## the wide far halo grows in from a camera this far (m) ...
const FAR_HALO_FULL := 90.0   ## ... to its full size at this distance (no pop when flying toward it)
const GUARD_OUT := 1.0        ## the drop guard's reach out of the face (m; the blocker's depth plus his radius)
const GUARD_SIDE := 0.6       ## ... and beside the slot's cheeks
const EDGE_W := 0.45         ## the far mark's lines: default width (spec "edge")
const EDGE_COL := Color("#e3a663")  ## ... and colour (between LIT and LIT_HOT)
const DOOR_BAND := 3.5        ## ... dimmed from 1 m under each upper door's floor to this far over it
const DOOR_SPILL := 0.4       ## the cab's light on the stone beside the slot, at a stop with open doors: its
                              ## reach as a fraction of the travelling reach (spec "door_spill")
const FLIGHT_LAYER := 1 << 3  ## = openworld/speeder/collisions.gd FLIGHT_LAYER (spec "camera_stop")
const CLEAR_FROM := 1.2       ## camera "clear_from" default
const DECK_EASE := 8.0        ## m from a stop's "deck" over which the ride camera eases to the cab's eye
const DECK_MARGIN := 0.5      ## ... level while the cab's opening is within this of the deck's band
const DECK_UNDER := 1.0       ## a "deck" given as a float: its thickness
const PROBE_STEP := 0.25      ## the floor probe's step out of the door (m)
const PROBE_MAX := 60.0       ## ... and its reach

var spec: Dictionary = {}
var lift_id := ""
var stops: Array = []
var nrm := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var mouth := Vector3.ZERO
var cab := Vector3(2.6, 3.1, 2.3)
var vmax := 10.0
var ramp := 6.0
var cam_cfg: Dictionary = {}
var carriage: Node3D
var gates: Array = []          ## per stop {"left", "right", "slit", "dim", "hot", "spill"}
var side_bands: Array = []     ## [node, band top above the cab floor, the face's top y]
var far_halo: Node3D
var cab_y := 0.0
var cab_stop := 0              ## the stop the cab stands at (-1: between stops)
var trip: Dictionary = {}      ## an empty trip: {"from", "to", "t", "speed"}
var ride: Dictionary = {}      ## the ride with the walker (see _start_ride)
var called := -1               ## the stop the walker called the cab to
var vehicle: Node
var walker: Node3D
var _demo := false
var _fixed := -1.0
var _shot_ride: Array = []
var _start_yaw = null
var _expect := Vector3.INF
var door_squeeze: Array = []   ## [holder, axis]: the cab's light on the stone beside the slot (the door rule)
var _marks := false
var _marks_last := ""
var camera_stop: StaticBody3D  ## spec "camera_stop" (null: none)
var floor_reach: Array = []    ## per stop: m its floor reaches out of the door (the floor probe; -1: not yet)
var _probe_tries := 0


func setup_lift(world, opts: Dictionary, p_spec: Dictionary) -> void:
	spec = p_spec
	lift_id = String(spec.get("id", "lift"))
	stops = spec["stops"]
	nrm = (spec["normal"] as Vector3).normalized()
	right = Vector3.UP.cross(nrm).normalized()
	mouth = spec["at"]
	mouth.y = 0.0
	cab = spec.get("cab", cab)
	vmax = float(spec.get("speed", vmax))
	ramp = float(spec.get("ramp", ramp))
	cam_cfg = spec.get("camera", {})
	cab_stop = clampi(int(spec.get("home", 0)), 0, stops.size() - 1)
	cab_y = float(stops[cab_stop]["y"])
	process_priority = 50
	_check_fit()
	if spec.get("rail", null) != null and spec.get("edge", null) is Dictionary:
		push_warning("[lift] %s: both \"rail\" and \"edge\" are set; they are alternatives (the edge is drawn, the rail is not): drop one" % lift_id)
	_build_carriage(world)
	for i in stops.size():
		gates.append(_build_gate(world, i))
	if bool(spec.get("camera_stop", false)):
		_build_camera_stop()
	floor_reach.clear()
	for i in stops.size():
		floor_reach.append(-1.0)
	_probe_tries = 0
	set_physics_process(true)
	_demo = opts.has("lift-demo")
	_marks = opts.has("lift-marks")
	if opts.has("lift-pos"):
		_fixed = clampf(float(opts["lift-pos"]), 0.0, 1.0)
	if opts.has("lift-ride"):
		var parts := String(opts["lift-ride"]).split(":")
		if parts.size() == 3 and parts[0] == lift_id:
			_shot_ride = [clampi(int(parts[1]), 0, stops.size() - 1), clampi(int(parts[2]), 0, stops.size() - 1)]
	_update_visuals()
	print("[lift] %s: %d stops (y %s), cab %s, %.1f m/s" % [lift_id, stops.size(),
		str(stops.map(func(s): return float(s["y"]))), str(cab), vmax])


## Warn when the spec's cab does not fit its slot (it would stand through the face or the soffit).
func _check_fit() -> void:
	var slot: Vector2 = spec["slot"]
	if cab.x > slot.x - 2.0 * FRAME_T + 0.001:
		push_warning("[lift] %s: the cab (%.2f m wide) does not fit the slot (%.2f m; at most %.2f)" % [lift_id, cab.x, slot.x, slot.x - 2.0 * FRAME_T])
	if cab.z + RECESS + 0.12 > slot.y + 0.001:
		push_warning("[lift] %s: the cab (%.2f m deep) does not fit the slot (%.2f m; at most %.2f)" % [lift_id, cab.z, slot.y, slot.y - RECESS - 0.12])
	var hi := -INF
	var lo := INF
	for st in stops:
		hi = maxf(hi, float(st["y"]))
		lo = minf(lo, float(st["y"]))
	if hi + cab.y + HEADER > float(spec["top"]) + 0.001:
		push_warning("[lift] %s: at the top stop the cab's header (y %.2f) stands above the slot's head (y %.2f)" % [lift_id, hi + cab.y + HEADER, float(spec["top"])])
	if lo - SILL < float(spec["bottom"]) - 0.001:
		push_warning("[lift] %s: at the lowest stop the cab's sill (y %.2f) stands below the slot's foot (y %.2f)" % [lift_id, lo - SILL, float(spec["bottom"])])


## THE CAMERA STOP (spec "camera_stop"): a thin box over the slot's whole mouth on the flight layer,
## 0.12 m deep just inside the face; off during rides (_process).
func _build_camera_stop() -> void:
	camera_stop = StaticBody3D.new()
	camera_stop.name = "camera_stop"
	camera_stop.collision_layer = FLIGHT_LAYER
	camera_stop.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var y0: float = spec["bottom"]
	var y1: float = spec["top"]
	box.size = Vector3((spec["slot"] as Vector2).x + 0.1, y1 - y0, 0.12)
	cs.shape = box
	camera_stop.add_child(cs)
	add_child(camera_stop)
	camera_stop.transform = Transform3D(_frame(), mouth - nrm * 0.06 + Vector3.UP * ((y0 + y1) * 0.5))


## The ride camera's distance out of the face (along the normal) with the cab's floor at y (local).
func _cam_out_at(y: float) -> float:
	var y_lo := INF
	var y_hi := -INF
	for st in stops:
		y_lo = minf(y_lo, float(st["y"]))
		y_hi = maxf(y_hi, float(st["y"]))
	var f := smoothstep(0.0, 1.0, clampf((y - y_lo) / maxf(y_hi - y_lo, 0.01), 0.0, 1.0))
	var out := float(cam_cfg.get("out", 24.0))
	return lerpf(out, float(cam_cfg.get("out_top", out)), f)


## THE FLOOR PROBE (see the header): how far each stop's floor reaches out of its door on the walk
## layer (rays down along the slot's axis); then the warnings and the pool trim. Runs on the first
## physics frames after setup and again until every stop has found a floor (at most 240 frames: a
## lot's colliders may come a little after its actors).
func _physics_process(_delta: float) -> void:
	if not is_inside_tree():
		return
	_probe_tries += 1
	var space := get_world_3d().direct_space_state
	var found_all := true
	for i in stops.size():
		if float(floor_reach[i]) >= 0.0:
			continue
		var r := _probe_floor(space, i)
		if r > 0.0:
			floor_reach[i] = r
		else:
			found_all = false
	if not found_all and _probe_tries < 240:
		return
	set_physics_process(false)
	_floor_report()


## m the floor in front of stop i reaches out of the face (0: no floor at the door yet).
func _probe_floor(space: PhysicsDirectSpaceState3D, i: int) -> float:
	var sy := float(stops[i]["y"])
	var excl: Array[RID] = []
	var reach := 0.0
	var d := 0.3
	while d <= PROBE_MAX:
		var p := mouth + nrm * d
		var a := to_global(Vector3(p.x, sy + 0.5, p.z))
		var b := to_global(Vector3(p.x, sy - 0.6, p.z))
		var hit := {}
		for k in 4:
			var q := PhysicsRayQueryParameters3D.create(a, b, WALK_LAYER)
			q.exclude = excl
			hit = space.intersect_ray(q)
			# a figure (the walker, a person) standing there is no floor
			if not hit.is_empty() and hit.get("collider") is CharacterBody3D:
				excl.append(hit["rid"])
				hit = {}
				continue
			break
		if hit.is_empty():
			break
		reach = d
		d += PROBE_STEP
	return reach


func _floor_report() -> void:
	var y_lo := INF
	for st in stops:
		y_lo = minf(y_lo, float(st["y"]))
	var cf_set := cam_cfg.has("clear_from")
	var cf := float(cam_cfg.get("clear_from", CLEAR_FROM))
	var msg := "[lift] %s floors:" % lift_id
	for i in stops.size():
		var st: Dictionary = stops[i]
		var r := float(floor_reach[i])
		msg += " %s %.2f m;" % [st["name"], r]
		if r <= 0.0:
			continue
		var cam_out := _cam_out_at(float(st["y"]))
		if not cf_set and r > cf + 0.05 and r < cam_out - 1.0:
			push_warning("[lift] %s: camera \"clear_from\" is left at its default %.1f m but the floor in front of %s reaches %.2f m out (its edge and railing): set \"clear_from\" past them (about %.2f)" % [lift_id, cf, st["name"], r, r + 0.75])
		if float(st["y"]) > y_lo + 0.5 and r >= cam_out - 1.0 and not st.has("deck"):
			push_warning("[lift] %s: the floor in front of %s reaches %.2f m out, to the ride camera (%.1f m out): give the stop a \"deck\" (Vector2(reach, thickness)) or the cab hides under it" % [lift_id, st["name"], r, cam_out])
		# the doorway's pool no deeper than its floor
		if i < gates.size():
			var sp = gates[i].get("spill", null)
			var depth := _pool_depth(sp)
			if depth > r + 0.2:
				(sp as Node3D).scale.z = r / depth
				print("[lift] %s: the doorway pool at %s trimmed from %.2f to %.2f m (its floor's edge)" % [lift_id, st["name"], depth, r])
	print(msg)


## How far a doorway pool's holder reaches out of the face (its meshes' extent along the stop's z).
static func _pool_depth(sp) -> float:
	if not (sp is Node3D) or not is_instance_valid(sp):
		return 0.0
	var depth := 0.0
	var holder := sp as Node3D
	for c in holder.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		# the mesh's box in the holder's frame (a builder may put its meshes under a node of its own)
		var to_holder: Transform3D = holder.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else mi.transform
		var bb: AABB = to_holder * mi.get_aabb()
		depth = maxf(depth, bb.end.z)
	return depth


# =====================================================================================
# the static slot (called by the building's region with its DecoBuilder)
# =====================================================================================

## The slot's lining: two cheeks (cheek_shade: Callable(p, n) -> Color, the face's light edge), the
## dark back, the soffit at the top and the floor of the pit. The building leaves the slot's volume
## out of its own mass (at - normal * depth .. at, width either side, bottom .. top).
static func draw_slot(b, p_spec: Dictionary, cheek_shade, back_col := DEEP, step := 8.0) -> void:
	var n: Vector3 = (p_spec["normal"] as Vector3).normalized()
	var r := Vector3.UP.cross(n).normalized()
	var m: Vector3 = p_spec["at"]
	m.y = 0.0
	var hw: float = (p_spec["slot"] as Vector2).x * 0.5
	var sd: float = (p_spec["slot"] as Vector2).y
	var y0: float = p_spec["bottom"]
	var y1: float = p_spec["top"]
	var cuts := maxi(1, int(ceil((y1 - y0) / step)))
	for i in cuts:
		var ya := lerpf(y0, y1, float(i) / cuts)
		var yb := lerpf(y0, y1, float(i + 1) / cuts)
		for s in [-1.0, 1.0]:
			var e: Vector3 = m + r * (s * hw)
			b.quad(Vector3(e.x, ya, e.z), Vector3(e.x, ya, e.z) - n * sd, Vector3(e.x, yb, e.z) - n * sd,
				Vector3(e.x, yb, e.z), cheek_shade, -r * s)
		var k: Vector3 = m - n * sd
		b.quad(Vector3(k.x, ya, k.z) - r * hw, Vector3(k.x, ya, k.z) + r * hw, Vector3(k.x, yb, k.z) + r * hw,
			Vector3(k.x, yb, k.z) - r * hw, back_col, n)
	for yy in [[y1, Vector3.DOWN], [y0, Vector3.UP]]:
		var c: Vector3 = m
		c.y = float(yy[0])
		b.quad(c - r * hw, c + r * hw, c + r * hw - n * sd, c - r * hw - n * sd, DEEP, yy[1])
	# the rail: a faint warm strip up the back's middle, full height (the far read: a warm line);
	# "rail" and "edge" are alternatives: a spec with an "edge" gets no rail
	var rail = p_spec.get("rail", RAIL)
	if rail != null and not (p_spec.get("edge", null) is Dictionary):
		var fog0: float = b.fog
		b.fog = LIGHT_FOG
		var k2: Vector3 = m - n * (sd - 0.03)
		var rw := minf(0.25, hw * 0.2)
		b.quad(Vector3(k2.x, y0, k2.z) - r * rw, Vector3(k2.x, y0, k2.z) + r * rw, Vector3(k2.x, y1, k2.z) + r * rw,
			Vector3(k2.x, y1, k2.z) - r * rw, rail, n)
		b.fog = fog0
	_draw_edges(b, p_spec, m, n, r, hw, y0, y1)


## The far mark (spec "edge"): a lit line on the face at each cheek, starting over the lowest door's
## head, brightness rising from "low" there to "peak" at "full" of the height, and its narrow painted
## fall on the face beside it.
static func _draw_edges(b, p_spec: Dictionary, m: Vector3, n: Vector3, r: Vector3, hw: float, y0: float, y1: float) -> void:
	var e = p_spec.get("edge", null)
	if not (e is Dictionary):
		return
	var w := float(e.get("w", EDGE_W))
	var col: Color = e.get("col", EDGE_COL)
	var low := clampf(float(e.get("low", 0.0)), 0.0, 1.0)
	var peak := clampf(float(e.get("peak", 0.7)), 0.0, 1.0)
	var full := clampf(float(e.get("full", 0.33)), 0.01, 1.0)
	var fall := float(e.get("fall", 2.0))
	var fall_s := float(e.get("fall_s", 0.55))
	var fw: Vector2 = e.get("fall_w", Vector2(fall, fall))
	# the lines begin "clear" m over the lowest door's head (door high: the cab's opening and header)
	var y_door := INF
	for st in p_spec.get("stops", []):
		y_door = minf(y_door, float(st["y"]))
	var cab_h: float = (p_spec["cab"] as Vector3).y if p_spec.has("cab") else 3.0
	var y_start := y0
	if y_door < INF:
		y_start = clampf(y_door + cab_h + HEADER + float(e.get("clear", 2.0)), y0, y1 - 1.0)
	var y_full := maxf(lerpf(y0, y1, full), y_start + 1.0)
	# beside every door above the foot the line dims to "door" (the doorway's own light takes over,
	# and close up a full-bright line by the jamb glares)
	var door_k := clampf(float(e.get("door", 0.45)), 0.0, 1.0)
	var doors: Array = []
	for st in p_spec.get("stops", []):
		var sy := float(st["y"])
		if sy > y_full:
			doors.append(sy)
	var kf := func(y: float) -> float:
		var k := lerpf(low, 1.0, smoothstep(y_start, y_full, y))
		for sy: float in doors:
			var off := maxf(sy - 1.0 - y, y - (sy + DOOR_BAND))
			k *= lerpf(door_k, 1.0, smoothstep(0.0, 4.0, off))
		return k * peak
	var shade := func(p: Vector3, _n: Vector3) -> Color:
		return DEEP.lerp(col, kf.call(p.y))
	var fog0: float = b.fog
	var light0: float = b.light
	b.fog = LIGHT_FOG
	b.light = 0.0
	# the line: pieces through the ramp and round each door (so the gradients show)
	var ys: Array = []
	var pieces := 8
	for i in pieces + 1:
		ys.append(lerpf(y_start, y_full, float(i) / pieces))
	for sy: float in doors:
		for dy in [-5.0, -3.0, -1.0, DOOR_BAND, DOOR_BAND + 2.0, DOOR_BAND + 4.0]:
			if sy + dy > y_full + 0.01 and sy + dy < y1 - 0.01:
				ys.append(sy + dy)
	ys.append(y1)
	ys.sort()
	# the line's width: "w" low, easing to "w_top" as it reaches full strength (default: "w" all the way)
	var w_top := maxf(float(e.get("w_top", w)), 0.01)
	var plain := absf(w_top - w) < 0.001
	var wf := func(y: float) -> float:
		return lerpf(w, w_top, smoothstep(y_start, y_full, y))
	for s in [-1.0, 1.0]:
		var ea: Vector3 = m + r * (s * hw) + n * 0.02
		for i in ys.size() - 1:
			var ya: float = ys[i]
			var yb: float = ys[i + 1]
			if yb - ya < 0.01:
				continue
			var ba: Vector3 = ea + r * (s * float(wf.call(ya)))
			var bb: Vector3 = ea + r * (s * float(wf.call(yb)))
			var q := [Vector3(ea.x, ya, ea.z), Vector3(ba.x, ya, ba.z), Vector3(bb.x, yb, bb.z), Vector3(ea.x, yb, ea.z)]
			b.quad(q[0], q[1], q[2], q[3], shade, n)
		# its fall on the face beside it: segments along the line's middle, as strong as the line
		var wide: float = minf(fall, fw.x if s < 0.0 else fw.y)
		if wide < 0.05 or fall_s <= 0.0:
			continue
		var srcs: Array = []
		for i in ys.size() - 1:
			var ya: float = ys[i]
			var yb: float = ys[i + 1]
			if yb - ya < 0.01:
				continue
			var ca: Vector3 = m + r * (s * (hw + float(wf.call(ya)) * 0.5)) + n * 0.05
			var cb: Vector3 = m + r * (s * (hw + float(wf.call(yb)) * 0.5)) + n * 0.05
			var src = Paint.segment(Vector3(ca.x, ya, ca.z), Vector3(cb.x, yb, cb.z), fall, fall_s * 2.0 * float(kf.call(ya)), Light.WARM, 1.0)
			src.sb = fall_s * 2.0 * float(kf.call(yb))
			srcs.append(src)
		if plain:
			var o: Vector3 = m + r * (s * (hw + w))
			o.y = y_start
			Paint.spill(b, o, r * (s * wide), Vector3(0, y1 - y_start, 0), 4, maxi(2, int(ceil((y1 - y_start) / 2.0))), n,
				srcs, 0.04, LIGHT_FOG)
			continue
		# a widening line: the fall in pieces, each starting at the line's outer edge there
		for i in ys.size() - 1:
			var ya: float = ys[i]
			var yb: float = ys[i + 1]
			if yb - ya < 0.01:
				continue
			var o2: Vector3 = m + r * (s * (hw + maxf(float(wf.call(ya)), float(wf.call(yb)))))
			o2.y = ya
			Paint.spill(b, o2, r * (s * wide), Vector3(0, yb - ya, 0), 4, maxi(1, int(ceil((yb - ya) / 2.0))), n,
				srcs, 0.04, LIGHT_FOG)
	b.fog = fog0
	b.light = light0


# =====================================================================================
# the moving parts
# =====================================================================================

func _frame() -> Basis:
	return Basis(right, Vector3.UP, nrm)


func _builder(world, holder: Node3D, tag: String):
	var b = world.new_builder(holder, "lift_" + tag)
	b.light = 0.0
	b.fog = LIGHT_FOG
	return b


## The cab and the light that travels with it, in the cab's frame: x right, y up from its floor,
## z out of the face (its open front at z = -RECESS).
func _build_carriage(world) -> void:
	carriage = Node3D.new()
	carriage.name = "cab"
	add_child(carriage)
	carriage.basis = _frame()
	var b = _builder(world, carriage, "cab")
	var hw := cab.x * 0.5
	var h := cab.y
	var z0 := -RECESS
	var z1 := -RECESS - cab.z
	var ft := FRAME_T
	door_squeeze.clear()
	# inside: the back wall (glowing, brighter low), the side walls, the ceiling with its lamp strip, the floor
	var back := func(p: Vector3, _n: Vector3) -> Color:
		return LIT_HOT.lerp(LIT.darkened(0.3), clampf(p.y / h, 0.0, 1.0))
	var side := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.z - z1) / (z0 - z1), 0.0, 1.0)
		return CAB_SIDE.lerp(CAB_SIDE.darkened(0.55), t).lerp(LIT_HOT, 0.25 * (1.0 - clampf(p.y / h, 0.0, 1.0)))
	_grid(b, Vector3(-hw + ft, 0, z1), Vector3(2.0 * (hw - ft), 0, 0), Vector3(0, h, 0), 1, 4, back, Vector3(0, 0, 1))
	for s in [-1.0, 1.0]:
		_grid(b, Vector3(s * (hw - ft), 0, z1), Vector3(0, 0, cab.z), Vector3(0, h, 0), 3, 4, side, Vector3(-s, 0, 0))
	b.quad(Vector3(-hw + ft, 0.01, z1), Vector3(hw - ft, 0.01, z1), Vector3(hw - ft, 0.01, z0), Vector3(-hw + ft, 0.01, z0), CAB_FLOOR, Vector3.UP)
	b.quad(Vector3(-hw + ft, h, z1), Vector3(hw - ft, h, z1), Vector3(hw - ft, h, z0), Vector3(-hw + ft, h, z0), CAB_SIDE.darkened(0.45), Vector3.DOWN)
	b.quad(Vector3(-hw * 0.7, h - 0.01, z1 + 0.5), Vector3(hw * 0.7, h - 0.01, z1 + 0.5), Vector3(hw * 0.7, h - 0.01, z0 - 0.3),
		Vector3(-hw * 0.7, h - 0.01, z0 - 0.3), LIT_HOT, Vector3.DOWN)
	# the shell (jambs, header, sill, back), closed boxes standing 2 cm clear of the inner faces
	b.fog = 1.0
	var e := 0.02
	for s in [-1.0, 1.0]:
		_box(b, minf(s * hw, s * (hw - ft + e)), maxf(s * hw, s * (hw - ft + e)), -SILL, h + HEADER, z1 - 0.12, z0, FRAME)
	_box(b, -hw + ft - e, hw - ft + e, h + e, h + HEADER, z1 - 0.12, z0, FRAME)
	_box(b, -hw + ft - e, hw - ft + e, -SILL, -e, z1 - 0.12, z0, FRAME)
	_box(b, -hw + ft - e, hw - ft + e, -e, h + e, z1 - 0.12, z1 - e, FRAME)
	# one thin bar across the opening
	_box(b, -hw + ft, hw - ft, 1.04, 1.1, z0 - 0.09, z0 - 0.03, FRAME)
	b.fog = LIGHT_FOG
	# the light it throws: the slot's cheeks, the face either side, a faint crossed halo
	var srcs := _cab_srcs(h, hw, z0)
	var sw: float = (spec["slot"] as Vector2).x * 0.5
	var sd: float = (spec["slot"] as Vector2).y
	var below := 6.0
	var above := 8.5
	var top_stop := float(stops[stops.size() - 1]["y"])
	if spec.has("face_top"):
		above = clampf(float(spec["face_top"]) - top_stop - 0.1, 1.0, above)
	var fw: Vector2 = spec.get("face_w", Vector2(7.5, 7.5))
	var fg: Vector2 = spec.get("face_gain", Vector2(0.8, 0.8))
	for s in [-1.0, 1.0]:
		Paint.spill(b, Vector3(s * sw, -below, -sd), Vector3(0, 0, sd), Vector3(0, below + above, 0), 4, 24,
			Vector3(-s, 0, 0), srcs, 0.04, LIGHT_FOG, 0.3)
		var wide: float = fw.x if s < 0.0 else fw.y
		if wide > 0.05:
			# its own holder at the jamb: at a stop with the doors open it is squeezed toward the jamb
			# (_update_visuals, spec "door_spill")
			var fh := Node3D.new()
			fh.name = "face_spill_%s" % ("l" if s < 0.0 else "r")
			carriage.add_child(fh)
			fh.position = Vector3(s * sw, 0.0, 0.0)
			var bf = _builder(world, fh, "face")
			Paint.spill(bf, Vector3(0.0, -below, 0.0), Vector3(s * wide, 0, 0), Vector3(0, below + above, 0),
				maxi(2, int(ceil(wide / 0.55))), 28, Vector3(0, 0, 1), _cab_srcs(h, hw, z0, fh.position), 0.06, LIGHT_FOG,
				fg.x if s < 0.0 else fg.y)
			bf.commit()
			door_squeeze.append([fh, Vector3(1, 0, 0)])
	b.commit()
	# the halo in the face's plane: its own holder, squeezed with the face's spill at an open door
	var halo := Node3D.new()
	halo.name = "halo"
	carriage.add_child(halo)
	halo.position = Vector3(0, h * 0.5, z0 + 0.6)
	var bg = _builder(world, halo, "halo")
	bg.glow(Vector3.ZERO, 3.6, LIT, 0.5, 2.0, LIGHT_FOG, 0.8, 1.2)
	bg.commit()
	door_squeeze.append([halo, Vector3(1, 0, 0)])
	# the far halo: wide and weak, so the cab reads as more than a pip from a few hundred metres; its
	# own holder, shown only to a far camera (close up it would be a round bloom on the wall)
	far_halo = Node3D.new()
	far_halo.name = "far_halo"
	carriage.add_child(far_halo)
	far_halo.position = Vector3(0, h * 0.5, z0 + 0.8)
	var bh = _builder(world, far_halo, "far_halo")
	bh.glow(Vector3.ZERO, 7.0, LIT, 0.16, 2.0, LIGHT_FOG, 0.9, 1.3)
	bh.commit()
	# the faces beside the slot at right angles to it: their spill in BAND m bands, cut as the cab rises
	for sf: Dictionary in spec.get("side_faces", []):
		var fx := float(sf["x"])
		var fn := Vector3(signf(float(sf.get("facing", 1.0))), 0, 0)
		var reach := float(sf.get("reach", 8.0))
		var nb := int(ceil((below + above) / BAND))
		for k in nb:
			var ya := -below + k * BAND
			var holder := Node3D.new()
			carriage.add_child(holder)
			var bb = _builder(world, holder, "side")
			Paint.spill(bb, Vector3(fx, ya, 0.0), Vector3(0, 0, reach), Vector3(0, BAND, 0), maxi(2, int(ceil(reach / 0.6))), 2,
				fn, srcs, 0.06, LIGHT_FOG, 0.6)
			bb.commit()
			side_bands.append([holder, ya + BAND, float(sf.get("top", INF))])
			door_squeeze.append([holder, Vector3(0, 0, 1)])
	var side_halo := Node3D.new()
	carriage.add_child(side_halo)
	side_halo.position = Vector3(0, h * 0.5, z0 + 0.6)
	side_halo.rotation.y = PI * 0.5
	var b2 = _builder(world, side_halo, "halo")
	b2.glow(Vector3.ZERO, 3.6, LIT, 0.3, 2.0, LIGHT_FOG, 0.55, 1.2)
	b2.commit()
	# its reach out of the face (its own x, turned onto the normal) is squeezed at an open door too
	door_squeeze.append([side_halo, Vector3(1, 0, 0)])


## The cab's light sources (its lit inside at the open front and its ceiling strip), in the cab's
## frame moved by -off (a holder standing at off in that frame).
static func _cab_srcs(h: float, hw: float, z0: float, off := Vector3.ZERO) -> Array:
	return [Paint.point(Vector3(0, h * 0.5, z0 + 0.3) - off, 7.0, 1.5, Light.WARM, 0.5),
		Paint.segment(Vector3(-hw, h, z0 + 0.1) - off, Vector3(hw, h, z0 + 0.1) - off, 6.0, 0.8, Light.WARM, 0.5)]


## How open stop i's doors are (0 shut .. 1 open): the cab within 0.6 m of its floor.
func door_open(i: int) -> float:
	return 1.0 - smoothstep(0.03, 0.6, absf(cab_y - float(stops[i]["y"])))


## Gate leaves, slit, call lamp and doorway spill of stop i, in the stop's frame (origin: the slot's
## centre on the face at the stop's floor).
func _build_gate(world, i: int) -> Dictionary:
	var stop: Dictionary = stops[i]
	var g := {}
	var root := Node3D.new()
	root.name = "stop_%d" % i
	add_child(root)
	root.transform = Transform3D(_frame(), mouth + Vector3.UP * float(stop["y"]))
	var sw: float = (spec["slot"] as Vector2).x * 0.5
	var dh: float = float(stop.get("door_h", cab.y + HEADER))
	for s in [-1.0, 1.0]:
		var leaf := Node3D.new()
		root.add_child(leaf)
		var b = _builder(world, leaf, "leaf")
		b.fog = 1.0
		_box(b, minf(s * 0.03, s * sw), maxf(s * 0.03, s * sw), 0.0, dh, -0.1, -0.05, LEAF)
		b.commit()
		g["left" if s < 0.0 else "right"] = leaf
	var slit := Node3D.new()
	root.add_child(slit)
	var bs = _builder(world, slit, "slit")
	bs.quad(Vector3(-0.12, 0.05, -0.2), Vector3(0.12, 0.05, -0.2), Vector3(0.12, dh - 0.05, -0.2), Vector3(-0.12, dh - 0.05, -0.2), SLIT, Vector3(0, 0, 1))
	bs.commit()
	g["slit"] = slit
	# the call lamp: a small lit square on the face right of the door (dim: waiting; hot: called)
	var e = spec.get("edge", null)
	var ew := 0.0
	if e is Dictionary:
		ew = maxf(float(e.get("w", EDGE_W)), float(e.get("w_top", e.get("w", EDGE_W))))
	var lamp_at := Vector3(sw + (ew + 0.4 if e is Dictionary else 0.55), 1.45, 0.03)
	for kind in ["dim", "hot"]:
		var ln := Node3D.new()
		root.add_child(ln)
		var bl = _builder(world, ln, "lamp")
		var col: Color = SLIT if kind == "dim" else LIT_HOT
		bl.quad(lamp_at + Vector3(-0.11, -0.11, 0), lamp_at + Vector3(0.11, -0.11, 0), lamp_at + Vector3(0.11, 0.11, 0),
			lamp_at + Vector3(-0.11, 0.11, 0), col, Vector3(0, 0, 1))
		bl.glow(lamp_at + Vector3(0, 0, 0.02), 0.55 if kind == "dim" else 0.8, LIT, 0.35 if kind == "dim" else 0.8, 2.0, LIGHT_FOG)
		bl.commit()
		g[kind] = ln
	# the lit doorway's spill on the floor in front (visible while the cab stands here)
	var sp := Node3D.new()
	root.add_child(sp)
	var bf = _builder(world, sp, "door")
	var ap: Vector3 = stop.get("apron", Vector3(sw + 2.0, sw + 2.0, 6.0))
	Paint.spill(bf, Vector3(-ap.x, 0.03, 0.0), Vector3(ap.x + ap.y, 0, 0), Vector3(0, 0, ap.z),
		maxi(2, int(ceil((ap.x + ap.y) / 0.5))), maxi(2, int(ceil(ap.z / 0.5))), Vector3.UP,
		[Paint.point(Vector3(0, 2.2, 0.6), 7.5, 0.55, Light.WARM, 0.5),
			Paint.point(Vector3(0, 2.6, minf(3.0, ap.z * 0.5)), 8.0, 0.35, Light.WARM, 0.5)], 0.0, LIGHT_FOG)
	bf.commit()
	g["spill"] = sp
	# the walk blocker across the mouth (never crossed on foot; the ride poses him directly)
	var body := StaticBody3D.new()
	body.name = "mouth_block"
	body.collision_layer = WALK_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(sw * 2.0, dh, 0.1)
	shape.shape = box
	shape.position = Vector3(0, dh * 0.5, -0.075)
	body.add_child(shape)
	root.add_child(body)
	g["block"] = body
	return g


## A closed box in a holder's frame (faces looking up or down DEEP).
func _box(b, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col) -> void:
	var p := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0),
		Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1)]
	b.quad(p[4], p[5], p[6], p[7], col, Vector3(0, 0, 1))
	b.quad(p[0], p[1], p[2], p[3], col, Vector3(0, 0, -1))
	b.quad(p[0], p[3], p[7], p[4], col, Vector3(-1, 0, 0))
	b.quad(p[1], p[2], p[6], p[5], col, Vector3(1, 0, 0))
	b.quad(p[3], p[2], p[6], p[7], DEEP, Vector3.UP)
	b.quad(p[0], p[1], p[5], p[4], DEEP, Vector3.DOWN)


## A flat face cut into nu x nv cells (so a per-vertex shade shows its gradient).
func _grid(b, o: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, shade, n: Vector3) -> void:
	for j in nv:
		for i in nu:
			var a := o + u * (float(i) / nu) + v * (float(j) / nv)
			b.quad(a, a + u / nu, a + u / nu + v / nv, a + v / nv, shade, n)


# =====================================================================================
# motion
# =====================================================================================

## Travel time over dist at speed factor k: sinusoidal ramps of `ramp` s at both ends.
func travel_time(dist: float, k := 1.0) -> float:
	if dist <= 0.0:
		return 0.0
	var v := vmax * k
	if dist < v * ramp:
		v = dist / ramp
	return dist / v + ramp


## Distance covered t s into a trip of dist.
func travel_s(dist: float, t: float, k := 1.0) -> float:
	if dist <= 0.0:
		return 0.0
	var v := vmax * k
	if dist < v * ramp:
		v = dist / ramp
	var total := dist / v + ramp
	t = clampf(t, 0.0, total)
	if t < ramp:
		return v * (t * 0.5 - ramp / TAU * sin(PI * t / ramp))
	if t > total - ramp:
		var r := total - t
		return dist - v * (r * 0.5 - ramp / TAU * sin(PI * r / ramp))
	return v * ramp * 0.5 + v * (t - ramp)


func _trip_y(a: int, b: int, t: float, k := 1.0) -> float:
	var ya := float(stops[a]["y"])
	var yb := float(stops[b]["y"])
	return ya + signf(yb - ya) * travel_s(absf(yb - ya), t, k)


func next_stop(i: int) -> int:
	var st: Dictionary = stops[i]
	if st.has("next"):
		return int(st["next"])
	if stops.size() == 2:
		return 1 - i
	return (i + 1) % stops.size()


## The walker's spot inside the cab at height y (local).
func cab_spot(y: float) -> Vector3:
	return mouth - nrm * (RECESS + cab.z * 0.5) + Vector3.UP * y


func _stand(i: int) -> Vector3:
	return stops[i]["stand"]


## Where the walk-out from stop i ends (local).
func arrive_spot(i: int) -> Vector3:
	return stops[i].get("arrive", stops[i]["stand"])


## The point on the slot's axis AXIS_OUT m outside the face at stop i's floor (local).
func _axis_point(i: int) -> Vector3:
	return mouth + nrm * AXIS_OUT + Vector3.UP * float(stops[i]["y"])


## The direction stop i's arrival faces (its "look", horizontal, local).
func _look(i: int) -> Vector3:
	var l: Vector3 = stops[i].get("look", -nrm)
	l.y = 0.0
	return l.normalized() if l.length() > 0.01 else -nrm


static func _path_len(path: Array) -> float:
	var l := 0.0
	for k in path.size() - 1:
		l += Vector2((path[k + 1] as Vector3).x - (path[k] as Vector3).x, (path[k + 1] as Vector3).z - (path[k] as Vector3).z).length()
	return l


## [position, direction of travel] dist m along a polyline (horizontal lengths).
static func _path_at(path: Array, dist: float) -> Array:
	var left := maxf(dist, 0.0)
	var dir := Vector3.ZERO
	for k in path.size() - 1:
		var a: Vector3 = path[k]
		var b: Vector3 = path[k + 1]
		var l := Vector2(b.x - a.x, b.z - a.z).length()
		if l < 1e-4:
			continue
		dir = b - a
		if left <= l:
			return [a.lerp(b, left / l), dir]
		left -= l
	if dir == Vector3.ZERO:
		dir = Vector3(0, 0, 1)
	return [path[path.size() - 1], dir]


# =====================================================================================
# the ride
# =====================================================================================

func _start_ride(from: int, to: int, p0_local: Vector3) -> void:
	var ya := float(stops[from]["y"])
	var yb := float(stops[to]["y"])
	var p0 := Vector3(p0_local.x, ya, p0_local.z)
	# in: onto the slot's axis outside the face, then straight in (never through a jamb); out: the same
	var path_in := [p0, _axis_point(from), cab_spot(ya)]
	var arrive := arrive_spot(to)
	arrive.y = yb
	var path_out := [cab_spot(yb), _axis_point(to), arrive]
	var len_in := _path_len(path_in)
	var len_out := _path_len(path_out)
	# at the walking pace (the pose is set for it); the caps only guard a spec's far-off spot
	var t_in := clampf(len_in / WALK_SPEED, 0.6, 12.0)
	var t1 := t_in + TURN_S + PAUSE_S
	var t2 := t1 + travel_time(absf(yb - ya))
	var t3 := t2 + PAUSE_S
	var t_out := clampf(len_out / WALK_SPEED, 0.6, 12.0)
	var walk_dir: Vector3 = _path_at(path_out, len_out)[1]
	var turn := TURN_S if absf(angle_difference(_yaw_of(walk_dir), _yaw_of(_look(to)))) > 0.17 else 0.0
	ride = {"from": from, "to": to, "tau": 0.0, "p0": p0, "active": walker._active,
		"path_in": path_in, "len_in": len_in, "path_out": path_out, "len_out": len_out,
		"t_in": t_in, "t1": t1, "t2": t2, "t3": t3, "t_out": t3 + t_out, "t4": t3 + t_out + turn}
	_start_yaw = null
	cab_stop = from
	trip.clear()
	called = -1
	walker._active = false
	walker.velocity = Vector3.ZERO
	vehicle.set_meta(META_RIDE, self)
	print("[lift] %s: ride %s -> %s, %.1f s (travel %.1f s)" % [lift_id, stops[from]["name"], stops[to]["name"], ride["t4"], t2 - t1])


## The ride's cab height at tau.
func _ride_cab_y(tau: float) -> float:
	var t1: float = ride["t1"]
	return _trip_y(int(ride["from"]), int(ride["to"]), tau - t1)


## Walker pose at tau: [local position, global yaw, gait, walked distance].
func _ride_walker(tau: float) -> Array:
	var to := int(ride["to"])
	var t_in: float = ride["t_in"]
	var path_in: Array = ride["path_in"]
	var len_in: float = ride["len_in"]
	var out_yaw := _yaw_of(nrm)
	if tau < t_in:
		var at: Array = _path_at(path_in, len_in * clampf(tau / t_in, 0.0, 1.0))
		return [at[0], _yaw_of(at[1]), 1.0, len_in * clampf(tau / t_in, 0.0, 1.0)]
	var in_yaw := _yaw_of(_path_at(path_in, len_in)[1])
	if tau < t_in + TURN_S:
		var f2 := smoothstep(0.0, 1.0, (tau - t_in) / TURN_S)
		return [path_in[path_in.size() - 1], lerp_angle(in_yaw, out_yaw, f2), 0.35, len_in + 0.25 * f2]
	var t3: float = ride["t3"]
	if tau < t3:
		return [cab_spot(_ride_cab_y(tau)), out_yaw, 0.0, len_in + 0.25]
	var path_out: Array = ride["path_out"]
	var len_out: float = ride["len_out"]
	var t_out: float = ride["t_out"]
	var f3 := clampf((tau - t3) / maxf(t_out - t3, 0.01), 0.0, 1.0)
	var o: Array = _path_at(path_out, len_out * f3)
	var walked := len_in + 0.25 + len_out * f3
	if tau < t_out:
		return [o[0], _yaw_of(o[1]), 1.0, walked]
	# the last turn, to face the stop's "look" (open-world walking follows the camera's yaw)
	var f4 := smoothstep(0.0, 1.0, (tau - t_out) / maxf(float(ride["t4"]) - t_out, 0.01))
	return [o[0], lerp_angle(_yaw_of(o[1]), _yaw_of(_look(to)), f4), 0.35 * (1.0 - f4), walked + 0.25 * f4]


## The player's yaw (rig forward = (sin yaw, 0, cos yaw)) for a local direction.
func _yaw_of(dir_local: Vector3) -> float:
	var d := global_basis * dir_local
	return atan2(d.x, d.z)


func _pose_walker(tau: float) -> void:
	var w: Array = _ride_walker(tau)
	var gp := to_global(w[0])
	walker.global_position = gp
	walker.yaw = float(w[1])
	var stride: float = walker.stride_world
	if walker.rig != null and walker.rig.has_method("stride_m"):
		stride = walker.rig.stride_m(1.0)
	walker.gait = float(w[2])
	walker.phase = 0.25 + float(w[3]) / maxf(stride, 0.3)
	walker._apply_pose(WALK_SPEED * float(w[2]))
	walker.velocity = Vector3.ZERO
	_expect = gp
	if "_last_floor" in vehicle:
		vehicle._last_floor = gp


func _finish_ride(place: bool) -> void:
	var to := int(ride.get("to", cab_stop))
	if is_instance_valid(vehicle):
		if vehicle.has_meta(META_RIDE) and vehicle.get_meta(META_RIDE) == self:
			vehicle.remove_meta(META_RIDE)
		if place and _can_place():
			var spot := arrive_spot(to)
			spot.y = float(stops[to]["y"])
			var gp := to_global(spot)
			walker.global_position = gp + Vector3.UP * 0.02
			walker.velocity = Vector3.ZERO
			walker.reset_motion()
			walker.yaw = _yaw_of(_look(to))
			walker._apply_pose(0.0)
			if "_last_floor" in vehicle:
				vehicle._last_floor = gp
		elif not place and not ride.is_empty() and _shot_ride.is_empty() and _can_place():
			# a dropped ride never leaves him in the slot, in its mouth or in a mouth blocker (the walk
			# layer would hold him there, or he would fall down the shaft): the nearest stop's door
			_set_down_if_inside()
		if is_instance_valid(walker) and vehicle.is_walking() and vehicle.pilot.active and not ride.is_empty():
			walker._active = bool(ride.get("active", not Sim.shot_mode))
	ride.clear()
	_expect = Vector3.INF


## True when the local point p is inside the slot, in its mouth or in a stop's mouth blocker (with the
## walker's own radius round it): from the slot's back to GUARD_OUT m out of the face, across the
## slot's width plus GUARD_SIDE either side, from the slot's foot to its head.
func in_slot_or_mouth(p: Vector3) -> bool:
	var q := p - mouth
	var out := q.dot(nrm)
	var lat := absf(q.dot(right))
	var sw: float = (spec["slot"] as Vector2).x * 0.5
	var sd: float = (spec["slot"] as Vector2).y
	return out > -sd - 0.1 and out < GUARD_OUT and lat < sw + GUARD_SIDE \
		and p.y > float(spec["bottom"]) - 1.0 and p.y < float(spec["top"]) + 1.0


## The drop guard: if he stands in the slot, its mouth or a blocker, set him on the nearest stop's
## standing spot (on its floor, facing out of the slot) and feed the fall guard.
func _set_down_if_inside() -> void:
	var p := to_local(walker.global_position)
	if not in_slot_or_mouth(p):
		return
	var i := _nearest_stop(p.y)
	var spot := _stand(i)
	spot.y = float(stops[i]["y"])
	var gp := to_global(spot)
	walker.global_position = gp + Vector3.UP * 0.02
	walker.velocity = Vector3.ZERO
	walker.reset_motion()
	walker.yaw = _yaw_of(nrm)
	walker._apply_pose(0.0)
	if "_last_floor" in vehicle:
		vehicle._last_floor = gp
	print("[lift] %s: the dropped ride left him in the slot - set down at %s" % [lift_id, stops[i]["name"]])


## Drop the ride without touching the walker (unless he is in the slot or its mouth: the drop
## guard above); the cab completes its trip empty.
## Placing him needs this node, him and the vehicle in the tree (not on a quit or a scene switch).
func _can_place() -> bool:
	return is_inside_tree() and is_instance_valid(walker) and walker.is_inside_tree() \
		and is_instance_valid(vehicle) and vehicle.is_inside_tree() and vehicle.is_walking()


func _drop_ride(why: String) -> void:
	var tau: float = ride["tau"]
	var t1: float = ride["t1"]
	var t2: float = ride["t2"]
	var from := int(ride["from"])
	var to := int(ride["to"])
	if tau > t1 and tau < t2:
		trip = {"from": from, "to": to, "t": tau - t1, "speed": 1.0}
		cab_stop = -1
	elif tau >= t2:
		cab_stop = to
	print("[lift] %s: ride dropped (%s)" % [lift_id, why])
	_finish_ride(false)


# =====================================================================================
# the camera (speeder/camera.gd asks while META_RIDE is set)
# =====================================================================================

## The walking boom's yaw during the ride: the yaw it had when the ride began, then the arrival's.
func boom_yaw(current: float) -> float:
	if ride.is_empty():
		return current
	if _start_yaw == null:
		# a shot (--lift-ride) starts from the boom looking at the door; so does a ride begun with the
		# boom more than camera "start_cut" degrees off the door-facing yaw (the ride-start cut)
		var door := _cam_yaw_of(-nrm)
		_start_yaw = current if _shot_ride.is_empty() else door
		if cam_cfg.has("start_cut") and absf(angle_difference(current, door)) > deg_to_rad(float(cam_cfg["start_cut"])):
			_start_yaw = door
	var tau: float = ride["tau"]
	if tau < (float(ride["t1"]) + float(ride["t2"])) * 0.5:
		return float(_start_yaw)
	return _cam_yaw_of(stops[int(ride["to"])].get("look", -nrm) as Vector3)


## The camera's yaw (its view along -z) looking along a local direction.
func _cam_yaw_of(dir_local: Vector3) -> float:
	var look := global_basis * dir_local
	return atan2(-look.x, -look.z)


## The outside shot for a cab floor at y (local): [camera, aim, sweep start just outside the face],
## global, before any clearing. The shot widens from "out"/"side" at the lowest stop to
## "out_top"/"side_top" at the highest.
func shot_points(y_cam_floor: float, y_aim_floor: float) -> Array:
	var y_lo := float(stops[0]["y"])
	var y_hi := y_lo
	for st in stops:
		y_lo = minf(y_lo, float(st["y"]))
		y_hi = maxf(y_hi, float(st["y"]))
	var f := clampf((y_cam_floor - y_lo) / maxf(y_hi - y_lo, 0.01), 0.0, 1.0)
	f = smoothstep(0.0, 1.0, f)
	var out := float(cam_cfg.get("out", 24.0))
	var side := float(cam_cfg.get("side", 7.0))
	out = lerpf(out, float(cam_cfg.get("out_top", out)), f)
	side = lerpf(side, float(cam_cfg.get("side_top", side)), f)
	var pc := mouth + nrm * out + right * side
	pc.y = y_cam_floor + 1.6 + float(cam_cfg.get("rise", 0.8))
	# near a stop's "deck" the camera eases to the cab's eye height (it stays on the cab's side of
	# that floor; DEEP FLOORS in the header)
	var k := deck_weight(y_aim_floor)
	if k > 0.0:
		pc.y = lerpf(pc.y, y_aim_floor + 1.45, k)
	var aim_l := cab_spot(y_aim_floor) + Vector3.UP * 1.45
	# the sweep runs level at the camera's own height, from "clear_from" out to the camera: it never
	# crosses a floor between the cab's height and the camera's (a lagging or rising shot)
	var start := mouth + nrm * float(cam_cfg.get("clear_from", CLEAR_FROM)) + Vector3.UP * pc.y
	return [to_global(pc), to_global(aim_l), to_global(start)]


## How far the ride camera is drawn to the cab's eye height with the cab's floor at y (local): 1 while
## the cab's opening is within DECK_MARGIN of a stop's "deck" (its floor's band: the stop's y down by
## the deck's thickness), easing to 0 over "deck_ease" m (camera spec, default DECK_EASE); 0 without
## decks.
func deck_weight(y: float) -> float:
	var k := 0.0
	var ease_m := float(cam_cfg.get("deck_ease", DECK_EASE))
	for st in stops:
		var dk = st.get("deck", null)
		if dk == null:
			continue
		var under := DECK_UNDER
		if dk is Vector2:
			under = (dk as Vector2).y
		var ft := float(st["y"])
		var fb := ft - under
		var lo := fb - cab.y - DECK_MARGIN
		var hi := ft + DECK_MARGIN
		var dist := maxf(0.0, maxf(lo - y, y - hi))
		k = maxf(k, 1.0 - smoothstep(0.0, maxf(ease_m, 0.01), dist))
	return k


## Blend of the boom's pose with the outside travelling shot: [position, basis, aim point]. clear:
## the camera's own sweep (Callable(from, to) -> Vector3), run from just outside the slot's mouth.
func camera_pose(boom_pos: Vector3, boom_basis: Basis, boom_aim: Vector3, clear = null) -> Array:
	if ride.is_empty():
		return [boom_pos, boom_basis, boom_aim]
	var tau: float = ride["tau"]
	var t1: float = ride["t1"]
	var t2: float = ride["t2"]
	var w := smoothstep(0.3, t1 + BLEND_IN, tau) * (1.0 - smoothstep(t2 - BLEND_OUT, float(ride["t4"]), tau))
	if w <= 0.0:
		return [boom_pos, boom_basis, boom_aim]
	var lag := float(cam_cfg.get("lag", 0.8))
	var pts: Array = shot_points(_ride_cab_y(tau - lag), _ride_cab_y(tau))
	var cam_g: Vector3 = pts[0]
	var aim_g: Vector3 = pts[1]
	if clear is Callable and (clear as Callable).is_valid():
		cam_g = (clear as Callable).call(pts[2], cam_g)
	aim_g += Vector3.UP * _frame_shift(_ride_cab_y(tau), cam_g, aim_g)
	# the view turns toward the blended aim from the blended position (the cab stays in frame
	# through the blend); the boom's own offset from its aim line fades out with w
	var pos := boom_pos.lerp(cam_g, w)
	var aim := boom_aim.lerp(aim_g, w)
	var d0 := boom_aim - boom_pos
	var off := angle_difference(atan2(-d0.x, -d0.z), boom_basis.get_euler().y) if Vector2(d0.x, d0.z).length() > 0.1 else 0.0
	var dir := aim - pos
	var yaw := atan2(-dir.x, -dir.z) + off * (1.0 - w) if Vector2(dir.x, dir.z).length() > 0.1 else boom_basis.get_euler().y
	return [pos, Basis(Vector3.UP, yaw), aim]


## How far the shot's aim (the frame's centre, after the lens shift) sits ABOVE the cab's aim point so
## the cab stands at the spec's "frame" place: 0 centred, + the cab high in the frame.
func _frame_shift(y_cab: float, cam_g: Vector3, aim_g: Vector3) -> float:
	var fr: Vector2 = cam_cfg.get("frame", Vector2.ZERO)
	if fr == Vector2.ZERO:
		return 0.0
	var y_lo := INF
	var y_hi := -INF
	for st in stops:
		y_lo = minf(y_lo, float(st["y"]))
		y_hi = maxf(y_hi, float(st["y"]))
	var f := clampf((y_cab - y_lo) / maxf(y_hi - y_lo, 0.01), 0.0, 1.0)
	var place := lerpf(fr.x, fr.y, f)
	var fov := 70.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		fov = cam.fov
	var depth := Vector2(aim_g.x - cam_g.x, aim_g.z - cam_g.z).length()
	return -place * depth * tan(deg_to_rad(fov) * 0.5)


## The wide far halo only for a far camera: it grows from nothing at FAR_HALO_FROM to its full size at
## FAR_HALO_FULL (its holder scaled round the halo's centre: the glow's strength is baked into the
## shared glow material's vertices, so a scale is the cheap fade; its weak peak stays, its reach grows).
func _update_far_halo() -> void:
	if not is_instance_valid(far_halo) or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := cam.global_position.distance_to(far_halo.global_position)
	var f := smoothstep(FAR_HALO_FROM, FAR_HALO_FULL, d)
	far_halo.visible = f > 0.01
	if far_halo.visible:
		far_halo.scale = Vector3.ONE * f


# =====================================================================================
# frame loop
# =====================================================================================

func _find_vehicle() -> void:
	if is_instance_valid(vehicle):
		return
	vehicle = get_tree().get_first_node_in_group("speeder_vehicle")
	walker = null
	if vehicle != null and "pilot" in vehicle and is_instance_valid(vehicle.pilot):
		walker = vehicle.pilot.walker


func _process(delta: float) -> void:
	_find_vehicle()
	if not ride.is_empty():
		_step_ride(delta)
	elif not _shot_ride.is_empty() and is_instance_valid(walker) and vehicle.is_walking():
		var from: int = _shot_ride[0]
		_start_ride(from, int(_shot_ride[1]), _stand(from))
		_step_ride(0.0)
	else:
		_step_cab(delta)
		_offer()
	_update_visuals()
	if is_instance_valid(camera_stop):
		camera_stop.collision_layer = FLIGHT_LAYER if ride.is_empty() else 0


func _step_ride(delta: float) -> void:
	if not is_instance_valid(vehicle) or not is_instance_valid(walker) or not vehicle.is_walking() or not vehicle.pilot.active:
		_drop_ride("he left on foot or boarded the speeder")
		return
	if _expect.is_finite() and walker.global_position.distance_to(_expect) > 0.5:
		_drop_ride("he was moved")
		return
	ride["tau"] = Sim.t if not _shot_ride.is_empty() else float(ride["tau"]) + delta
	var tau: float = ride["tau"]
	cab_y = _ride_cab_y(tau)
	cab_stop = -1 if tau > float(ride["t1"]) and tau < float(ride["t2"]) else (int(ride["from"]) if tau <= float(ride["t1"]) else int(ride["to"]))
	_pose_walker(minf(tau, float(ride["t4"])))
	var dest := String(stops[int(ride["to"])]["name"])
	_set_prompt(("F · Aufzug nach " if tau < 0.0 else "AUFZUG · nach ") + dest)
	if tau >= float(ride["t4"]) and _shot_ride.is_empty():
		cab_stop = int(ride["to"])
		cab_y = float(stops[cab_stop]["y"])
		_finish_ride(true)
		_set_prompt("")


## The cab without a rider: fixed (--lift-pos), demo loop, or a trip (called / finishing a dropped ride).
func _step_cab(delta: float) -> void:
	if _fixed >= 0.0:
		cab_y = lerpf(float(stops[0]["y"]), float(stops[stops.size() - 1]["y"]), _fixed)
		cab_stop = -1 if _fixed > 0.001 and _fixed < 0.999 else (0 if _fixed <= 0.001 else stops.size() - 1)
		return
	if _demo:
		var a := 0
		var b := stops.size() - 1
		var dur := travel_time(absf(float(stops[b]["y"]) - float(stops[a]["y"])))
		var dwell := 5.0
		var t := fposmod(Sim.t if Sim.shot_mode else float(Time.get_ticks_msec()) * 0.001, 2.0 * (dur + dwell))
		if t < dwell:
			cab_y = float(stops[a]["y"])
			cab_stop = a
		elif t < dwell + dur:
			cab_y = _trip_y(a, b, t - dwell)
			cab_stop = -1
		elif t < 2.0 * dwell + dur:
			cab_y = float(stops[b]["y"])
			cab_stop = b
		else:
			cab_y = _trip_y(b, a, t - 2.0 * dwell - dur)
			cab_stop = -1
		return
	if trip.is_empty():
		if cab_stop >= 0:
			cab_y = float(stops[cab_stop]["y"])
		return
	trip["t"] = float(trip["t"]) + delta
	var k := float(trip["speed"])
	var a2 := int(trip["from"])
	var b2 := int(trip["to"])
	cab_y = _trip_y(a2, b2, float(trip["t"]), k)
	if float(trip["t"]) >= travel_time(absf(float(stops[b2]["y"]) - float(stops[a2]["y"])), k):
		cab_stop = b2
		cab_y = float(stops[b2]["y"])
		trip.clear()
		# a call made while this trip ran (to another stop): go on there now
		if called >= 0 and called != cab_stop:
			_dispatch(called)


## Send the empty cab to stop i (it comes at CALL_SPEEDUP x speed).
func _dispatch(i: int) -> void:
	var from := cab_stop
	if from < 0:
		from = _nearest_stop(cab_y)
	if from == i:
		cab_stop = i
		return
	trip = {"from": from, "to": i, "t": 0.0, "speed": CALL_SPEEDUP}
	cab_stop = -1


## The stop whose zone the walker stands in (-1: none).
func zone_of_walker() -> int:
	if not is_instance_valid(walker) or not is_instance_valid(vehicle) or not vehicle.is_walking() or not vehicle.pilot.active:
		return -1
	# another lift carries him: not ours to offer or start
	if vehicle.has_meta(META_RIDE) and vehicle.get_meta(META_RIDE) != self:
		return -1
	var p := to_local(walker.global_position)
	for i in stops.size():
		var st: Dictionary = stops[i]
		var s: Vector3 = st["stand"]
		if absf(p.y - float(st["y"])) < 1.2 and Vector2(p.x - s.x, p.z - s.z).length() < float(st.get("zone", 2.0)):
			return i
	return -1


## The speeder's own entry wins where both apply.
func _speeder_first() -> bool:
	return vehicle.has_method("_near_entry") and vehicle._near_entry()


func _offer() -> void:
	var i := zone_of_walker()
	if i < 0 or _speeder_first():
		_set_prompt("")
		called = -1 if i < 0 else called
		return
	var to := next_stop(i)
	if called == i:
		if cab_stop == i and trip.is_empty():
			_start_ride(i, to, to_local(walker.global_position))
			return
		if trip.is_empty() and _fixed < 0.0 and not _demo:
			_dispatch(i)
		_set_prompt("Der Aufzug kommt …")
		return
	if cab_stop == i and trip.is_empty():
		_set_prompt("F · Aufzug nach " + String(stops[to]["name"]))
	else:
		_set_prompt("F · Aufzug rufen")


## The key: ride from here, or call the cab here.
func use() -> bool:
	_find_vehicle()
	if not ride.is_empty():
		return false
	var i := zone_of_walker()
	if i < 0 or _speeder_first():
		return false
	if cab_stop == i and trip.is_empty():
		_start_ride(i, next_stop(i), to_local(walker.global_position))
		return true
	called = i
	if trip.is_empty():
		_dispatch(i)
	print("[lift] %s: called to %s" % [lift_id, stops[i]["name"]])
	return true


func _nearest_stop(y: float) -> int:
	var best := 0
	for i in stops.size():
		if absf(float(stops[i]["y"]) - y) < absf(float(stops[best]["y"]) - y):
			best = i
	return best


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.physical_keycode != KEY_F or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if not ride.is_empty() or use():
		get_viewport().set_input_as_handled()


func _set_prompt(text: String) -> void:
	if not is_instance_valid(vehicle):
		return
	# mine: set by this lift, or by a lift that is gone (a rebuild's old lift must not leave it behind)
	var owner_id := int(vehicle.get_meta(META_OWNER, 0))
	var mine: bool = owner_id == get_instance_id() or (owner_id != 0 and not is_instance_id_valid(owner_id))
	if text == "":
		if mine:
			vehicle.remove_meta(META_PROMPT)
			vehicle.remove_meta(META_OWNER)
		return
	vehicle.set_meta(META_PROMPT, text)
	vehicle.set_meta(META_OWNER, get_instance_id())


func _update_visuals() -> void:
	if not is_instance_valid(carriage):
		return
	carriage.position = mouth + Vector3.UP * cab_y
	var sw: float = (spec["slot"] as Vector2).x * 0.5
	var open_any := 0.0
	for i in gates.size():
		var g: Dictionary = gates[i]
		var open := door_open(i)
		open_any = maxf(open_any, open)
		(g["left"] as Node3D).position.x = -sw * open
		(g["right"] as Node3D).position.x = sw * open
		(g["left"] as Node3D).visible = open < 0.98
		(g["right"] as Node3D).visible = open < 0.98
		(g["slit"] as Node3D).visible = open < 0.02
		var coming := called == i or (not trip.is_empty() and int(trip["to"]) == i)
		(g["hot"] as Node3D).visible = coming and open < 0.5
		(g["dim"] as Node3D).visible = not coming and open < 0.5
		(g["spill"] as Node3D).visible = open > 0.5
	# THE DOOR RULE: at a stop with its doors open the cab's light on the stone beside the slot is
	# squeezed toward the jambs (strongest on the reveals, plain stone again within 2 to 3 m);
	# travelling it has its full reach (the slot's edges glow as the cab passes)
	var k := lerpf(1.0, clampf(float(spec.get("door_spill", DOOR_SPILL)), 0.05, 1.0), open_any)
	for ds: Array in door_squeeze:
		var ax: Vector3 = ds[1]
		(ds[0] as Node3D).scale = Vector3.ONE + ax * (k - 1.0)
	_update_far_halo()
	if _marks:
		_print_marks()
	# the side faces' spill bands: none above where that face ends
	for sb: Array in side_bands:
		(sb[0] as Node3D).visible = cab_y + float(sb[1]) <= float(sb[2]) + 0.05


## --lift-marks (a measuring aid for frames): one line per frame with the screen pixel of points on
## the stone beside the nearest stop's door: the face either side at 0 .. 4 m from the jamb and every
## side face at 0.5 .. 4 m out, each 1.0 / 1.5 / 2.5 m over the stop's floor ("-" = behind the camera).
func _print_marks() -> void:
	if not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var i := _nearest_stop(cab_y)
	var y0 := float(stops[i]["y"])
	var sw: float = (spec["slot"] as Vector2).x * 0.5
	var pts: Array = []
	for s in [-1.0, 1.0]:
		for a in [0.0, 0.5, 1.0, 2.0, 3.0, 4.0]:
			pts.append(["face%+d a%.1f" % [int(s), a], right * (s * (sw + a)) + nrm * 0.07])
	for sf: Dictionary in spec.get("side_faces", []):
		for o in [0.5, 1.0, 2.0, 3.0, 4.0]:
			pts.append(["side%.1f o%.1f" % [float(sf["x"]), o], right * (float(sf["x"]) + 0.07 * signf(float(sf.get("facing", 1.0)))) + nrm * o])
	var vp := get_viewport().get_visible_rect().size
	var line := "[lift-marks] %s stop %d vp %dx%d |" % [lift_id, i, int(vp.x), int(vp.y)]
	for p: Array in pts:
		for dy in [1.0, 1.5, 2.5]:
			var g := to_global(mouth + (p[1] as Vector3) + Vector3.UP * (y0 + dy))
			if cam.is_position_behind(g):
				line += " %s y%.1f -;" % [p[0], dy]
			else:
				var q := cam.unproject_position(g)
				line += " %s y%.1f %d,%d;" % [p[0], dy, int(q.x), int(q.y)]
	if line != _marks_last:
		_marks_last = line
		print(line)


func _exit_tree() -> void:
	# a rebuild sets the rider down; a quit or a scene switch (he or the vehicle already gone) or a
	# shot only lets go; every path clears this lift's prompt
	if not ride.is_empty():
		var place := _shot_ride.is_empty() and _can_place()
		if place:
			print("[lift] %s: removed mid-ride - the rider is set down at %s" % [lift_id, stops[int(ride["to"])]["name"]])
		_finish_ride(place)
	if is_instance_valid(vehicle):
		_set_prompt("")
