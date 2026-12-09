extends RefCounted
## THE GETAWAY'S CAMERAS (owner: shots; getaway/DESIGN.md sections 5, 7, 12; the shot list with
## its reasoning: getaway/notes/shots.md; the cuts and rates: getaway/timeline.gd).
##
##   Shots.pose(c) -> the camera pose of this frame (getaway/cam.gd format), a pure function of
##   the frame context c (t, s, idle, shot, st, su, car, win_xf ...). Spaces used:
##     "hall"  the casino's coordinates (hall frames that are paintings the car passes through)
##     "win"   the window frame of the set on screen (the match cut S15 / S16)
##     "car"   the car's pivot frame, full attitude (the dive chases: the world turns round it)
##     "world" city paintings, and "carh": the car's position and HEADING only (no pitch or roll,
##             so the hall never tilts), resolved here into "world" (decision 10)
##
## Rules (notes/shots.md section 1): cameras run on screen time t (they keep moving while the
## story crawls); the hall keeps its verticals (look up or down only by the principal point);
## outside, the fixed paintings use the style lens; the free / car-relative lenses are only where
## the fall needs them. No roll of our own anywhere. Shake twice (S10 at the pass, S16 at the
## impact), closed form. At the gates (G1 in S07, G2 in S08) the picture breathes as a function
## of c.idle with the weight rule of DESIGN.md section 4.

const Cam = preload("res://getaway/cam.gd")
const Rail = preload("res://casino/camera_rail.gd")
const Path = preload("res://getaway/path.gd")
const Clock = preload("res://getaway/clock.gd")
const TL = preload("res://getaway/timeline.gd")

## the match cut: the camera on the window's axis, MATCH_D in front of the glass on either side,
## MATCH_Y above the window's foot; the same pixels from inside and outside (decision 6)
const MATCH_D := 14.0
const MATCH_Y := 4.4
const MATCH_F := 1000.0
const MATCH_PP := Vector2(530.0, 556.0)

static var _clock = null
static var _glass_pivot_z := INF


static func pose(c) -> Dictionary:
	var u: float = c.su
	var t: float = c.t
	match String(c.shot):
		# ---------------------------------------------------------------- TABLE
		"S01":   # the casino's own table view, pushing in on the felt (the mood: getaway/mood.gd)
			return Cam.mix(Cam.hall_arr(Rail.pose_of(Rail.TABLE_VIEW)),
				Cam.hall_arr(Rail.pose_of([-4.0, 6.0, -41.8, 8.0, 2300.0, 900.0, 470.0])), _smooth(u))
		"S02":   # long lens west: the head of the grand staircase, the two house men
			return Cam.mix(Cam.hall(0.6, 2.3, -46.6, -88.0, 0.0, 1800.0, 836.0, 760.0),
				Cam.hall(0.6, 2.3, -46.6, -88.0, 0.0, 2000.0, 836.0, 790.0), _smooth(u))
		"S03":   # close, under his eye line: he looks up (the lens follows)
			return Cam.mix(Cam.hall(1.6, 1.3, -46.2, -78.0, 0.0, 2400.0, 836.0, 850.0),
				Cam.hall(1.6, 1.3, -46.2, -78.0, 0.0, 2400.0, 836.0, 810.0), _smooth(u))
		# ---------------------------------------------------------------- RUN
		"S04":   # the high crane (lens shift): the whole chase in one frame
			return Cam.mix(Cam.hall(0.0, 14.0, -2.0, 0.0, 0.0, 1250.0, 836.0, 40.0),
				Cam.hall(0.6, 12.5, -5.0, 0.0, 0.0, 1300.0, 836.0, 90.0), _smooth(u))
		"S05":   # low behind the slots, a slide left
			return Cam.mix(Cam.hall(8.6, 1.3, -34.0, -35.0, 0.0, 1250.0, 836.0, 470.0),
				Cam.hall(8.0, 1.3, -33.5, -35.0, 0.0, 1250.0, 836.0, 470.0), u)
		"S06":   # low hero at the car: its tail to us, he vaults in over the left door
			return Cam.mix(Cam.hall(0.0, 0.8, -15.5, 22.0, 0.0, 1250.0, 836.0, 470.0),
				Cam.hall(0.2, 0.8, -16.0, 22.0, 0.0, 1300.0, 836.0, 470.0), _smooth(u))
		# ---------------------------------------------------------------- IGNITION
		"S07":   # the car close on its plinth, he sits in it; G1 waits here
			# from the right rear across the car: the stairs and the house men behind it, the
			# east bay's dark wall the proscenium on the right, the prompt line on the floor
			var p7 := Cam.mix(Cam.hall(9.0, 2.2, -19.0, -26.0, 0.0, 1150.0, 836.0, 360.0),
				Cam.hall(8.8, 2.15, -19.6, -26.0, 0.0, 1210.0, 836.0, 366.0), _smooth(u))
			return _breathe(p7, c, _gate_t("G1"))
		"S08":   # THE concept frame, never moved, never shaken; G2 waits here (it breathes only while it waits)
			return _breathe(Cam.hall(0.0, 3.1, 0.0, 0.0, 0.0, 2600.0, 1068.0, 450.0), c, _gate_t("G2"))
		"S09":   # the charge, from behind the plinth: the car pulls away up the hall; T1
			return Cam.mix(Cam.hall(4.4, 2.3, -15.5, -6.0, 0.0, 1250.0, 836.0, 495.0),
				Cam.hall(4.2, 2.1, -19.5, -6.0, 0.0, 1250.0, 836.0, 495.0), u * u)
		# ---------------------------------------------------------------- HALL
		"S10":   # low by the slots: the car leaps into the picture over the dais
			var p10 := Cam.hall(6.5, 1.1, -36.5, -25.0, 0.0, 1250.0, 836.0, 470.0)
			return Cam.shake(p10, t, _bump(c.st, 0.15, 0.3) * 0.22)
		"S11":   # profile across the table, slow: the car passes left to right, the cards in the air
			return Cam.mix(Cam.hall(9.2, 2.7, -47.6, -94.7, 0.0, 2000.0, 836.0, 596.0),
				Cam.hall(9.2, 2.7, -49.4, -94.7, 0.0, 2000.0, 836.0, 596.0), u)
		"S12":   # high behind the chandelier: down and away through the great arch
			return Cam.mix(Cam.hall(-3.5, 5.5, -40.0, 5.0, 0.0, 1100.0, 836.0, 600.0),
				Cam.hall(-3.0, 5.2, -43.0, 5.0, 0.0, 1100.0, 836.0, 600.0), 1.0 - (1.0 - u) * (1.0 - u))
		# ---------------------------------------------------------------- VESTIBULE
		"S13":   # the chase across the far zone (heading only): the window grows ahead
			return Cam.mix(_carh(c, 0.8, 1.6, 13.0, 0.0, 0.0, 1250.0, 836.0, 430.0),
				_carh(c, 0.6, 1.4, 10.0, 0.0, 0.0, 1250.0, 836.0, 440.0), _smooth(u))
		"S14":   # the keyhole reverse, from the window wall: the lamps come at us
			return Cam.hall(0.0, 2.2, -162.0, 180.0, 0.0, 2600.0, 836.0, 470.0)
		"S15":   # MATCH A: locked behind the car on the window's axis; it ends ON the match pose
			return _win(0.0, MATCH_Y, MATCH_D + _pivot_zwin(c) - _glass_z(), 0.0, 0.0, MATCH_F, MATCH_PP.x, MATCH_PP.y)
		# ---------------------------------------------------------------- GLASS
		"S16":   # MATCH B: outside, the same window on the same pixels; the glass bursts at us
			var p16 := Cam.mix(_win(0.0, MATCH_Y, -MATCH_D, 180.0, 0.0, MATCH_F, MATCH_PP.x, MATCH_PP.y),
				_win(0.0, MATCH_Y + 0.2, -MATCH_D - 2.0, 180.0, 0.0, MATCH_F, MATCH_PP.x, MATCH_PP.y), _smooth(u))
			return Cam.shake(p16, t, _bump(c.st, 0.0, 0.35) * 0.3)
		"S17":   # low beside the rail, the style lens shifted up: it comes over the terrace
			return Cam.mix(Cam.style(-68.5, 480.5, -62.0, 325.0, -15.0), Cam.style(-68.0, 480.3, -61.2, 325.0, -19.0), _smooth(u))
		"S18":   # the wide painting: the whole tower, the window a warm point; the title (mood.gd)
			return Cam.style(-12.0, 480.0, 200.0, 345.0, -14.0)
		"S19":   # over his shoulder: the nose tips over the edge (the car's own pitch does the move)
			return _car(0.0, 2.3, 1.8, 0.0, 15.0, 800.0, 836.0, 470.0)
		# ---------------------------------------------------------------- DIVE
		"S20":   # straight down from above the terrace, east up: the wall left, it falls away
			var y20 := lerpf(493.0, 489.0, _smooth(u))
			return _aim(Vector3(-75.6, y20, -55.0), Vector3(-75.0, 300.0, -55.0), Vector3(0, 0, 1), 760.0, Vector2(836.0, 470.0))
		"S21", "S23":   # the dive chase: behind and roof side of the nose-down car; wall left, canyon right
			return Cam.mix(_car(0.7, 1.9, 10.0, 0.0, 0.0, 950.0, 836.0, 250.0),
				_car(-0.3, 1.7, 9.2, 0.0, 0.0, 950.0, 836.0, 250.0), _smooth(u))
		"S22":   # the side painting: looking east-north-east across the face, the car drops past the tooth
			return Cam.mix(Cam.style(-100.0, 414.0, -32.0, 50.0, 0.0), Cam.style(-100.0, 398.0, -32.0, 50.0, 0.0), u)
		"S24":   # from below, looking up the face (east at the top, the wall left): the lamps come down at us
			return Cam.mix(_aim(Vector3(-75.0, 266.0, -36.0), Vector3(-75.0, 330.0, -40.5), Vector3(0, 0, 1), 760.0, Vector2(836.0, 440.0)),
				_aim(Vector3(-75.0, 268.0, -35.5), Vector3(-73.0, 330.0, -40.5), Vector3(0, 0, 1), 760.0, Vector2(836.0, 440.0)), _smooth(u))
		# ---------------------------------------------------------------- PULL-OUT
		"S25":   # the chase through the pull-up: as the nose comes up the world swings round it
			return Cam.mix(_car(-0.3, 1.7, 9.2, 0.0, 0.0, 950.0, 836.0, 250.0),
				_car(0.0, 2.6, 10.4, 0.0, 0.0, 1000.0, 836.0, 220.0), _smooth(u))
		"S26":   # SCENE 1: the reference painting, the camera only slides; the car through opening 2
			return Cam.mix(Cam.style(0.0, 249.2, 137.0, 0.0, 0.0), Cam.style(2.0, 249.2, 137.0, 0.0, 0.0), _smooth(u))
		# ---------------------------------------------------------------- HAND-OVER
		"S27":   # from wide left-rear into the speeder's own chase camera, then held
			var k: float = _smoother(clampf(c.st / 3.4, 0.0, 1.0))
			return Cam.mix(_car(-6.0, 1.5, 18.0, 0.0, 0.0, 1000.0, 836.0, 300.0), Cam.chase(c.car), k) if k < 1.0 else Cam.chase(c.car)
	return Cam.chase(c.car)


# ---------------------------------------------------------------------------------------------
# spaces

## a pose in the window frame of the set on screen (yaw right of the outward direction, pitch down)
static func _win(x: float, y: float, z: float, yaw: float, pitch: float, f: float, ppu: float, ppv: float) -> Dictionary:
	return Cam.pose("win", Vector3(x, y, z), Cam.ypr(yaw, pitch), f, Vector2(ppu, ppv))


## a pose in the car's pivot frame (full attitude; yaw right of the nose, pitch down)
static func _car(x: float, y: float, z: float, yaw: float, pitch: float, f: float, ppu: float, ppv: float) -> Dictionary:
	return Cam.pose("car", Vector3(x, y, z), Cam.ypr(yaw, pitch), f, Vector2(ppu, ppv))


## the car's position and heading only (+Y world up): no pitch, no roll
static func carh_xf(car: Transform3D) -> Transform3D:
	var fwd := -car.basis.z
	var h := Vector2(fwd.x, fwd.z)
	if h.length() < 1e-3:
		fwd = car.basis.y   # nose straight down: the roof gives the heading
		h = Vector2(fwd.x, fwd.z)
	return Transform3D(Basis(Vector3.UP, atan2(-h.x, -h.y)), car.origin)


## a pose in the car's heading frame, resolved to world
static func _carh(c, x: float, y: float, z: float, yaw: float, pitch: float, f: float, ppu: float, ppv: float) -> Dictionary:
	var xf := carh_xf(c.car)
	return Cam.pose("world", xf * Vector3(x, y, z), xf.basis * Cam.ypr(yaw, pitch), f, Vector2(ppu, ppv))


## a world pose looking from `from` at `at`, with `right` as the hint for the frame's right edge
## (for the views straight down or up, where yaw means nothing); `at` lands on at_px
static func _aim(from: Vector3, at: Vector3, right: Vector3, f: float, at_px: Vector2) -> Dictionary:
	var back := (from - at).normalized()
	var x := (right - back * right.dot(back)).normalized()
	var y := back.cross(x)
	return Cam.pose("world", from, Basis(x, y, back), f, at_px)


# ---------------------------------------------------------------------------------------------
# the match cut

## the car pivot's z in the window frame of the set on screen
static func _pivot_zwin(c) -> float:
	return (c.win_xf.affine_inverse() * c.car.origin).z


## the pivot's z in the window frame at T_GLASS (from the path through the timeline's clock)
static func _glass_z() -> float:
	if _glass_pivot_z == INF:
		var s_g: float = _clk().s_of(TL.T_GLASS)
		var cr: Dictionary = Path.car(s_g, {})
		var xf: Transform3D = cr["xf"]
		if String(cr["space"]) == "world":
			_glass_pivot_z = (Transform3D(Basis(Vector3.UP, PI), Vector3(-75.0, 480.0, -76.94)).affine_inverse() * xf.origin).z
		else:
			_glass_pivot_z = xf.origin.z + 165.0
	return _glass_pivot_z


static func _clk():
	if _clock == null:
		_clock = Clock.new(TL.RATE)
	return _clock


# ---------------------------------------------------------------------------------------------
# gates: the picture breathes while the clock waits

static func _gate_t(id: String) -> float:
	for qe in TL.QTES:
		if String(qe[0]) == id:
			return float(qe[3])
	return INF


## idle motion f(c.idle) times a weight that is 1 up to the gate's time and falls to 0 within half
## a second after it (DESIGN.md section 4): while the gate holds, t stands at its time and idle
## runs; when the key comes the motion eases out, so nothing jumps. A slow sway and a creep of the
## lens, zero at idle 0 (a still shows the pure composition).
static func _breathe(p: Dictionary, c, tg: float) -> Dictionary:
	var w := 1.0 - smoothstep(tg, tg + 0.5, float(c.t))
	var i: float = c.idle
	if w <= 0.0 or i == 0.0:
		return p
	var ramp := 1.0 - exp(-i / 1.5)            # the sway grows in over the first seconds of waiting
	var dx := 0.10 * sin(i * TAU / 9.0) * ramp
	var dy := 0.04 * sin(i * TAU / 6.5) * ramp
	var yaw := 0.18 * sin(i * TAU / 11.0) * ramp
	var out := p.duplicate()
	var b: Basis = p["basis"]
	out["origin"] = (p["origin"] as Vector3) + b * Vector3(dx, dy, 0.0) * w
	out["basis"] = b * Basis(Vector3.UP, deg_to_rad(-yaw * w))
	return out


# ---------------------------------------------------------------------------------------------
# easing

static func _smooth(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


static func _smoother(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * u * (u * (6.0 * u - 15.0) + 10.0)


## 1 at x0, falling to 0 over w (0 before x0)
static func _bump(x: float, x0: float, w: float) -> float:
	if x < x0:
		return 0.0
	return 1.0 - smoothstep(0.0, w, x - x0)
