extends "res://exchange/solid.gd"
## Part "landing" of BOURSE (pass 3): what stands ON the L4 landing (the apron x +-44.5, d -62 ..
## -54, and the brokers' dock x +-16, d -70 .. -62; their slabs and the corbel are front.gd's):
##   THE RAILS on the landing's open edge (Plan.rail_line(): from the west jamb's face along the
##     apron's south edge, round the dock, back to the east jamb's face; one continuous run with
##     joined corners, ending on the jambs; open to the recess, where the routes go), a low stone
##     kerb under bronze bars and posts;
##   TWO LAMP STANDARDS 14 m on the dock's outer corners (x +-14, d -68), a lit lantern and a small
##     halo each, outside the car bay (x +-9, d -70 .. -60, kept clear).
## The light on them comes from the door's sources (regions/door.gd _sources(), shared here so the
## rails warm near the lamps and the door). Colliders: regions/nav.gd.

const Door = preload("res://exchange/regions/door.gd")

const KERB_H := 0.3
const KERB_W := 0.5
const BAR_W := 0.09
const POST_W := 0.12
const POST_GAP := 2.4
const RAIL_DARK := Color("#2a3034")

var Y := 244.0
var door


func build(p_b) -> void:
	_setup(p_b)
	Y = Plan.entry_y()
	door = Door.new()
	door.Y = Y
	door._sources()
	_rails()
	for s in [-1.0, 1.0]:
		_standard(s * Plan.STANDARD_X, -Plan.STANDARD_D)
	_kiosk()


func rail_col(p: Vector3, n: Vector3) -> Color:
	var base := RAIL_DARK if absf(n.y) < 0.5 else RAIL_DARK.darkened(0.3)
	return Light.lit(base, p, n, door.srcs, 1.3)


func kerb_col(p: Vector3, n: Vector3) -> Color:
	return Light.lit(pier_col(p, n), p, n, door.srcs, 1.0)


func _rails() -> void:
	var line: Array = Plan.rail_line()
	var rc := Callable(self, "rail_col")
	var kc := Callable(self, "kerb_col")
	var posts: Array = []
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i + 1]
		# kerb: a closed box along the run, its ends overlapping at the corners
		_bar(a, c, Y, Y + KERB_H, KERB_W, kc)
		for h in [Plan.RAIL_H, 0.62]:
			_bar(a, c, Y + h - BAR_W, Y + h, BAR_W, rc)
		var ln := a.distance_to(c)
		var m := maxi(1, int(round(ln / POST_GAP)))
		for k in m + 1:
			if k == 0 and i > 0:
				continue
			posts.append(a.lerp(c, float(k) / float(m)))
	for q: Vector2 in posts:
		box(q.x - POST_W, q.x + POST_W, Y + KERB_H, Y + Plan.RAIL_H, q.y - POST_W, q.y + POST_W, rc)


## A closed straight bar from a to c (plan x, d), heights y0..y1, width w, extended w/2 past both
## ends so runs meet at the corners.
func _bar(a: Vector2, c: Vector2, y0: float, y1: float, w: float, sh) -> void:
	var dv := (c - a).normalized()
	var a2 := a - dv * (w * 0.5)
	var c2 := c + dv * (w * 0.5)
	box(minf(a2.x, c2.x) - (w * 0.5 if absf(dv.y) > 0.5 else 0.0), maxf(a2.x, c2.x) + (w * 0.5 if absf(dv.y) > 0.5 else 0.0),
		y0, y1, minf(a2.y, c2.y) - (w * 0.5 if absf(dv.x) > 0.5 else 0.0), maxf(a2.y, c2.y) + (w * 0.5 if absf(dv.x) > 0.5 else 0.0), sh)


func _standard(x: float, d: float) -> void:
	var h := Plan.STANDARD_H
	var sh := Callable(self, "kerb_col")
	box(x - 0.8, x + 0.8, Y, Y + 1.0, d - 0.8, d + 0.8, sh)
	box(x - 0.35, x + 0.35, Y + 1.0, Y + h - 2.5, d - 0.35, d + 0.35, Callable(self, "rail_col"))
	var ly := Y + h - 2.5
	var lan := func(p: Vector3, n: Vector3) -> Color:
		if absf(n.y) > 0.5:
			return Plan.DEEP
		return Door.LANTERN_LO.lerp(Door.LANTERN_HI, clampf((p.y - ly) / 2.0, 0.0, 1.0))
	box(x - 0.7, x + 0.7, ly, ly + 2.0, d - 0.7, d + 0.7, lan)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var px: float = x + cx * 0.7
			var pz: float = d + cz * 0.7
			box(px - 0.1, px + 0.1, ly, ly + 2.0, pz - 0.1, pz + 0.1, Door.BRONZE)
	box(x - 0.95, x + 0.95, ly + 2.0, ly + 2.5, d - 0.95, d + 0.95, Callable(self, "rail_col"))
	door.b = b
	door._halo(Vector3(x, ly + 1.0, -d), 2.8, Plan.LIT, 0.3)


## THE QUOTATION KIOSK (pass 5, lore): a small lit glass booth on the dock west of the car bay, where
## a clerk chalks the board's prices for the brokers coming off the cars. Stone base, lit glass on four
## sides (door._lantern: dark corner posts), a mid mullion per face, a bronze roof with a low crest.
func _kiosk() -> void:
	var x := Plan.KIOSK_X
	var d := -Plan.KIOSK_D
	var h := Plan.KIOSK_HALF
	var sh := Callable(self, "kerb_col")
	var rc := Callable(self, "rail_col")
	box(x - h - 0.15, x + h + 0.15, Y, Y + 1.0, d - h - 0.15, d + h + 0.15, sh)
	door.b = b
	door._lantern(Vector3(x, Y + 1.0, -d), h, 1.7)
	for m in [[x, d - h, 0.08, 0.1], [x, d + h, 0.08, 0.1], [x - h, d, 0.1, 0.08], [x + h, d, 0.1, 0.08]]:
		box(float(m[0]) - float(m[2]), float(m[0]) + float(m[2]), Y + 1.0, Y + 2.7, float(m[1]) - float(m[3]), float(m[1]) + float(m[3]), rc)
	box(x - h - 0.4, x + h + 0.4, Y + 2.7, Y + 3.1, d - h - 0.4, d + h + 0.4, rc)
	box(x - h + 0.3, x + h - 0.3, Y + 3.1, Y + 3.5, d - h + 0.3, d + h - 0.3, rc)
	door._halo(Vector3(x, Y + 1.9, -d), 2.4, Plan.LIT, 0.22)
