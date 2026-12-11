extends RefCounted
## What the outside effects need to know of the stone the car passes (owner: fx outside).
## Numbers: getaway/notes/path.md sections 3, 4, A.2.6; tower/regions/shaft.gd (RING1_H, RING2_H,
## CELL 10), cornertest/regions/train_bridge.gd (W_WALL 4.6, ARCH_R (4.5, 4.0)).
##
## The casino tower's south face near the fall line: piers in rings, front faces at d 45.5 (ring 2)
## and d 55.5 (ring 1; measured 55.7 / 45.9 at x -75 by the path check, used here), the core at d 65;
## a pier's head height by its cell from the face centre x -75 (a = 5, 15, ... m).

const AXIS_X := -75.0
const LOT_X0 := -135.0
const LOT_X1 := -15.0
const D_RING2 := 45.9
const D_RING1 := 55.7
const D_CORE := 65.0
const RING1_H := [400.0, 384.0, 360.0, 330.0]
const RING2_H := [304.0, 276.0, 242.0, 200.0, 150.0]

## the viaduct's opening 2 (front face south-east, back face north-west), track direction in
## (x, d), the wall 4.6 thick, soffit y 259.94, corner fillets 4.5 along x 4.0 up
const VIA_F0 := Vector2(28.08, -6.40)
const VIA_U := Vector2(0.8323, 0.5544)
const VIA_N := Vector2(-0.5544, 0.8323)     ## front -> back
const VIA_SPAN := 23.753
const VIA_PIER := 6.776
const VIA_W := 4.6
const VIA_SOFFIT := 259.94
const VIA_DECK := 262.4


## d of the stone face in front of (x, y) on the tower's south face; -1000 outside the lot
static func front_d(x: float, y: float) -> float:
	if x < LOT_X0 or x > LOT_X1:
		return -1000.0
	var i := int(floor(absf(x - AXIS_X) / 10.0))
	if i < RING2_H.size() and y < float(RING2_H[i]):
		return D_RING2
	if i < RING1_H.size() and y < float(RING1_H[i]):
		return D_RING1
	return D_CORE


## the head heights (steps) between y0 and y1 at x, with the face d below and above each
static func steps(x: float, y0: float, y1: float) -> Array:
	var out := []
	var i := int(floor(absf(x - AXIS_X) / 10.0))
	for h in [RING2_H[i] if i < RING2_H.size() else -1.0, RING1_H[i] if i < RING1_H.size() else -1.0]:
		var hy := float(h)
		if hy > y0 and hy < y1:
			out.append([hy, front_d(x, hy - 0.01), front_d(x, hy + 0.01)])
	return out


## (along, across) of world point p in the viaduct's frame: along 0..23.75 is opening 2, across
## 0..4.6 is inside the wall
static func via_local(p: Vector3) -> Vector2:
	var q := Vector2(p.x, -p.z) - VIA_F0
	return Vector2(q.dot(VIA_U), q.dot(VIA_N))


## world point on the viaduct's front plane at (along, y), pushed out by `out` metres
static func via_point(a: float, y: float, out: float = 0.0) -> Vector3:
	var q := VIA_F0 + VIA_U * a - VIA_N * out
	return Vector3(q.x, y, -q.y)


## is p (with a margin) inside the viaduct's stone near opening 2 (openings 1..3 span)
static func in_viaduct(p: Vector3, margin: float = 1.0) -> bool:
	var l := via_local(p)
	if l.y < -margin or l.y > VIA_W + margin:
		return false
	if p.y > VIA_DECK + 2.0 + margin:
		return false
	if p.y > VIA_SOFFIT - margin:
		return true
	# piers repeat every span + pier; openings are [k * (span + pier), + span]
	var per := VIA_SPAN + VIA_PIER
	var a := fposmod(l.x, per)
	return a < margin or a > VIA_SPAN - margin


## is p inside the tower's stone (with a margin)
static func in_tower(p: Vector3, margin: float = 1.0) -> bool:
	var f := front_d(p.x, p.y)
	if f < -999.0:
		return false
	return -p.z > f - margin


static func in_stone(p: Vector3, margin: float = 1.0) -> bool:
	return in_tower(p, margin) or in_viaduct(p, margin)
