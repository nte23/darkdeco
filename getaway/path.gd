extends RefCounted
## PLACEHOLDER by spine: the path owner replaces this file (getaway/DESIGN.md section 8).
## Where the car is at every story second: car(s, q) -> {space, xf, v, k}
##   space  "hall" (xf in hall-local coordinates) or "world"
##   xf     the car's pivot frame (-Z nose, +Y up; the pivot is the speeder's BODY_PIVOT, 0.93 m
##          above the car's floor line)
##   v      velocity in the same space, m per story second
##   k      {engine, lamps, hover, boost, damage}, 0..1 each
## This stand-in is a simple keyed path through the places of DESIGN.md section 3, keyed in
## SCREEN time for convenience (each key time is turned into story time with the timeline's RATE
## keys, so slow motion still slows the car). Catmull-Rom between the keys, no clearance check.

const Timeline = preload("res://getaway/timeline.gd")
const Clock = preload("res://getaway/clock.gd")

const PIVOT_UP := 0.93      ## speeder BODY_PIVOT.y: pivot above the car's floor line
const NOSE := 4.54          ## pivot to nose (plaza/car.gd half length 4.2 + BODY_PIVOT.x 0.34)
const PLINTH_TOP := 0.4     ## guess: the plinth is the hall-set owner's

## [t, space, position, heading (deg, to the RIGHT of -Z), pitch (deg, nose DOWN)]
## hall: hall-local; world: world. Heading 0 = nose to -Z (north), 90 = east (+x), 180 = south.
const KEYS := [
	[0.0, "hall", Vector3(4.5, PLINTH_TOP + PIVOT_UP, -25.0), -20.0, 0.0],
	[14.5, "hall", Vector3(4.5, PLINTH_TOP + PIVOT_UP + 0.3, -25.0), -20.0, 0.0],
	[16.8, "hall", Vector3(4.6, 1.5, -33.0), -8.0, 0.0],
	[18.6, "hall", Vector3(1.5, 2.6, -42.0), -10.0, -6.0],
	[19.7, "hall", Vector3(0.0, 3.25, -48.8), 0.0, 0.0],        # over the table, under the chandelier
	[21.0, "hall", Vector3(0.0, 2.2, -56.0), 0.0, 3.0],
	[22.6, "hall", Vector3(0.0, 1.6, -64.0), 0.0, 0.0],         # through the great arch
	[24.6, "hall", Vector3(0.0, 3.0, -110.0), 0.0, -4.0],
	[26.5, "hall", Vector3(0.0, 4.0, -165.0 + NOSE), 0.0, 0.0], # T_GLASS: the nose at the glass
	[26.5, "world", Vector3(-75.0, 481.6, -76.94 - NOSE), 180.0, 0.0],   # the tower's window, going south
	[29.5, "world", Vector3(-75.0, 481.4, -66.0), 180.0, 6.0],  # over the terrace
	[31.5, "world", Vector3(-75.0, 474.0, -57.0), 180.0, 45.0], # tipping over the edge
	[34.0, "world", Vector3(-75.0, 430.0, -36.0), 180.0, 80.0], # arcing out to d 30
	[38.0, "world", Vector3(-75.0, 335.0, -30.0), 180.0, 88.0], # down the face
	[42.0, "world", Vector3(-75.0, 262.0, -27.0), 175.0, 55.0],
	[44.0, "world", Vector3(-55.0, 244.0, -18.0), 120.0, 8.0],  # pulling out, east
	[46.5, "world", Vector3(-5.0, 247.0, -4.0), 72.0, 0.0],     # under the viaduct (soffit 259.9)
	[49.0, "world", Vector3(60.0, 252.0, 10.0), 72.0, -3.0],
	[52.0, "world", Vector3(150.0, 258.0, 22.0), 80.0, 0.0],
]

static var _s_keys: PackedFloat64Array = PackedFloat64Array()


static func _ensure() -> void:
	if _s_keys.size() == KEYS.size():
		return
	var clock = Clock.new(Timeline.RATE)
	_s_keys.resize(KEYS.size())
	for i in KEYS.size():
		_s_keys[i] = clock.s_of(float(KEYS[i][0]))


static func frame(heading: float, pitch: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(-heading)) * Basis(Vector3.RIGHT, deg_to_rad(-pitch))


static func car(s: float, _q: Dictionary = {}) -> Dictionary:
	_ensure()
	var n := KEYS.size()
	# the segment: keys of the same space only (the hall part ends at T_GLASS, the world part starts there)
	var i := 0
	while i < n - 2 and _s_keys[i + 1] <= s:
		i += 1
	if String(KEYS[i][1]) != String(KEYS[i + 1][1]):
		i += 1   # s exactly at the cut: the world side
	i = mini(i, n - 2)
	var sp := String(KEYS[i][1])
	var s0 := _s_keys[i]
	var s1 := _s_keys[i + 1]
	var u := clampf((s - s0) / maxf(s1 - s0, 1e-6), 0.0, 1.0)
	if s < s0:
		u = 0.0
	var p0: Vector3 = _key_pos(i - 1, sp, i)
	var p1: Vector3 = KEYS[i][2]
	var p2: Vector3 = KEYS[i + 1][2]
	var p3: Vector3 = _key_pos(i + 2, sp, i + 1)
	var pos := _catmull(p0, p1, p2, p3, u)
	var vel := (_catmull(p0, p1, p2, p3, minf(u + 0.01, 1.0)) - _catmull(p0, p1, p2, p3, maxf(u - 0.01, 0.0))) / maxf((minf(u + 0.01, 1.0) - maxf(u - 0.01, 0.0)) * (s1 - s0), 1e-6)
	var hd := lerpf(float(KEYS[i][3]), float(KEYS[i + 1][3]), u)
	var pt := lerpf(float(KEYS[i][4]), float(KEYS[i + 1][4]), u)
	var t := float(KEYS[i][0]) + u * (float(KEYS[i + 1][0]) - float(KEYS[i][0]))
	var k := {
		"engine": clampf((t - 13.0) / 2.0, 0.0, 1.0),
		"lamps": clampf((t - 13.5) / 1.0, 0.0, 1.0),
		"hover": clampf((t - 14.0) / 2.0, 0.0, 1.0),
		"boost": clampf((t - 16.5) / 1.0, 0.0, 1.0),
		"damage": 0.0,
	}
	return {"space": sp, "xf": Transform3D(frame(hd, pt), pos), "v": vel, "k": k}


## a neighbour key for the spline; past the space's ends the key itself
static func _key_pos(j: int, sp: String, fallback: int) -> Vector3:
	if j < 0 or j >= KEYS.size() or String(KEYS[j][1]) != sp:
		return KEYS[fallback][2]
	return KEYS[j][2]


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3)
