extends Node
## THE GETAWAY SELF-TEST (--gw-selftest; run it with `python getaway/tools/selftest.py`, which
## wraps tools/shot.py, prints the test lines and exits 0 / 1). The director makes this node in
## a fixed-step live run (getaway/director.gd: one tick = live_step screen seconds, the
## speeder's own physics stepping with it), and it drives the scene with synthetic keys
## (Input.parse_input_event + Input.flush_buffered_events, as openworld/speeder/check.gd does).
## One line per check: "[getaway-test] PASS|FAIL what: numbers"; at the end
## "GETAWAY SELFTEST PASS" or "GETAWAY SELFTEST FAIL", and the process exits 0 or 1.
##
## The spine's checks: (a) the clock never runs backwards, gates hold, open on their key and by
## themselves with --gw-auto; (b) the set on screen is the shot's set in the very frame it
## changes, never a set that is not built, and the flight colliders are live at the release;
## (c) no camera jump at the hand-over; (d) the car body's world transform is continuous across
## it; (e) free flight: W held 2 s keeps >= 80 % of the speed without a collision; no key at
## all ends hovering without a collision; (f) restart returns to t 0, the hall, the car body on
## the mount. (g) "no SCRIPT ERROR in the log" is checked by getaway/tools/selftest.py.
##
## OTHER OWNERS ADD CHECKS in their own folder: a script res://getaway/<folder>/selftest*.gd
## (or res://getaway/selftest_*.gd) with `func run(st) -> void` (it may await). It runs after
## the spine's checks, in file-name order, each after st.d.restart(). The helpers on `st`:
##   st.d                    the director (d.t, d.idle, d.q, d.phase, d.stage, d.vehicle, ...)
##   st.check(ok, what, numbers := "") -> bool    one test line
##   await st.tick(n := 1)   n director frames; await st.seconds(x)
##   await st.until(cond: Callable, max_s) -> bool   tick until cond.call() is true
##   st.press(key) / st.release(key) / await st.tap(key)   key: a name ("F", "Space") or a keycode
##   st.restart(t := 0.0)    d.restart(t)
##   st.info(text)           a "[getaway-test] INFO" line (not a check)

const Cam = preload("res://getaway/cam.gd")

var d
var passes := 0
var fails := 0
var _prev_t := -INF
var _prev_restarts := -1
var _back: Array = []      ## clock steps backwards: [t_prev, t]
var _set_bad: Array = []   ## frames with a wrong or half-switched set
var _switches := 0
var _prev_shown := ""
var _rec: Array = []       ## body samples [t, origin, basis, speed]
var _recording := false
var _min_ratio := INF
var _collided := 0
var _watch_v := 0.0
var _watching := false


func setup(p_d) -> void:
	d = p_d
	name = "GetawaySelftest"
	d.ticked.connect(_on_tick)
	_run.call_deferred()


# ---------------------------------------------------------------------------------------------
# helpers (also for other owners' checks)

func check(ok: bool, what: String, numbers := "") -> bool:
	if ok:
		passes += 1
	else:
		fails += 1
	print("[getaway-test] %s %s: %s" % ["PASS" if ok else "FAIL", what, numbers])
	return ok


func info(text: String) -> void:
	print("[getaway-test] INFO " + text)


func tick(n := 1) -> void:
	for i in n:
		await d.ticked


func seconds(x: float) -> void:
	await tick(maxi(1, ceili(x / d.live_step - 1e-6)))


func until(cond: Callable, max_s: float) -> bool:
	var n := ceili(max_s / d.live_step)
	for i in n:
		if cond.call():
			return true
		await d.ticked
	return cond.call()


func _code(key) -> int:
	if key is int:
		return key
	return d._keycode(String(key))


func press(key) -> void:
	d._key_event(_code(key), true)


func release(key) -> void:
	d._key_event(_code(key), false)


func tap(key) -> void:
	press(key)
	await tick(2)
	release(key)


func restart(p_t := 0.0) -> void:
	d.restart(p_t)


# ---------------------------------------------------------------------------------------------
# every director frame: the clock and the set (a, b), and the recorders

func _on_tick() -> void:
	if d.restarts == _prev_restarts and d.t < _prev_t - 1e-9:
		_back.append([_prev_t, d.t])
	_prev_restarts = d.restarts
	_prev_t = d.t
	var st = d.stage
	var shown: String = st.shown
	var want := "city" if d.phase != "script" else String(d.shot_at(d.t)[2])
	if not st.has_set(want):
		want = shown   # the fallback (one log line) is the stage's business; it must be a built set
	var ok: bool = st.has_set(shown) and shown == want
	if st.hall != null and st.hall.visible != (shown == "hall"):
		ok = false
	if st.city != null and st.city.visible != (shown == "city"):
		ok = false
	if not ok and _set_bad.size() < 5:
		_set_bad.append("t %.3f shown %s want %s hall %s city %s" % [d.t, shown, want,
			str(st.hall.visible) if st.hall != null else "-", str(st.city.visible) if st.city != null else "-"])
	if shown != _prev_shown:
		_switches += 1
		_prev_shown = shown
	if _recording and d.car_body != null and is_instance_valid(d.car_body):
		var g: Transform3D = d.car_body.global_transform
		_rec.append([d.t, g.origin, g.basis.orthonormalized(), (d.c.car_v as Vector3).length(), d.phase])
	if _watching and d.vehicle != null:
		var sp: float = d.vehicle.velocity.length()
		# the measured speed once the speeder's own physics has moved it (on the release frame it
		# has not stepped yet: its real velocity is still the parked 0)
		if d.phase == "free" and d.physics_live:
			sp = minf(sp, d.vehicle.get_real_velocity().length())
		_min_ratio = minf(_min_ratio, sp / maxf(_watch_v, 0.001))
		if d.phase == "free" and d.vehicle.get_slide_collision_count() > 0:
			_collided += 1


# ---------------------------------------------------------------------------------------------
# the run

func _run() -> void:
	await tick(2)
	var step: float = d.live_step
	var th: float = d.t_handover()
	var auto0: bool = d.auto
	info("live step %.5f s, T_HANDOVER %.2f, gates %s, ui module %s, vehicle %s, city %s" % [
		step, th, d._gates.map(func(g): return g[0]), "loaded" if d.ui_loaded else "not loaded",
		"yes" if d.vehicle != null else "NO", d.stage.city_mode])

	# (a) gates: the clock holds at a pending gate, opens on its key, and by itself with --gw-auto
	if d._gates.is_empty():
		check(false, "gates", "no entry of kind \"gate\" in timeline.QTES: nothing holds the clock")
	for g in d._gates:
		var id := String(g[0])
		var tg: float = g[1]
		d.auto = false
		restart(tg - 0.25)
		var reached: bool = await until(func(): return absf(d.t - tg) < 1e-6, 1.0)
		var idle0: float = d.idle
		await seconds(0.5)
		var held: bool = reached and absf(d.t - tg) < 1e-6 and String(d.q[id]["state"]) == "pending"
		check(held and absf(d.idle - idle0 - 0.5) <= 2.0 * step, "gate %s holds the clock" % id,
			"t %.4f (gate %.2f), idle +%.3f s in 0.5 s, state %s" % [d.t, tg, d.idle - idle0, d.q[id]["state"]])
		await tap(g[2])
		var opened: bool = await until(func(): return String(d.q[id]["state"]) == "hit", 0.3)
		await seconds(0.2)
		check(opened and d.t > tg + 0.1, "gate %s opens on its key %s (%s answers)" % [id, OS.get_keycode_string(int(g[2])), "the ui" if d.ui_loaded else "the director"],
			"state %s, t %.3f 0.2 s later" % [d.q[id]["state"], d.t])
		d.auto = true
		restart(tg - 0.25)
		await until(func(): return absf(d.t - tg) < 1e-6, 1.0)
		var auto_open: bool = await until(func(): return String(d.q[id]["state"]) == "hit", 2.0)
		var waited: float = d._gate_wait.get(id, 0.0)
		check(auto_open and absf(waited - d.GATE_AUTO) <= 2.0 * step, "gate %s opens by itself with --gw-auto" % id,
			"after %.3f s of waiting (want %.1f)" % [waited, d.GATE_AUTO])
	d.auto = auto0

	# (c), (d), (e1): the hand-over, the grace, W held
	if d.vehicle == null:
		check(false, "hand-over", "no speeder (no home berth with --gw-city=%s)" % d.stage.city_mode)
	else:
		d.auto = true
		restart(th - 2.0)
		_rec.clear()
		_recording = true
		var handed: bool = await until(func(): return d.phase != "script", 2.5)
		var hl: Dictionary = d.handover_log
		var cd: Dictionary = hl.get("cam", {"pos": INF, "ang": INF, "lens": INF})
		check(handed and float(cd["pos"]) < 0.05 and float(cd["ang"]) < 0.2 and float(cd["lens"]) < 1.0,
			"(c) no camera jump at the hand-over (last scripted vs the speeder camera's first frame)",
			"%.4f m, %.4f deg, %.3f px lens (t %.3f)" % [cd["pos"], cd["ang"], cd["lens"], hl.get("t", -1.0)])
		var colliders := 0
		if d.stage.collision != null:
			for b in d.stage.collision.get_children():
				if b is StaticBody3D and (b as StaticBody3D).collision_layer != 0:
					colliders += 1
		check(colliders > 0, "(b) flight colliders live at the hand-over", "%d collider bodies on" % colliders)
		await seconds(0.4)
		var v_h: Vector3 = hl.get("v", Vector3.ZERO)
		check(d.phase == "grace" and d.vehicle.visible and d.controller.hud.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,
			"grace: the speeder carries the car on under its own camera and HUD until a key",
			"phase %s at t %.2f, speed %.1f m/s (hand-over %.1f), HUD %s, mouse %d" % [d.phase, d.t, d.vehicle.velocity.length(), v_h.length(), d.controller.hud.visible, Input.mouse_mode])
		# the HUD shows the car's true speed in the grace (it reads get_real_velocity(): the grace
		# is real motion, move_and_slide)
		await get_tree().process_frame   # the speeder camera refreshes its HUD in _process
		var txt := String(d.controller.hud._telemetry.text)
		var hud_kmh := txt.get_slice(" km/h", 0).strip_edges().to_float() if txt.contains("km/h") else -1.0
		var car_kmh: float = (d.c.car_v as Vector3).length() * 3.6
		var real_kmh: float = d.vehicle.get_real_velocity().length() * 3.6
		check(d.phase == "grace" and car_kmh > 1.0 and absf(hud_kmh - car_kmh) <= 0.05 * car_kmh and absf(real_kmh - car_kmh) <= 0.05 * car_kmh,
			"the HUD shows the car's speed during the grace (within 5 %)",
			"HUD \"%s\" = %.0f km/h, car %.1f km/h, real velocity %.1f km/h, phase %s" % [txt.get_slice("   ", 0), hud_kmh, car_kmh, real_kmh, d.phase])
		_watch_v = v_h.length()
		_min_ratio = INF
		_collided = 0
		_watching = true
		press(KEY_W)
		await tick(2)
		var rel: Dictionary = hl.get("release", {})
		check(d.phase == "free" and String(rel.get("why", "")) == "W", "a fresh W ends the grace", "phase %s, release %s" % [d.phase, rel])
		await seconds(2.0)
		release(KEY_W)
		_watching = false
		var sp_end: float = d.vehicle.get_real_velocity().length()
		check(_min_ratio >= 0.8 and _collided == 0, "(e) W held 2 s: speed kept, no collision",
			"min %.0f %% of %.1f m/s, end %.1f m/s, %d frames with a collision" % [_min_ratio * 100.0, _watch_v, sp_end, _collided])
		await seconds(0.6)
		_recording = false
		_check_body(step, th)

		# (e2) no key at all: the grace runs out, the speeder brakes to a hover
		restart(th - 0.3)
		var freed: bool = await until(func(): return d.phase == "free", 0.3 + d.GRACE_MAX + 0.3)
		var rel2: Dictionary = d.handover_log.get("release", {})
		check(freed and String(rel2.get("why", "")) == "time" and absf(float(rel2.get("grace", 0.0)) - d.GRACE_MAX) <= 2.0 * step,
			"the grace ends by itself after %.1f s without a key" % d.GRACE_MAX, "release %s" % rel2)
		_watch_v = 1.0
		_collided = 0
		_watching = true
		await seconds(6.0)
		_watching = false
		var sp: float = d.vehicle.get_real_velocity().length()
		check(sp < 0.3 and _collided == 0, "(e) no key: it ends hovering without a collision",
			"speed %.2f m/s after 6 s, %d frames with a collision, at %s" % [sp, _collided, str(d.vehicle.to_global(d.BODY_PIVOT))])

	# (f) restart
	d.auto = auto0
	restart(0.0)
	await tick(1)
	var on_mount: bool = d.car_body != null and d.car_body.get_parent() == d.car_mount
	var parked: bool = d.vehicle == null or (not d.vehicle.visible and not d.vehicle.is_physics_processing())
	check(d.t <= 2.0 * step and d.stage.shown == String(d.shot_at(0.0)[2]) and on_mount and parked and d.phase == "script",
		"(f) restart returns to the start",
		"t %.4f, set %s, car body on the mount %s, speeder parked %s, phase %s, idle %.2f" % [d.t, d.stage.shown, on_mount, parked, d.phase, d.idle])

	# (a), (b) over the whole run
	check(_back.is_empty(), "(a) the clock never runs backwards", "%d steps back %s" % [_back.size(), _back.slice(0, 3)])
	check(_set_bad.is_empty(), "(b) the set on screen is the shot's set in the frame it changes, always a built one",
		"%d set switches, %s" % [_switches, _set_bad if not _set_bad.is_empty() else "no bad frame"])

	# other owners' checks
	for p in _extra_scripts():
		var scr = load(p)
		if scr == null or not (scr is GDScript) or not (scr as GDScript).can_instantiate():
			check(false, "extra checks %s" % p, "does not load")
			continue
		var inst = (scr as GDScript).new()
		if not inst.has_method("run"):
			check(false, "extra checks %s" % p, "no func run(st)")
			continue
		info("running %s" % p)
		d.auto = auto0
		restart(0.0)
		await inst.run(self)
		if inst is Node and not (inst as Node).is_inside_tree():
			(inst as Node).free()

	print("[getaway-test] %d passed, %d failed" % [passes, fails])
	print("GETAWAY SELFTEST %s" % ("PASS" if fails == 0 else "FAIL"))
	d.finish(0 if fails == 0 else 1)


## (d) the car body across the hand-over: no step beyond |v| dt + 0.05 m, none over 0.5 deg
func _check_body(step: float, th: float) -> void:
	var worst_over := -INF
	var worst_ang := 0.0
	var where := ""
	var n := 0
	for i in range(1, _rec.size()):
		var a: Array = _rec[i - 1]
		var b: Array = _rec[i]
		if float(a[0]) < th - 0.6 or float(b[0]) > th + 1.5:
			continue
		n += 1
		var dt := maxf(float(b[0]) - float(a[0]), 0.0)
		var dp := (b[1] as Vector3).distance_to(a[1])
		var allow := maxf(float(a[3]), float(b[3])) * dt + 0.05
		var ang := rad_to_deg(Quaternion(a[2]).angle_to(Quaternion(b[2])))
		if dp - allow > worst_over:
			worst_over = dp - allow
			where = "t %.3f->%.3f %s->%s: %.3f m (allowed %.3f)" % [a[0], b[0], a[4], b[4], dp, allow]
		worst_ang = maxf(worst_ang, ang)
	var hl: Dictionary = d.handover_log
	check(n > 10 and worst_over <= 0.0 and worst_ang <= 0.5, "(d) the car body is continuous across the hand-over",
		"%d steps from t %.2f to %.2f; worst %s; max rotation step %.3f deg; at the reparent %s (mount vs assembly %s)" % [
			n, th - 0.6, th + 1.5, where, worst_ang, hl.get("body", {}), hl.get("mount_vs_assembly", {})])


func _extra_scripts() -> Array:
	var out: Array = []
	var root := "res://getaway/"
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.begins_with("selftest_") and f.ends_with(".gd"):
			out.append(root + f)
	for sub in dir.get_directories():
		var sd := DirAccess.open(root + sub)
		if sd == null:
			continue
		for f in sd.get_files():
			if f.begins_with("selftest") and f.ends_with(".gd"):
				out.append(root + sub + "/" + f)
	out.sort()
	return out
