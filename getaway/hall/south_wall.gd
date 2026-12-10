extends RefCounted
## HALL SET (getaway): THE FAR ZONE'S SOUTH WALL, the back of the great arch's wall, seen only
## from the far zone looking south (the reverse view S14, hall:0,2.2,-162,180,0,2600,836,470).
## casino/regions/arch.gd closes the arch wall's own back face (d 65.1, x -9.26..9.2, y 0..32,
## K.BLACK, with the arch opening); this continues it plain and dark across the far zone,
## x -45..52, up to the far walls' height 34, facing north. One flat tone, the arch's own back
## (K.BLACK), so no seam shows where the two meet. It runs on west to the hall floor's edge
## (x -45): beyond x -22 S14 looks past the far floor's end into the far left bay.
## S14 also looks back THROUGH the great arch, past the chandelier, down the whole hall to its
## unbuilt south end: so the hall gets its south end wall too, at the floor's end (z +5),
## behind every north-looking camera (the entry camera stands at z 0), plain and near-black.

const K = preload("res://casino/regions/kit.gd")

const D := 65.1             ## arch.gd D + T: the arch wall's back face
const X0 := -45.0           ## floor.gd X0 (the far floor itself starts at arch.gd FLOOR_X0 -22)
const X1 := 52.0            ## arch.gd FAR_X1
const ARCH_X0 := -9.26      ## arch.gd X_L
const ARCH_X1 := 9.2        ## arch.gd X_R
const ARCH_TOP := 32.0      ## arch.gd Y_TOP
const Y_TOP := 34.0         ## arch.gd Y_FAR
const SOUTH_Z := 5.0        ## the hall's south end wall (floor.gd D_NEAR -5)
const SOUTH_X0 := -45.0
const SOUTH_X1 := 40.0
const WEST_X := -20.9       ## the west wall south of the door wall (behind its end at x -19.16)
const WEST_Z0 := -36.0      ## its north end, behind the door wall's south end (z -33.49)
const DOOR_N := Vector2(-12.016, -56.292)   ## the door wall's north end (stairs.gd sp(6.2, w_at(513)))
const NORTH_K := 1.16       ## the patch past it runs out to 1.16 x that point along the entry camera's ray
const HAZE_X0 := -109.5     ## outside.gd X0
const HAZE_X1 := 89.5       ## outside.gd X1
const HAZE_D0 := 60.0
const HAZE_D_FAR := 143.6   ## just behind the far wall (arch.gd D_W 143.5)
const HAZE_D1 := 412.0      ## outside.gd D_SKY


func build(b) -> void:
	K.begin(b)
	var sh: Dictionary = K.S(K.BLACK)
	var n := Vector3(0, 0, 1) * -1.0
	# the overlaps of 2 cm under the arch wall's own ends keep the join closed
	_rect(b, X0, ARCH_X0 + 0.02, 0.0, Y_TOP, sh, n)
	_rect(b, ARCH_X1 - 0.02, X1, 0.0, Y_TOP, sh, n)
	_rect(b, ARCH_X0, ARCH_X1, ARCH_TOP - 0.02, Y_TOP, sh, n)
	# the hall's south end (floor.gd D_NEAR: the floor ends at z +5), seen only from S14
	var sh2 := K.SG("#0b1217", K.BLACK2, 24.0, 0.0)
	b.quad(Vector3(SOUTH_X1, 0.0, SOUTH_Z), Vector3(SOUTH_X0, 0.0, SOUTH_Z), Vector3(SOUTH_X0, ARCH_TOP, SOUTH_Z), Vector3(SOUTH_X1, ARCH_TOP, SOUTH_Z), sh2, n)
	# the speck of S12 (shots notes, left of the west jamb, u 140..260, v 610..650): looking past
	# the far left bay's open west side, low rays pass beyond the floor's edge (x -45) and fall
	# below the city's haze wall (outside.gd X0 -109.5, from d 150) before they reach it. A
	# ground of haze closes that strip, in the haze wall's foot tone (outside.gd SKY[0]), under
	# the mirror's gloss (y 0.008), so it reads as the haze reaching down to the horizon.
	var hz: Dictionary = K.S("#3c5360")
	b.quad(Vector3(HAZE_X0, 0.0, -HAZE_D0), Vector3(-45.0, 0.0, -HAZE_D0), Vector3(-45.0, 0.0, -HAZE_D_FAR), Vector3(HAZE_X0, 0.0, -HAZE_D_FAR), hz, Vector3.UP)
	# ... and behind the far wall, under the whole painted city: the high crane (S04) looks down
	# through the far wall's pointed windows and the left bay's glazing past their sills
	b.quad(Vector3(HAZE_X0, 0.0, -HAZE_D_FAR), Vector3(HAZE_X1, 0.0, -HAZE_D_FAR), Vector3(HAZE_X1, 0.0, -HAZE_D1), Vector3(HAZE_X0, 0.0, -HAZE_D1), hz, Vector3.UP)
	# the hall's west side south of the door wall (round 3, hole test): the door wall at the head
	# of the stairs (left_wall.gd, stair frame r 6.2) ends at about (-19.16, z -33.49); the hop's
	# profile S11 (camera at x 9.2 looking west, long lens) sees past that end at 4..13 m into
	# nothing. A plain near-black wall at x WEST_X closes it, from just behind the door wall's
	# end to the south end wall; it lies outside the entry frame (x -21 enters it only beyond d 51)
	var sh3 := K.SG(K.BLACK2, K.BLACK, Y_TOP, 0.0)
	b.quad(Vector3(WEST_X, 0.0, WEST_Z0), Vector3(WEST_X, 0.0, SOUTH_Z), Vector3(WEST_X, Y_TOP, SOUTH_Z), Vector3(WEST_X, Y_TOP, WEST_Z0), sh3, Vector3(1, 0, 0))
	# ... and past the door wall's NORTH end (u 513 of the concept, about (-12.0, z -56.3)): S11's
	# lens at z -50.4 sees past it at its right edge. This wall stands in the vertical plane through
	# the entry camera and that end, so the entry frame sees it edge-on (never), from the end
	# outward (k 1..NORTH_K along the ray from the camera)
	var ne := Vector3(DOOR_N.x, 0.0, DOOR_N.y)
	var nf := ne * NORTH_K
	var nn := Vector3(-ne.z, 0.0, ne.x).normalized()
	if nn.x < 0.0:
		nn = -nn
	b.quad(ne, nf, nf + Vector3(0, Y_TOP, 0), ne + Vector3(0, Y_TOP, 0), sh3, nn)


## a frontal rect at D facing north (seen from the far zone)
func _rect(b, x0: float, x1: float, y0: float, y1: float, sh, n: Vector3) -> void:
	b.quad(Vector3(x1, y0, -D), Vector3(x0, y0, -D), Vector3(x0, y1, -D), Vector3(x1, y1, -D), sh, n)
