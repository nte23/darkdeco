extends RefCounted
## Lab test region "terrace" (scene gardens_lab): ONE REAL PIECE of a Gardens face at full detail
## (gardens/terrace.gd): 120 m of street shelf with arcade and six shops, four garden ledges above,
## a corner flight with a landing at the east end; walk colliders; a few baked figures for scale;
## and, west of it, the light-model comparison (the same 20 m wall lit the standard way and the
## painted way). Build alone:  --scene gardens_lab --only=env,terrace   (--nav-show draws colliders,
## --no-figures leaves the figures out). Prints "[terrace] ..." cost lines (render with --verbose).
##
## The piece faces south (toward the lab camera): u = world x, d = -z, its street floor on L2.

const GPlan = preload("res://gardens/plan.gd")
const Terrace = preload("res://gardens/terrace.gd")
const TP = preload("res://valmont/actors/terrace_people.gd")

const PIECE_U0 := -60.0          ## west end of the street (x)
const SAMPLE_U0 := -150.0        ## the light samples: standard at SAMPLE_U0, painted 25 m east


func build(b) -> void:
	b.light = 0.0
	var args := OS.get_cmdline_user_args()
	var y0 := GPlan.base_y()
	var f := Terrace.Frame.new(Vector3(0, y0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
	var nav := Terrace.Nav.new(b)
	var t0 := Time.get_ticks_usec()
	var res: Dictionary = Terrace.piece(b, f, PIECE_U0, nav)
	var t1 := Time.get_ticks_usec()
	print("[terrace] piece total %.1f ms (surf %d verts, window %d, glow %d, overlay %d; nav bodies %d)" % [
		float(t1 - t0) / 1000.0, b.surf.size(), b.win.size(), b.glowbuf.size(), b.over.size(), nav.bodies])
	# light comparison, on its own floor west of the piece
	Terrace.light_wall(b, f, SAMPLE_U0, "standard")
	Terrace.light_wall(b, f, SAMPLE_U0 + 25.0, "painted")
	if not args.has("--no-figures"):
		_figures(b, f, res)
	if args.has("--nav-show"):
		nav.draw_show()


## A few baked figures of the game's rig (valmont/actors/terrace_people.gd Baker): a couple
## strolling, two at the florist's window, guests at a cafe, one on the flight.
func _figures(b, f, res: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var world = b.root.get_parent()
	if world == null or not ("mats" in world):
		print("[terrace] figures skipped: no world node")
		return
	var baker = TP.Baker.new(world)
	var key := Vector3(0.0, 0.4, 1.0).normalized()
	var ue: float = res["ue"]
	var us1: float = res["us1"]
	var h1 := float(Terrace.LEDGE_H[0])
	var east := PI * 0.5
	var north := PI
	var figs := [
		["man", "stance", f.w(-24.0, 0, 8.0), east, 0.8],
		["woman", "stance_b", f.w(-23.2, 0, 8.6), east, 0.8],
		["woman_b", "behind", f.w(-53.0, 0, 15.6), north, 0.9],
		["man_b", "stance", f.w(-51.6, 0, 15.4), north + 0.3, 0.9],
		["man_bare", "talk", f.w(-37.5, 0, 9.4), -0.4, 0.9],
		["woman", "glass", f.w(-36.2, 0, 10.2), north - 0.5, 0.9],
		["man", "glass", f.w(22.4, 0, 6.9), 0.6, 0.9],
		["woman_b", "talk", f.w(23.6, 0, 7.6), -2.4, 0.9],
		["man_b", "stance_b", f.w(8.0, 0, 11.0), -east, 0.6],
		["man", "stance", f.w(lerpf(ue, us1, 0.55), h1 * 0.55, 6.0), east, 0.7],
		["woman", "behind", f.w(us1 + 4.0, h1, 16.2), north, 0.5],
	]
	for g in figs:
		var look: String = g[0]
		baker.add(look, String(g[1]), g[2], float(g[3]), float(TP.SCALE[look]), key, float(g[4]))
	baker.commit(b.root)
	print("[terrace] figures %d baked in %.1f ms" % [figs.size(), float(Time.get_ticks_usec() - t0) / 1000.0])
