extends RefCounted
## HALL SET (getaway): the furniture of the two glass door leaves in the foot of the great
## window (window_plan.gd doors(): x -1.45..0 and 0..1.45, up to 3.0), seen from inside:
## a dark bronze kick plate at the foot of each leaf and a tall pull bar by the meeting stiles.
## The glass and every bar of the doors are the glass owner's (d 164.95); this sits 2 cm in
## front of them (d DOOR_D), on its own region node "gw_window_doors" (stage.hall_regions), so
## the glass can hide it when the doors burst (a Q3 miss).

const K = preload("res://casino/regions/kit.gd")
const WP = preload("res://getaway/window_plan.gd")

const DOOR_D := 164.93
const PLATE := Color("#1b1a18")      ## kick plates: dark bronze, flat
const BAR := Color("#2a241d")        ## pull bars, one step lighter
const PLATE_H := 0.42


func build(b) -> void:
	K.begin(b)
	var z: float = -DOOR_D
	var inset: float = WP.DOOR_W * 0.5 + 0.02
	for dr in WP.doors():
		var r: Rect2 = dr["rect"]
		var x0: float = r.position.x + inset
		var x1: float = r.position.x + r.size.x - inset
		b.quad(Vector3(x0, 0.02, z), Vector3(x1, 0.02, z), Vector3(x1, PLATE_H, z), Vector3(x0, PLATE_H, z), K.S(PLATE), Vector3(0, 0, 1))
		# the pull bar beside the meeting stile (x 0), on the leaf's inner side
		var xb: float = 0.22 * (1.0 if r.position.x >= 0.0 else -1.0)
		b.quad(Vector3(xb - 0.022, 0.85, z + 0.005), Vector3(xb + 0.022, 0.85, z + 0.005), Vector3(xb + 0.022, 2.05, z + 0.005), Vector3(xb - 0.022, 2.05, z + 0.005), K.S(BAR), Vector3(0, 0, 1))
