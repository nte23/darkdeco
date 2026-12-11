extends Node3D
## The HALL CLOCK'S TWO HANDS (rail build step 3): the dial, its ticks, case and rod stay in the
## region (station/regions/hall.gd _clock()); this actor holds only the hour and minute hand on
## each of the two faces (south toward the gate, north toward the track) and turns them to the
## game clock (openworld/rail/clock.gd, through station/rail_view.gd clock_angles()). The hands are
## built ONCE (the same shapes, widths and layers as hall.gd drew them) on pivots at the dial's
## centre; each frame only the pivots turn (no rebuild).
## The hands SWEEP: the minute hand moves 6 deg per game minute (5 real s) = 1.2 deg a second,
## too slow to catch the eye, so the dial looks still and is right whenever one looks; a hand
## jumping 6 deg every 5 s would be a tick in the corner of the eye all the time one stands in
## the hall. The hour hand sweeps with it. Read back, the hands floor to the minute as Clock.hhmm.
## Before the first frame (the build) the hands show the night's start (21:30) without asking
## the timetable; the clock needs only clock.gd, which costs nothing.

const Sim = preload("res://scripts/sim.gd")
const S = preload("res://station/plan.gd")
const Hall = preload("res://station/regions/hall.gd")

var world
var RV = null
var pivots: Array = []     ## [node, sz, which (0 hour, 1 minute)]
var _last := Vector2(-1, -1)
var log_changes := false   ## --station-rail-log: print the hands' angles and their reading on change


func setup(p_world, opts: Dictionary) -> void:
	name = "clock"
	world = p_world
	log_changes = opts.has("station-rail-log")
	var y0: float = S.plat_y()
	var cx: float = S.HALL_CLOCK[0]
	var cy: float = y0 + float(S.HALL_CLOCK[1])
	var cd: float = S.HALL_CLOCK[2]
	var r := S.HALL_CLOCK_R
	# the south face's two hands are built (one builder each); the north face's are the same meshes
	# under a holder turned 180 deg about the dial's vertical axis (the hand shapes are symmetric
	# about their axis; seen from the north the turned frame reads like the south one)
	var zf: float = -cd + 0.31
	var zm: float = zf + 0.02
	# [z, tail, tip, width] as hall.gd drew them: hour 0.25 back / 0.55 r long / 0.14 wide,
	# minute 0.3 back / 0.85 r / 0.09
	var hands := [[zm + 0.01, 0.25, r * 0.55, 0.14], [zm + 0.02, 0.3, r * 0.85, 0.09]]
	var north := Node3D.new()
	north.name = "north"
	add_child(north)
	north.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(2.0 * cx, 0.0, -2.0 * cd))
	for k in 2:
		var h: Array = hands[k]
		var p := Node3D.new()
		p.name = "south_%s" % ["hour" if k == 0 else "minute"]
		add_child(p)
		p.position = Vector3(cx, cy, float(h[0]))
		var b = world.new_builder(p, "clock_hand")
		var w: float = float(h[3]) * 0.5
		var pts := PackedVector3Array([Vector3(w, -float(h[1]), 0.0), Vector3(w, float(h[2]), 0.0),
			Vector3(-w, float(h[2]), 0.0), Vector3(-w, -float(h[1]), 0.0)])
		b.view_origin = Vector3(0, 0, 1000.0)
		b.poly(pts, {"all": Hall.MARK, "fog": Hall.LIGHT_FOG, "light": 0.0}, Vector3(0, 0, 1))
		b.commit()
		pivots.append([p, 1.0, k])
		var q: Node3D = p.duplicate()
		q.name = "north_%s" % ["hour" if k == 0 else "minute"]
		north.add_child(q)
		pivots.append([q, 1.0, k])
	_update()


func _process(_delta: float) -> void:
	if RV == null:
		RV = load("res://station/rail_view.gd")
	_update()


## [hour, minute] angles shown now (radians clockwise from twelve as seen on the face).
func angles() -> Vector2:
	if RV == null:
		return Vector2(fposmod(21.5, 12.0) / 12.0 * TAU, 0.5 * TAU)
	var a: Array = RV.clock_angles(Sim.t)
	return Vector2(float(a[0]), float(a[1]))


func _update() -> void:
	var a := angles()
	if a == _last:
		return
	_last = a
	for pv in pivots:
		# clockwise as seen from the face's side: about +z by -angle (the north pivots stand in the
		# turned holder, where the same rule holds)
		var ang: float = a.x if int(pv[2]) == 0 else a.y
		(pv[0] as Node3D).rotation = Vector3(0.0, 0.0, -float(pv[1]) * ang)
	if log_changes and RV != null:
		print("[station clock] t %.2f: hands %s (game time %s)" % [Sim.t, reading(), RV.Clock.hhmm(Sim.t)])


## hh:mm read back from the south face's hand pivots as they stand (12-hour face).
func reading() -> String:
	var h := 0.0
	var m := 0.0
	for pv in pivots:
		if (pv[0] as Node3D).get_parent() == self:
			var a: float = -(pv[0] as Node3D).rotation.z
			if int(pv[2]) == 0:
				h = a
			else:
				m = a
	return RV.read_clock(h, m) if RV != null else "?"
