extends RefCounted
## THE GETAWAY'S CAMERAS (owner: shots; getaway/DESIGN.md sections 5, 7, 12; the shot list with
## its reasoning: getaway/notes/shots.md; the cuts and rates: getaway/timeline.gd).
##
##   Shots.pose(c) -> the camera pose of this frame (getaway/cam.gd format), a pure function of
##   the frame context c (t, s, idle, shot, st, su, car, win_xf ...). Spaces used:
##     "hall"  the casino's coordinates (hall frames that are paintings the car passes through)
##     "win"   the window frame of the set on screen (the match cut S15 / S16)
##     "car"   the car's pivot frame, full attitude (the pull-up chase S26: the world turns round it)
##     "world" city paintings and the dive S19..S25 (built here from the car's pivot frame by
##             _fall / _carlook, so the dive's horizon and screen direction are fixed in the world),
##             and "carh": the car's position and HEADING only (no pitch or roll, so the hall
##             never tilts), resolved here into "world" (decision 10)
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
const MATCH_PP := Vector2(836.0, 556.0)   ## u centred (camin, round 3): the window in the middle of both panels
## S07: the house men at the foot of the stairs (hall-local, at about head height); S07B: the
## middle of the two lamps with the car on the plinth (pivot (4, 1.35, -26.5), heading 350.22)
const S07_MEN := Vector3(-8.5, 1.0, -42.0)
const S07B_LAMPS := Vector3(3.45, 1.22, -29.70)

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
		"S07":   # seated, close from the right rear: his hat in the middle, the two house men coming
			# down the stairs behind him (upper right), the car's dark tail under the prompt line
			# (a calm dark mass in the band u 466..1206, v 740..800); G1 waits here
			var p7 := Cam.mix(Cam.look(Vector3(8.0, 1.9, -21.5), S07_MEN, 1500.0, Vector2(1060.0, 470.0), 0.0, "hall"),
				Cam.look(Vector3(7.6, 1.85, -22.0), S07_MEN, 1560.0, Vector2(1050.0, 470.0), 0.0, "hall"), _smooth(u))
			return _breathe(p7, c, _gate_t("G1"))
		"S07B":  # THE ANSWER TO F: low ahead of the nose, the lamps in the middle third; they flare
			# (13.4..13.9), the lift glows light, the car rises at us (14.0..); behind it the
			# hall's black south end; a small punch-in on the flare
			var k7 := _smooth(clampf((t - 13.0) / 1.5, 0.0, 1.0))
			var at7: Vector3 = S07B_LAMPS + Vector3(0.0, 0.30 * k7, 0.0)
			var p7b := Cam.look(Vector3(5.6, 0.95, -34.0).lerp(Vector3(5.45, 1.25, -34.3), k7), at7,
				lerpf(1400.0, 1520.0, _smooth(clampf((t - 13.3) / 0.6, 0.0, 1.0))), Vector2(836.0, 450.0), 0.0, "hall")
			return Cam.shake(p7b, t, _bump(t, 13.42, 0.35) * 0.12)
		"S08":   # THE concept frame, never moved, never shaken; G2 waits here (it breathes only while it waits)
			return _breathe(Cam.hall(0.0, 3.1, 0.0, 0.0, 0.0, 2600.0, 1068.0, 450.0), c, _gate_t("G2"))
		"S09":   # the charge, from behind the plinth: the car pulls away up the hall; T1
			return Cam.mix(Cam.hall(4.4, 2.3, -15.5, -6.0, 0.0, 1250.0, 836.0, 495.0),
				Cam.hall(4.2, 2.1, -19.5, -6.0, 0.0, 1250.0, 836.0, 495.0), u * u)
		# ---------------------------------------------------------------- HALL
		"S10":   # low on the floor left of its line, looking north up the dais: it leaps in over our
			# right shoulder and climbs INTO the picture toward the table and the chandelier; the
			# players scatter left; the slots behind the camera (out of frame)
			var p10 := Cam.look(Vector3(-1.4, 0.7, -36.0), Vector3(0.6, 2.6, -47.0), 1100.0, Vector2(836.0, 430.0), 0.0, "hall")
			return Cam.shake(p10, t, _bump(c.st, 0.15, 0.3) * 0.22)
		"S11":   # profile across the table, slow: the car passes left to right, the cards in the air
			return Cam.mix(Cam.hall(9.2, 2.7, -47.6, -94.7, 0.0, 1850.0, 836.0, 596.0),
				Cam.hall(9.2, 2.7, -50.4, -94.7, 0.0, 1850.0, 836.0, 596.0), u)
		"S12":   # behind the chandelier, at its foot: down and away through the great arch, the cards'
			# arc under and behind the chandelier (y 2..4) in the frame
			return Cam.mix(Cam.hall(-3.2, 4.3, -40.5, 6.0, 0.0, 1100.0, 836.0, 520.0),
				Cam.hall(-2.8, 4.1, -43.0, 6.0, 0.0, 1100.0, 836.0, 520.0), 1.0 - (1.0 - u) * (1.0 - u))
		# ---------------------------------------------------------------- VESTIBULE
		"S13":   # the chase across the far zone (heading only), long lens: the window grows big behind
			# the car; it starts inside the great arch's opening (its reveal the frame)
			return Cam.mix(_carh(c, 0.4, 1.0, 18.0, 0.0, 0.0, 1900.0, 836.0, 500.0),
				_carh(c, 0.3, 1.1, 15.0, 0.0, 0.0, 1900.0, 836.0, 500.0), _smooth(u))
		"S14":   # the keyhole reverse, from the window wall: the lamps come at us (less floor)
			return Cam.hall(0.0, 2.2, -162.0, 180.0, 0.0, 2600.0, 836.0, 620.0)
		"S15":   # MATCH A: locked behind the car on the window's axis; it ends ON the match pose
			return _win(0.0, MATCH_Y, MATCH_D + _pivot_zwin(c) - _glass_z(), 0.0, 0.0, MATCH_F, MATCH_PP.x, MATCH_PP.y)
		# ---------------------------------------------------------------- GLASS
		"S16":   # MATCH B: outside, the same window on the same pixels; the glass bursts at us
			var p16 := Cam.mix(_win(0.0, MATCH_Y, -MATCH_D, 180.0, 0.0, MATCH_F, MATCH_PP.x, MATCH_PP.y),
				_win(0.0, MATCH_Y + 0.4, -MATCH_D + 3.5, 180.0, 0.0, MATCH_F * 1.15, MATCH_PP.x, MATCH_PP.y), _smooth(u))   # camin: a push IN on the burst (the match frame is its first)
			return Cam.shake(p16, t, _bump(c.st, 0.0, 0.35) * 0.3)
		"S16B":  # INSIDE THE CLOUD: close beside the nose as it comes through, the shards between us
			# and the lamps and his hat, the broken window lit behind; a slow drift back with it
			var a16 := Vector3(-0.1, 5.6, -2.0).lerp(Vector3(-0.1, 5.5, -3.2), _smooth(u))
			return Cam.look(Vector3(3.3, 6.5, -6.6).lerp(Vector3(3.7, 6.7, -7.6), _smooth(u)), a16, 1150.0, Vector2(800.0, 470.0), 0.0, "win")
		"S17":   # low beside the rail, the style lens shifted up: it comes over the terrace
			return Cam.mix(Cam.style(-68.5, 480.5, -62.0, 325.0, -15.0), Cam.style(-68.0, 480.3, -61.2, 325.0, -19.0), _smooth(u))
		"S18":   # the wide painting: the whole tower, the window a warm point; the title (mood.gd)
			return Cam.style(-12.0, 480.0, 200.0, 345.0, -14.0)
		# ---------------------------------------------------------------- DIVE (the lab's final cut,
		# getaway/lab/dive_final.gd; all WORLD poses on screen time; u = c.su = the lab's own u)
		"S19":   # BRINK: from the west at the terrace's height; it runs out over the rail and tips
			return Cam.mix(Cam.look(Vector3(-99.0, 487.0, -47.0), Vector3(-75.0, 484.0, -60.0), 1300.0, Vector2(760.0, 470.0)),
				Cam.look(Vector3(-99.0, 487.5, -46.0), Vector3(-75.0, 483.0, -58.0), 1400.0, Vector2(800.0, 470.0)), _smooth(u))
		"S20":   # DROP: held over the terrace edge looking down the face; it falls away from us
			return Cam.look(Vector3(-84.0, 489.0, -47.0), (c.car as Transform3D).origin, 950.0, Vector2(900.0, 470.0), 50.0)
		"S21":   # NOSE1: ahead of the nose, back up at him; the tower and the red sky behind
			var e21 := Vector3(1.0, 2.1, -9.5).lerp(Vector3(0.9, 2.0, -8.2), _smooth(u))
			return _carlook(c.car, e21, DIVE_HEAD + Vector3(0.0, 0.15, 0.0), 1250.0, Vector2(836.0, 400.0))
		"S22":   # FALL1: over his shoulder straight down the fall; tooth 1; T2; dodge 1 slides right
			# camout: pinned 50 px higher (the prompt band stays clear); runs to 38.15 so the jink
			# past tooth 1 plays out in this frame
			return _fall((c.car as Transform3D).origin, Z_LINE1, 0.0, u, Vector2(560.0, 380.0))
		"S23":   # LEDGE: a pan from a fixed place low beside the stepped heads; the car slides past y 400
			var at23: Vector3 = (c.car as Transform3D).origin.lerp(Vector3(-78.0, 404.0, -52.0), 0.40)
			return Cam.shake(Cam.look(Vector3(-114.0, 372.0, -30.0), at23, 1800.0, Vector2(800.0, 400.0), -14.0), t, _scrape(c, "T2", "scrape_T2") * 0.35)
		"S24":   # FALL2 (camout): from the open side of the line, tooth 2 beside the car at the end of its
			# line; T3, dodge 2 jinking right past it, T4; cut after T4 closes
			var p24 := _fall_out((c.car as Transform3D).origin, Z_LINE2, 0.6, 3.2, u, Vector2(600.0, 330.0))
			return Cam.shake(p24, t, _scrape(c, "T3", "scrape_T3") * 0.5)
		"S25":   # NOSE2: ahead of the nose; the camera lags dodge 2's slide (catches up by 42.4); T4
			var e25 := Vector3(1.4, 2.3, -8.8).lerp(Vector3(1.0, 2.0, -7.6), _smooth(u))
			var p25 := _carlook(c.car, e25, DIVE_HEAD + Vector3(0.0, 0.15, 0.0), 1150.0, Vector2(880.0, 250.0))   # camout: head at u 880 (where S24 leaves the car; the ring-2 slit panels pushed off the right edge)
			var lag: float = 0.35 * ((c.car as Transform3D).origin.z - Z_LINE2) * (1.0 - smoothstep(41.5, 42.4, t))
			p25["origin"] = (p25["origin"] as Vector3) - Vector3(0.0, 0.0, lag)
			return p25
		# ---------------------------------------------------------------- PULL-OUT
		"S26":   # the chase through the pull-up: as the nose comes up the world swings round it
			return Cam.mix(_car(-0.3, 1.7, 9.2, 0.0, 0.0, 950.0, 836.0, 250.0),
				_car(0.0, 2.6, 10.4, 0.0, 0.0, 1000.0, 836.0, 220.0), _smooth(u))
		"S27":   # SCENE 1: the reference painting, the camera only slides; the car through opening 2
			# camout: the painting first, then a slow push (f 1000 -> S27_F about S27_ZOOM, the point
			# under the arcade where the car runs) so its lamps read; the slide of 2 m stays
			var k27 := _smooth(u)
			var f27 := lerpf(1000.0, S27_F, k27)
			var pp27 := S27_ZOOM + (Vector2(Cam.STYLE_U0, Cam.STYLE_V0) - S27_ZOOM) * (f27 / 1000.0)
			return Cam.pose("world", Vector3(2.0 * k27, 249.2, 137.0), Cam.ypr(0.0, 0.0), f27, pp27)
		# ---------------------------------------------------------------- HAND-OVER
		"S28":   # the climb: a level camera behind it through opening 2, the turn and both banks seen
			# against a held horizon (heading only, damped), then settled on the speeder's chase of
			# the LEVEL car by T_HANDOVER - 1.2 (the director's ease then only adds pitch and roll)
			var yh: float = ((Path.car(float(c.s), {})["xf"]) as Transform3D).origin.y
			return Cam.shake(_climb(c.car, t, yh), t, _scrape(c, "T4", "scrape_T4") * 0.5)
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


# ---------------------------------------------------------------------------------------------
# the dive (S19..S25; moved from getaway/lab/dive_final.gd, notes getaway/lab/dive_final.md)

## the dive lines (world z of the car before each dodge; notes/path.md A.3: d 57, d 50.5)
const Z_LINE1 := -57.0
const Z_LINE2 := -50.5
## the driver's head, car pivot frame
const DIVE_HEAD := Vector3(-0.44, 0.62, 0.85)


## over his shoulder straight down the fall, in WORLD space: the eye rides the car's height on the
## roof (east) side, but follows only `follow` of the dodge's slide south (FALL1 0: none), so the
## tooth stays put and the car jinks to screen right (south) past it. Frame up = east, right =
## south, the wall left.
static func _fall(car: Vector3, z_line: float, follow: float, u: float, ref_px: Vector2) -> Dictionary:
	var ze := lerpf(z_line, car.z, follow)
	var eye := Vector3(car.x + 2.2, car.y + lerpf(9.0, 7.8, _smooth(u)), ze + 0.3)
	var fwd := Vector3(0.0, -1.0, 0.10).normalized()
	var ref := Vector3(car.x, car.y, ze)
	return _pin(eye, fwd, Vector3(1.0, 0.0, 0.0), 760.0, ref, ref_px)


## a world pose at eye looking along fwd, up hint `up`, its lens shifted so `ref` lands on ref_px
static func _pin(eye: Vector3, fwd: Vector3, up: Vector3, f: float, ref: Vector3, ref_px: Vector2) -> Dictionary:
	var back := -fwd.normalized()
	var x := up.cross(back).normalized()
	var y := back.cross(x)
	var bs := Basis(x, y, back)
	var q := (ref - eye) * bs
	var pp := ref_px
	if -q.z > 1e-3:
		pp = Vector2(ref_px.x - f * q.x / -q.z, ref_px.y + f * q.y / -q.z)
	return Cam.pose("world", eye, bs, f, pp)


## a world pose from an eye and a target given in the car's pivot frame (frame up = the roof)
static func _carlook(car: Transform3D, eye: Vector3, at: Vector3, f: float, at_px: Vector2) -> Dictionary:
	var b := car.basis.orthonormalized()
	var from := car * eye
	var to := car * at
	var back := (from - to).normalized()
	var x := (b * Vector3.UP).cross(back).normalized()
	var y := back.cross(x)
	var bs := Basis(x, y, back)
	var q := (to - from) * bs
	var pp := at_px
	if -q.z > 1e-3:
		pp = Vector2(at_px.x - f * q.x / -q.z, at_px.y + f * q.y / -q.z)
	return Cam.pose("world", from, bs, f, pp)


# ---------------------------------------------------------------------------------------------
# the climb (S28; camout): opening 2 -> the banked climb -> the hand-over (notes/path.md A.8)

## the car's compass bearing in degrees (clockwise from north = -Z), from its heading frame
static func _bearing(car: Transform3D) -> float:
	var h := carh_xf(car)
	var f := -h.basis.z
	return rad_to_deg(atan2(f.x, -f.z))


## S28: a level camera (yaw only, the lens shift does the rest) behind the car on a bearing half
## way between the car's own and a slow reference, so the left turn and the roll read on a held
## horizon; it trails the car's height in the climb (the city drops away under it), then settles
## on the speeder's chase pose of the car's heading frame by CLIMB_SETTLE[1]
const CLIMB_SETTLE := [49.85, 50.80]
static func _climb(car: Transform3D, t: float, y_hit: float = INF) -> Dictionary:
	var cb := _bearing(car)
	var ref := 108.0 + (78.0 - 108.0) * _smooth((t - 47.7) / 1.6) + (88.0 - 78.0) * _smooth((t - 49.3) / 0.9)
	var hc := cb + wrapf(ref - cb, -180.0, 180.0) * 0.5
	var hb := Basis(Vector3.UP, deg_to_rad(-hc))
	# the passage: from 24 m back and a little below the car, the arch of opening 2 and the train
	# on the deck above it in frame; then in to 15 m, 3 m over the car (u = the move into the climb)
	var w := _smooth((t - 47.85) / 0.6)
	var back := lerpf(24.0, 15.0, w) - 3.0 * _smooth((t - 48.6) / 1.2)
	var up := lerpf(-1.5, 3.0, w)
	var lag := 5.0 * _smooth((t - 48.0) / 0.8) * (1.0 - _smooth((t - 49.4) / 0.9))
	var eye := car.origin + hb * Vector3(-2.2, up, back) - Vector3(0.0, lag, 0.0)
	if y_hit < INF:   # a T4 miss climbs higher into the soffit: the eye keeps the hit line's height
		eye.y += y_hit - car.origin.y
	var at_px := Vector2(836.0, lerpf(lerpf(720.0, 560.0, w), 600.0, _smooth((t - 48.3) / 0.6)))
	var orbit := Cam.look(eye, car.origin, 1000.0, at_px)
	var k := _smoother((t - float(CLIMB_SETTLE[0])) / (float(CLIMB_SETTLE[1]) - float(CLIMB_SETTLE[0])))
	if k <= 0.0:
		return orbit
	var chase_lv := Cam.chase(carh_xf(car))
	return chase_lv if k >= 1.0 else Cam.mix(orbit, chase_lv, k)

## S27 (scene 1): the lens at the shot's end and the frame point the push is centred on
const S27_F := 1700.0
const S27_ZOOM := Vector2(620.0, 440.0)

## camout: a missed tap's scrape as a short closed-form kick of the camera: 1 at the scrape's
## story second (Path.EVENTS[ev]) falling to 0 over w story seconds; 0 on a hit
static func _scrape(c, id: String, ev: String, w: float = 0.22) -> float:
	if Path.state(c.q, id) != "miss":
		return 0.0
	return _bump(float(c.s), float(Path.EVENTS[ev]), w)


## camout: FALL2 down the fall from 3.2 m out on the open (south) side of the dive line, so tooth 2
## shows beside the car (not under it) at the end of its line; the eye follows 0.6 of dodge 2's
## slide, so the car jinks right past the lip in the same frame
static func _fall_out(car: Vector3, z_line: float, follow: float, south: float, u: float, ref_px: Vector2) -> Dictionary:
	var zl := lerpf(z_line, car.z, follow)
	var eye := Vector3(car.x + 2.2, car.y + lerpf(9.0, 7.8, _smooth(u)), zl + south + 0.3)
	var fwd := Vector3(0.0, -1.0, 0.10).normalized()
	return _pin(eye, fwd, Vector3(1.0, 0.0, 0.0), 760.0, Vector3(car.x, car.y, zl), ref_px)
