extends Node
## THE REAL-PLAY DRIVER of the getaway (--gw-real, getaway/DESIGN.md sections 5 and 6; wrapped by
## getaway/tools/realplay.py). Inside a tools/shot.py run the director (getaway/director.gd) then
## takes the REAL play path: Sim.shot_mode off, the title card, the build behind it exactly as in
## play, the clock advanced by director._process with the real frame delta (no fixed step,
## Engine.time_scale 1, the normal physics rate). This node only plays the player's part and
## watches:
##   - keys: real InputEventKey events (Input.parse_input_event + flush, as the self-test does),
##     from --gw-keys=ITEM,ITEM,... ; ITEM is KEY@T[+WAIT][-T2][~HOLD]: pressed once the clock
##     has reached T and WAIT more seconds of wall time have passed (a player who waits at a
##     gate), released when the clock reaches T2, or after HOLD wall seconds, default 0.1 s.
##     Items are PRESSED in list order (an item waits for the one before it), released
##     independently. M opens the scene menu (it pauses the tree: this node keeps running, the
##     director does not), the next M closes it; Backspace restarts after the hand-over.
##   - snaps: --gw-snap=T1,T2,... saves OUT_t<T>.png in list order, each in the first frame whose
##     clock is at or past T (the real path never lands on T exactly: the PNG and the log give
##     the t it shows). "card" as an item saves the title card (the first drawn frame).
##   - the end: --gw-end=T: once every key and snap is done and the clock is at or past T, the
##     checks run, the main shot is saved and the game quits (exit 0 / 1). --gw-wall=S is a
##     safety limit in wall seconds after the build (default 300).
##   - the log: one line per drawn frame "RP|frame|wall ms|delta ms|t|s|idle|beat|shot|set|phase|
##     director us|paused|prompt|events" (getaway/tools/realplay.py makes the hitch tables of it),
##     then "[realplay] PASS|FAIL what: numbers" lines and "GETAWAY REALPLAY PASS|FAIL".
## It runs with PROCESS_MODE_ALWAYS and before every other node (priority -200), so the keys it
## sends in a frame reach the ui and the director in that frame, as real input does.

const Sim = preload("res://scripts/sim.gd")

var d                         ## the director
var shot_path := ""
var keys: Array = []          ## [{name, code, t, wait, t_up, hold, state 0/1/2, seen_us, down_us}]
var snaps: Array = []         ## [{tag, t, path, done}]
var _snap_prev := [-INF, 0]   ## [t, restarts] of the last snap: a smaller t waits for a restart
var end_t := INF
var wall_max := 300.0
var frames := 0
var rows := 0
var _t0_us := 0
var _built_us := -1
var _last_us := 0
var _ending := false
var _card_saved := false
var _prev := {}               ## the last director frame's numbers (for the checks)

# what the checks collect
var _gate_rec := {}           ## gate id -> {reach_t, idle0, key_t, key_idle, opened_t}
var _tap_rec := {}            ## tap id -> {first_line_t, state, q_t, resolved_t}
var _cut := {}                ## the hall -> city switch: {t, frame, ok}
var _set_bad: Array = []
var _pause := {}              ## {open_t, open_sim, open_idle, close_frame, t_after, sim_after, dt_after}
var _paused_frames := 0
var _restart := {}            ## {key_t, after: {t, set, phase, on_mount}}
var _handover := {}
var _back: Array = []
var _hud: Array = []          ## [t, hud kmh, car kmh] during the grace
var _prev_t := -INF
var _prev_restarts := 0
var _prompt_prev := ""


func setup(p_d, p_shot: String) -> void:
	d = p_d
	shot_path = p_shot
	name = "RealPlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -200
	_t0_us = Time.get_ticks_usec()
	_last_us = _t0_us
	var o: Dictionary = d.opts
	var base := shot_path.get_basename()
	for v in String(o.get("gw-snap", "")).split(",", false):
		var tag := String(v).strip_edges()
		if tag == "card":
			snaps.append({"tag": "card", "t": -INF, "path": "%s_card.png" % base, "done": false})
		else:
			snaps.append({"tag": tag, "t": float(tag), "path": "%s_t%06.2f.png" % [base, float(tag)], "done": false})
	for item in String(o.get("gw-keys", "")).split(",", false):
		var k := _parse_key(String(item))
		if not k.is_empty():
			keys.append(k)
	end_t = float(o.get("gw-end", "INF")) if o.has("gw-end") else INF
	wall_max = float(o.get("gw-wall", "300"))
	print("[realplay] keys %s, snaps %s, end t %s, wall limit %.0f s" % [
		keys.map(func(k): return "%s@%.2f+%.2f" % [k["name"], k["t"], k["wait"]]), snaps.map(func(s): return s["tag"]), str(end_t), wall_max])
	d.ticked.connect(_on_tick)
	_card_snap.call_deferred()


## KEY@T[+WAIT][-T2][~HOLD]
func _parse_key(item: String) -> Dictionary:
	var at := item.split("@")
	if at.size() != 2:
		push_error("[realplay] key item '%s': expected KEY@T[+WAIT][-T2][~HOLD]" % item)
		return {}
	var rest := at[1]
	var hold := 0.1
	var t_up := INF
	var wait := 0.0
	if rest.contains("~"):
		hold = float(rest.get_slice("~", 1))
		rest = rest.get_slice("~", 0)
	if rest.contains("-"):
		t_up = float(rest.get_slice("-", 1))
		hold = INF
		rest = rest.get_slice("-", 0)
	if rest.contains("+"):
		wait = float(rest.get_slice("+", 1))
		rest = rest.get_slice("+", 0)
	var code: int = d._keycode(at[0])
	if code == KEY_NONE:
		push_error("[realplay] key item '%s': unknown key" % item)
		return {}
	return {"name": at[0], "code": code, "t": float(rest), "wait": wait, "t_up": t_up, "hold": hold, "state": 0, "seen_us": -1, "down_us": -1}


# ---------------------------------------------------------------------------------------------
# every frame, before anything else (also while the tree is paused)

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	frames += 1
	var paused := get_tree().paused
	if paused:
		_paused_frames += 1
	# one log line per frame, written at the start of the next one: the director's numbers and
	# events of the frame before, and how long that frame lasted (delta)
	_log_frame(now, delta, paused)
	if not d._built:
		return
	# the HUD the last frame showed (the speeder camera updates it after the director's frame)
	if String(_prev.get("phase", "")) == "grace" and d.controller != null and d.controller.hud != null and d.controller.hud.visible:
		var txt := String(d.controller.hud._telemetry.text)
		var kmh := txt.get_slice(" km/h", 0).strip_edges().to_float() if txt.contains("km/h") else -1.0
		_hud.append([float(_prev["t"]), kmh, float(_prev["car_kmh"])])
	if _built_us < 0:
		_built_us = now
	_drive_keys(now)
	if not _ending and (now - _built_us) * 1e-6 > wall_max:
		print("[realplay] wall limit %.0f s reached at t %.2f: ending" % [wall_max, d.t])
		_finish()


func _drive_keys(now: int) -> void:
	var t: float = d.t
	var gate_open := true   # items are pressed in list order
	for k in keys:
		if int(k["state"]) == 0:
			if not gate_open:
				continue
			if t >= float(k["t"]) - 1e-6 and int(k["seen_us"]) < 0:
				k["seen_us"] = now
			if int(k["seen_us"]) >= 0 and (now - int(k["seen_us"])) * 1e-6 >= float(k["wait"]) - 1e-6:
				_on_key(k)   # before the event: a key can restart or pause synchronously
				_send(int(k["code"]), true)
				k["state"] = 1
				k["down_us"] = now
				k["down_t"] = d.t
			else:
				gate_open = false
				continue
		if int(k["state"]) == 1:
			var up := false
			if float(k["t_up"]) < INF:
				up = t >= float(k["t_up"]) - 1e-6
			else:
				up = (now - int(k["down_us"])) * 1e-6 >= float(k["hold"])
			if up:
				_send(int(k["code"]), false)
				k["state"] = 2


func _send(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	print("[realplay] key %s %s at t %.3f (frame %d%s)" % [OS.get_keycode_string(code), "down" if pressed else "up", d.t, frames, ", paused" if get_tree().paused else ""])


## what a key press means for the checks (recorded right after it was sent)
func _on_key(k: Dictionary) -> void:
	var code := int(k["code"])
	if code == KEY_M:
		if get_tree().paused:   # the menu is open: this M closes it
			_pause["close_frame"] = frames
			_pause["closed_t"] = d.t
			_pause["closed_sim"] = Sim.t
		else:
			_pause = {"open_t": d.t, "open_sim": Sim.t, "open_idle": d.idle, "open_frame": frames, "paused_now": get_tree().paused}
	elif code == KEY_BACKSPACE:
		_restart = {"key_t": d.t, "key_phase": d.phase, "restarts0": d.restarts}
	for g in d._gates:
		if int(g[2]) == code and absf(d.t - float(g[1])) < 1e-4:
			var r: Dictionary = _gate_rec.get(String(g[0]), {})
			r["key_t"] = d.t
			r["key_idle"] = d.idle
			r["key_frame"] = frames
			_gate_rec[String(g[0])] = r


func _log_frame(now: int, delta: float, paused: bool) -> void:
	var ev := ""
	if d._built:
		ev = ";".join(d.events)
		d.events.clear()
	var pr := ""
	var ui = _ui()
	if ui != null and ui.line != null and ui.line.visible:
		pr = String(ui.line._label.text).replace("|", "/")
	print("RP|%d|%.2f|%.2f|%.4f|%.4f|%.3f|%s|%s|%s|%s|%d|%d|%s|%s" % [
		frames, (now - _t0_us) * 1e-3, delta * 1000.0, d.t, d.c.s if d.c != null else 0.0, d.idle,
		d.c.beat if d.c != null else "", d.c.shot if d.c != null else "",
		("warm" if not d._built else d.stage.shown) if d.stage != null else "card", d.phase, d.frame_us, 1 if paused else 0, pr, ev])
	rows += 1


func _ui():
	for m in d.mods:
		if String(m["id"]) == "ui":
			return m["inst"]
	return null


# ---------------------------------------------------------------------------------------------
# after every director frame

func _on_tick() -> void:
	if not d._built or d._warming:
		return   # the warm-up frames behind the title card are stills, not play
	var t: float = d.t
	var st = d.stage
	# the clock never runs backwards (except by a restart)
	if d.restarts == _prev_restarts and t < _prev_t - 1e-9:
		_back.append([_prev_t, t])
	# the set on screen is the shot's set in the same frame, and only that set is visible
	var want := "city" if d.phase != "script" else String(d.shot_at(t)[2])
	if not st.has_set(want):
		want = st.shown
	var ok: bool = st.shown == want and (st.hall == null or st.hall.visible == (st.shown == "hall")) and (st.city == null or st.city.visible == (st.shown == "city"))
	if not ok and _set_bad.size() < 5:
		_set_bad.append("t %.3f shown %s want %s" % [t, st.shown, want])
	if _cut.is_empty() and String(_prev.get("set", "")) == "hall" and st.shown == "city" and d.restarts == _prev_restarts:
		_cut = {"t": t, "t_prev": float(_prev.get("t", 0.0)), "frame": frames, "ok": ok, "shot": d.c.shot}
	# gates: when the clock first stands at one, and when it moves on
	for g in d._gates:
		var id := String(g[0])
		var r: Dictionary = _gate_rec.get(id, {})
		if not r.has("reach_t") and absf(t - float(g[1])) < 1e-6 and String(d.q[id]["state"]) == "pending":
			r["reach_t"] = t
			r["idle0"] = d.idle
			r["reach_frame"] = frames
		if r.has("key_t") and not r.has("opened_t") and String(d.q[id]["state"]) == "hit" and t > float(g[1]) + 1e-6:
			r["opened_t"] = t
			r["opened_frame"] = frames
			r["state"] = "hit"
		_gate_rec[id] = r
	# taps: the first frame the prompt line shows its label, and how the window was resolved
	var ui = _ui()
	var line_text := ""
	if ui != null and ui.line != null and ui.line.visible:
		line_text = String(ui.line._label.text)
	for qe in d.timeline.get("QTES", []):
		if String(qe[1]) != "tap":
			continue
		var id := String(qe[0])
		var r: Dictionary = _tap_rec.get(id, {"t0": float(qe[3]), "t1": float(qe[4]), "label": String(qe[6])})
		if line_text == String(qe[6]) and t >= float(qe[3]) - 0.5 and t <= float(qe[4]) + 0.5 and not r.has("line_on"):
			r["line_on"] = t
		if r.has("line_on") and not r.has("line_off") and line_text != String(qe[6]):
			r["line_off"] = t
		var state := String((d.q.get(id, {}) as Dictionary).get("state", "pending"))
		if state != "pending" and not r.has("state"):
			r["state"] = state
			r["q_t"] = float(d.q[id].get("t", -1.0))
			r["resolved_t"] = t
		_tap_rec[id] = r
	# the pause: the first director frame after the menu closed
	if _pause.has("close_frame") and not _pause.has("t_after"):
		_pause["t_after"] = t
		_pause["sim_after"] = Sim.t
		_pause["dt_after"] = d.c.dt
		_pause["t_before"] = float(_pause.get("open_t", 0.0))
	# the hand-over and the grace
	if _handover.is_empty() and not d.handover_log.is_empty() and d.handover_log.has("cam"):
		_handover = d.handover_log.duplicate()
	if d.handover_log.has("release") and not _handover.has("release"):
		_handover["release"] = d.handover_log["release"]
	# the restart
	if not _restart.is_empty() and not _restart.has("after") and d.restarts > int(_restart.get("restarts0", 0)):
		_restart["after"] = {"t": t, "set": st.shown, "phase": d.phase, "on_mount": d.car_body != null and d.car_body.get_parent() == d.car_mount,
			"parked": d.vehicle == null or not d.vehicle.visible}
	_prev = {"t": t, "set": st.shown, "phase": d.phase, "car_kmh": (d.c.car_v as Vector3).length() * 3.6}
	_prev_t = t
	_prev_restarts = d.restarts
	_snaps_due()
	if not _ending and t >= end_t - 1e-6 and _all_done():
		_finish()


func _all_done() -> bool:
	for k in keys:
		if int(k["state"]) != 2:
			return false
	for s in snaps:
		if not s["done"]:
			return false
	return true


func _snaps_due() -> void:
	for s in snaps:
		if s["done"]:
			continue
		if String(s["tag"]) == "card":
			return   # saved by _card_snap
		var after_restart: bool = d.restarts > int(_snap_prev[1])
		if d.t >= float(s["t"]) - 1e-6 and (float(s["t"]) >= float(_snap_prev[0]) or after_restart):
			s["done"] = true
			_snap_prev = [float(s["t"]), d.restarts]
			d.events.append("snap")
			_save(String(s["path"]), "t %.3f" % d.t)
		return   # in list order


func _card_snap() -> void:
	for s in snaps:
		if String(s["tag"]) == "card" and not s["done"]:
			s["done"] = true
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(String(s["path"]))
			print("SHOT_SAVED %s (the title card, frame %d, built %s)" % [s["path"], frames, d._built])


func _save(p: String, what: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(p)
	print("SHOT_SAVED %s %dx%d err=%d (real %s, frame %d, phase %s, idle %.2f)" % [p, img.get_width(), img.get_height(), err, what, frames, d.phase, d.idle])


# ---------------------------------------------------------------------------------------------
# the checks and the end

var _fails := 0


func check(ok: bool, what: String, numbers := "") -> bool:
	print("[realplay] %s %s: %s" % ["PASS" if ok else "FAIL", what, numbers])
	if not ok:
		_fails += 1
	return ok


func _finish() -> void:
	_ending = true
	d.events.append("end")
	check(d.card_frames >= 1 and d._card == null, "the title card shows and goes", "drawn %d frames, gone %s" % [d.card_frames, d._card == null])
	check(d.builds == 1, "the sets are built once", "%d builds" % d.builds)
	for g in d._gates:
		var id := String(g[0])
		var r: Dictionary = _gate_rec.get(id, {})
		if not r.has("key_t"):
			check(true, "gate %s (no key sent in this run)" % id, str(r))
			continue
		var held: float = float(r.get("key_idle", 0.0)) - float(r.get("idle0", 0.0))
		check(r.has("reach_t") and held > 0.2 and r.has("opened_t") and int(r.get("opened_frame", 999999)) - int(r.get("key_frame", 0)) <= 2,
			"gate %s holds the clock and opens on a real key event" % id,
			"reached t %.3f, held %.2f s (idle), key at t %.3f frame %s, moving again at t %.3f frame %s" % [
				float(r.get("reach_t", -1.0)), held, float(r.get("key_t", -1.0)), r.get("key_frame", "-"), float(r.get("opened_t", -1.0)), r.get("opened_frame", "-")])
	var tap_keys := {}
	for k in keys:
		tap_keys[int(k["code"])] = k
	for qe in d.timeline.get("QTES", []):
		if String(qe[1]) != "tap":
			continue
		var id := String(qe[0])
		var r: Dictionary = _tap_rec.get(id, {})
		var t0 := float(qe[3])
		var t1 := float(qe[4])
		var state := String(r.get("state", "pending"))
		var on_ok: bool = r.has("line_on") and float(r["line_on"]) >= t0 - 0.1 - 0.06 and float(r["line_on"]) <= t0 + 0.06
		var res_ok := false
		if state == "hit":
			res_ok = float(r.get("q_t", -1.0)) >= t0 - 0.1 - 1e-6 and float(r.get("q_t", -1.0)) < t1
		elif state == "miss":
			res_ok = absf(float(r.get("q_t", -1.0)) - t1) < 1e-4 and float(r.get("resolved_t", -1.0)) <= t1 + 0.06
		check(on_ok and res_ok, "tap %s: its line opens at %.2f and the window closes at %.2f" % [id, t0, t1],
			"line on at t %s, off at t %s, %s at t %s (resolved in the frame at t %s)" % [
				_fmt(r.get("line_on")), _fmt(r.get("line_off")), state, _fmt(r.get("q_t")), _fmt(r.get("resolved_t"))])
	check(not _cut.is_empty() and bool(_cut.get("ok", false)) and _set_bad.is_empty(), "the cut to the city happens in one frame",
		"%s; bad frames %s" % [str(_cut), _set_bad if not _set_bad.is_empty() else "none"])
	var cd: Dictionary = _handover.get("cam", {"pos": INF, "ang": INF, "lens": INF})
	check(not _handover.is_empty() and float(cd["pos"]) < 0.05 and float(cd["ang"]) < 0.2 and float(cd["lens"]) < 1.0,
		"no camera jump at the hand-over", "%.4f m, %.4f deg, %.3f px (t %s)" % [cd["pos"], cd["ang"], cd["lens"], _fmt(_handover.get("t"))])
	var rel: Dictionary = _handover.get("release", {})
	check(String(rel.get("why", "")) == "W", "the grace ends on W", str(rel))
	var worst := 0.0
	var n := 0
	for h in _hud:
		if float(h[2]) > 1.0 and float(h[1]) >= 0.0:
			n += 1
			worst = maxf(worst, absf(float(h[1]) - float(h[2])) / float(h[2]))
	check(n > 0 and worst <= 0.05, "the HUD shows the car's speed during the grace (within 5 %)",
		"%d frames, worst %.1f %%%s" % [n, worst * 100.0, (", first %s" % str(_hud[0])) if n > 0 else ""])
	if not _restart.is_empty():
		var a: Dictionary = _restart.get("after", {})
		check(not a.is_empty() and float(a.get("t", 99.0)) <= 0.06 and String(a.get("set", "")) == "hall" and String(a.get("phase", "")) == "script" and bool(a.get("on_mount", false)) and bool(a.get("parked", false)),
			"Backspace restarts into the hall", "key in phase %s at t %.2f; after: %s" % [_restart.get("key_phase", "?"), float(_restart.get("key_t", -1.0)), str(a)])
	if not _pause.is_empty():
		var ok_p: bool = _pause.has("t_after") and absf(float(_pause.get("closed_t", -1.0)) - float(_pause["open_t"])) < 1e-6 \
			and absf(float(_pause.get("closed_sim", -1.0)) - float(_pause["open_sim"])) < 1e-6 \
			and float(_pause["t_after"]) - float(_pause["open_t"]) <= float(_pause.get("dt_after", 0.0)) + 1e-6 \
			and float(_pause.get("dt_after", 1.0)) <= d.MAX_DT + 1e-6 and _paused_frames > 5
		check(ok_p, "M pauses: the clock and Sim.t stand, and go on without a jump",
			"open at t %.4f (Sim.t %.4f), at close t %.4f (Sim.t %.4f), first frame after t %.4f (+%.4f, its dt %.4f), %d paused frames" % [
				float(_pause.get("open_t", -1.0)), float(_pause.get("open_sim", -1.0)), float(_pause.get("closed_t", -1.0)), float(_pause.get("closed_sim", -1.0)),
				float(_pause.get("t_after", -1.0)), float(_pause.get("t_after", 0.0)) - float(_pause.get("open_t", 0.0)), float(_pause.get("dt_after", -1.0)), _paused_frames])
	check(_back.is_empty(), "the clock never runs backwards (except by a restart)", "%d steps back %s" % [_back.size(), _back.slice(0, 3)])
	print("[realplay] %d frames logged, %d checks failed" % [rows, _fails])
	print("GETAWAY REALPLAY %s" % ("PASS" if _fails == 0 else "FAIL"))
	if get_tree().paused:
		get_tree().paused = false
	d._halt = true
	await RenderingServer.frame_post_draw
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
	d._restore_globals()
	get_tree().quit(0 if _fails == 0 else 1)


static func _fmt(v) -> String:
	if v == null:
		return "-"
	return "%.3f" % float(v)
