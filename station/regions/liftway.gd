extends "res://station/kit.gd"
## Part "liftway" of scene "station": the static half of THE LIFT between STATION WEST (the terrace
## at L2) and MERIDIAN's plaza (L4): the slot's lining on the west tower's front (the shared
## module's Lift.draw_slot; regions/body.gd leaves the slot's volume out of the tower) and a
## stepped stone DOOR FRAME round the slot's mouth at each stop. The cab, the gates, the call lamp
## and every light that moves are the actor (station/actors/lift.gd, openworld/lift/lift.gd).
## Plan: station/plan.gd (LIFT_*, lift_spec()).
##
## FORM: at each stop two stone layers in the arcade's portal vocabulary: jambs |dx| LIFT_FRAME[0]
##   (proud 0.6) with a lintel over the slot's head height (stop + LIFT_SLOT_TOP), and an outer
##   step |dx| LIFT_FRAME[1] (proud 0.3) a little higher, with its own lintel. The slot runs on up
##   the face above the lower door (the cab is seen sliding in it between the stops).
## LIGHT (painted): a warm area source in each doorway lights the frame's reveals (the inner faces
##   of the jambs and the lintel's underside), brighter at L4 where the cab waits.
## Axes: x east, d north (world z = -d), o = -d out of the front, y up.

const Lift = preload("res://openworld/lift/lift.gd")

var _dsrcs: Array = []


func build(p_b) -> void:
	start(p_b, 5521)
	c = Vector2.ZERO
	var spec := S.lift_spec()
	_dsrcs = []
	var face := S.lift_face_o()
	for st in spec["stops"]:
		var y: float = st["y"]
		var inten := 0.75 if y > S.deck_y() + 100.0 else 0.5
		_dsrcs.append(Light.area(Vector3(S.LIFT_X, y + 1.8, face + 0.05), Vector3(0, 0, 1),
			Vector3(1.3, 0, 0), Vector3(0, 1.7, 0), inten, 3.5, Vector2(0.5, 0.5), 0.5))
	Lift.draw_slot(b, spec, Callable(self, "cheek_col"))
	for st in spec["stops"]:
		_frame(float(st["y"]))
	print("[station liftway] slot x %.2f, y %.1f..%.1f, doors at y %s" % [S.LIFT_X, float(spec["bottom"]), float(spec["top"]),
		str(spec["stops"].map(func(s): return float(s["y"])))])


func door_k(p: Vector3, n: Vector3) -> float:
	return Light.k_at(_dsrcs, p, n)


func frame_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = super.pier_col(p, n)
	var k := door_k(p, n)
	return Light.add(base, k) if k > 0.0005 else base


func cheek_col(p: Vector3, n: Vector3) -> Color:
	return super.wall_col(p, n).lerp(Plan.DEEP, 0.35)


## A closed box in front coordinates: x0..x1, y0..y1, out o0..o1.
func obox(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, sh, step := 1.0) -> void:
	sbox(x0, x1, y0, y1, -o1, -o0, sh, step)


## The stepped frame round the slot's mouth at a stop's floor y.
func _frame(y: float) -> void:
	var sh := Callable(self, "frame_col")
	var face := S.lift_face_o()
	var head := y + S.LIFT_SLOT_TOP
	var x := S.LIFT_X
	var y0 := y - 0.2
	var prev_top := head
	for i in S.LIFT_FRAME.size():
		var fr: Array = S.LIFT_FRAME[i]
		var a: float = fr[0]
		var e: float = fr[1]
		var proud: float = fr[2]
		var top: float = y + float(fr[3])
		for sx in [-1.0, 1.0]:
			var xa: float = x + sx * a
			var xe: float = x + sx * e
			obox(minf(xa, xe), maxf(xa, xe), y0, top, face - 0.05, face + proud, sh)
		# the lintel: over the slot's head (inner layer), over the inner layer (outer one)
		var lb := head if i == 0 else prev_top
		obox(x - a, x + a, lb, top, face - 0.05, face + proud, sh)
		prev_top = top
