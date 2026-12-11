extends Node
## THE REAL-PLAY DRIVER of the getaway (--gw-real, getaway/DESIGN.md sections 5 and 6; wrapped by
## getaway/tools/realplay.py). Inside a tools/shot.py run the director (getaway/director.gd) then
## takes the REAL play path: Sim.shot_mode off, the opening (the card, the painting under the
## title while the city builds, the warm-up behind it), the clock advanced by director._process
## with the real frame delta (no fixed step, Engine.time_scale 1, the normal physics rate). This
## node only plays the player's part and watches:
##   - keys: real InputEventKey events (Input.parse_input_event + flush, as the self-test does),
##     from --gw-keys=ITEM,ITEM,... ; ITEM is KEY@T[+WAIT][-T2][~HOLD]: pressed once the clock
##     has reached T and WAIT more seconds of wall time have passed (a player who waits at a
##     gate), released when the clock reaches T2, or after HOLD wall seconds, default 0.1 s.
##     Items are PRESSED in list order (an item waits for the one before it), released
##     independently. M opens the scene menu (it pauses the tree: this node keeps running, the
##     director does not), the next M closes it; Backspace restarts after the hand-over.
##   - snaps: --gw-snap=T1,T2,... saves OUT_t<T>.png in list order, each in the first frame whose
##     clock is at or past T (the real path never lands on T exactly: the PNG and the log give
##     the t it shows). "card" saves the title card (the first drawn frame), "cover" the
##     opening's painting exactly as the director grabbed it (OUT_cover.png).
##   - the end: --gw-end=T: once every key and snap is done and the clock is at or past T, the
##     checks run, the main shot is saved and the game quits (exit 0 / 1). --gw-wall=S is a
##     safety limit in wall seconds after the build (default 300).
##   - the trip (--gw-trip=T:KEY): leaving and coming back. In the first entry the driver plays
##     by itself (each gate's key after 0.3 s, each tap's key 0.1 s into its window) and presses
##     KEY (a digit: main.gd switches scene) once the clock is at T. It waits at the tree's root
##     (it outlives the switch), checks the other scene (the globals the getaway left behind,
##     the clock running, no node of the getaway), saves OUT_trip.png there, opens the scene
##     menu (M) and chooses the getaway with its quick key. The getaway's second entry finds this
##     driver (director._setup_real_run) and is played with --gw-keys / --gw-snap / --gw-end as a
##     first entry would be. The other scene is a shot run's scene: main.gd puts it in shot mode
##     (frozen clock, a shot after 8 frames); the driver undoes that right after its _ready
##     (the clock as the getaway left it, no shot), as the game would have it without --shot.
##   - keys in the opening: --gw-open-keys=PHASE:KEY,... presses KEY (a digit: main.gd would switch
##     scene; M: the scene menu) in the first frame the opening is in PHASE (painting, warm; the
##     build blocks, so a key pressed during it arrives in the warm-up). The opening must hold
##     them off: the scene stays, the menu stays shut, play starts (director._lock_scene_keys).
##   - the cover check: the first live frame (read back right after it is drawn) against the
##     cover (the painting as presented): play must start from the same picture (no pop).
##   - the log: one line per drawn frame "RP|frame|wall ms|delta ms|t|s|idle|beat|shot|set|phase|
##     director us|paused|prompt|events" (getaway/tools/realplay.py makes the hitch tables of it;
##     before the first live frame `set` is the opening's phase: card, painting, build, warm),
##     then "[realplay] PASS|FAIL what: numbers" lines and "GETAWAY REALPLAY PASS|FAIL".
## It runs with PROCESS_MODE_ALWAYS and before every other node (priority -200), so the keys it
## sends in a frame reach the ui and the director in that frame, as real input does.

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")

var d                         ## the director (null between two entries of a trip)
var shot_path := ""
var keys: Array = []          ## [{name, code, t, wait, t_up, hold, state 0/1/2, seen_us, down_us}]
var snaps: Array = []         ## [{tag, t, path, done}]
var _snap_prev := [-INF, 0]   ## [t, restarts] of the last snap: a smaller t waits for a restart
var end_t := INF
var wall_max := 300.0
var frames := 0
var rows := 0
var entry := 1                ## the getaway's entries in this run (a trip makes two)
var _t0_us := 0
var _built_us := -1
var _last_us := 0
var _ending := false
var _prev := {}               ## the last director frame's numbers (for the checks)

# what the checks collect (per entry: attach() clears them)
var _gate_rec := {}           ## gate id -> {reach_t, idle0, key_t, key_idle, opened_t}
var _tap_rec := {}            ## tap id -> {first_line_t, state, q_t, resolved_t}
var _cut := {}                ## the hall -> city switch: {t, frame, ok}
var _set_bad: Array = []
var _pauses: Array = []       ## [{open_t, open_sim, open_veil, close_frame, closed_t, ..., t_after, sim_after, dt_after}]
var _paused_frames := 0
var _restart := {}            ## {key_t, after: {t, set, phase, on_mount}}
var _handover := {}
var _back: Array = []
var _hud: Array = []          ## [t, hud kmh, car kmh] during the grace
var _prev_t := -INF
var _prev_restarts := 0
var open_keys: Array = []     ## [{phase, name, code, sent, sent_phase, sent_frame}] (--gw-open-keys)
var _first_img: Image         ## the first live frame as presented (against the cover)
var _open := {}               ## the opening: {first_t, first_veil, first_title, cover_frames, uncovered, fade_err, fade: [[t, veil, title]]}

# the trip
var trip_t := INF
var trip_key := KEY_NONE
var trip_state := ""          ## "" (no trip), "wait", "leaving", "arrived", "other", "menu", "returning", "back"
var trip := {}                ## what was seen
var trip_checks: Array = []   ## [ok, what, numbers] of the other scene, re-printed at the end
var _gate_seen := {}          ## entry 1 of a trip: gate id -> wall us the clock reached it
var _taps_sent := {}


func setup(p_d, p_shot: String) -> void:
	d = p_d
	shot_path = p_shot
	name = "RealPlay"
	add_to_group("getaway_realplay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -200
	_t0_us = Time.get_ticks_usec()
	_last_us = _t0_us
	var o: Dictionary = d.opts
	var base := shot_path.get_basename()
	for v in String(o.get("gw-snap", "")).split(",", false):
		var tag := String(v).strip_edges()
		if tag == "card" or tag == "cover":
			snaps.append({"tag": tag, "t": -INF, "path": "%s_%s.png" % [base, tag], "done": false})
		else:
			snaps.append({"tag": tag, "t": float(tag), "path": "%s_t%07.3f.png" % [base, float(tag)], "done": false})
	for item in String(o.get("gw-open-keys", "")).split(",", false):
		var pk := String(item).split(":")
		var code: int = d._keycode(pk[1]) if pk.size() == 2 else KEY_NONE
		if code == KEY_NONE:
			push_error("[realplay] --gw-open-keys item '%s': expected PHASE:KEY" % item)
			continue
		open_keys.append({"phase": pk[0], "name": pk[1], "code": code, "sent": false})
	for item in String(o.get("gw-keys", "")).split(",", false):
		var k := _parse_key(String(item))
		if not k.is_empty():
			keys.append(k)
	end_t = float(o.get("gw-end", "INF")) if o.has("gw-end") else INF
	wall_max = float(o.get("gw-wall", "300"))
	if o.has("gw-trip"):
		var tk := String(o["gw-trip"]).split(":")
		if tk.size() == 2:
			trip_t = float(tk[0])
			trip_key = d._keycode(tk[1])
			trip_state = "wait"
			get_tree().node_added.connect(_on_node_added)
			_to_root.call_deferred()
		else:
			push_error("[realplay] --gw-trip=%s: expected T:KEY" % o["gw-trip"])
	print("[realplay] keys %s, snaps %s, end t %s, wall limit %.0f s%s" % [
		keys.map(func(k): return "%s@%.2f+%.2f" % [k["name"], k["t"], k["wait"]]), snaps.map(func(s): return s["tag"]), str(end_t), wall_max,
		(", trip: key %s at t %.2f" % [OS.get_keycode_string(trip_key), trip_t]) if trip_state != "" else ""])
	_watch(d)
	_card_snap.call_deferred()


## the driver waits at the tree's root: a scene switch frees the director, not this node
func _to_root() -> void:
	if get_parent() != get_tree().root:
		reparent(get_tree().root, false)


func _watch(p_d) -> void:
	p_d.ticked.connect(_on_tick)
	p_d.tree_exiting.connect(func(): d = null)


## the getaway entered again in the same run (director._setup_real_run): play this entry as a first
func attach(p_d) -> void:
	d = p_d
	entry += 1
	_gate_rec = {}
	_tap_rec = {}
	_cut = {}
	_set_bad = []
	_pauses = []
	_paused_frames = 0
	_restart = {}
	_handover = {}
	_back = []
	_hud = []
	_prev_t = -INF
	_prev_restarts = 0
	_prev = {}
	_open = {}
	_built_us = -1
	_snap_prev = [-INF, 0]
	if trip_state == "returning":
		trip_state = "back"
		trip["back_ms"] = (Time.get_ticks_usec() - _t0_us) / 1000
	print("[realplay] entry %d of the getaway: the driver plays it" % entry)
	_watch(d)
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


## the keys and snaps of the list play the last entry (the only one without a trip)
func _scripted() -> bool:
	return trip_state == "" or entry >= 2


# ---------------------------------------------------------------------------------------------
# every frame, before anything else (also while the tree is paused)

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	frames += 1
	var paused := get_tree().paused
	if paused:
		_paused_frames += 1
	if not is_instance_valid(d):
		d = null
	if d == null:
		if trip_state == "" and not _ending:
			_ending = true
			print("[realplay] FAIL the getaway is still on screen: it was left without a trip (a key in the opening switched the scene?) at frame %d" % frames)
			print("GETAWAY REALPLAY FAIL")
			get_tree().quit(1)
			return
		_trip_away(now, delta)
		return
	# one log line per frame, written at the start of the next one: the director's numbers and
	# events of the frame before, and how long that frame lasted (delta)
	_log_frame(now, delta, paused)
	_cover_snap()
	if not d._built:
		_open_keys_due()
		return
	# the HUD the last frame showed (the speeder camera updates it after the director's frame)
	if String(_prev.get("phase", "")) == "grace" and d.controller != null and d.controller.hud != null and d.controller.hud.visible:
		var txt := String(d.controller.hud._telemetry.text)
		var kmh := txt.get_slice(" km/h", 0).strip_edges().to_float() if txt.contains("km/h") else -1.0
		_hud.append([float(_prev["t"]), kmh, float(_prev["car_kmh"])])
	if _built_us < 0:
		_built_us = now
	if _scripted():
		_drive_keys(now)
	else:
		_auto_play(now)
	if trip_state == "wait" and not _scripted() and d.t >= trip_t - 1e-6:
		_leave()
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


## --gw-open-keys: a key in the opening's phase (the director's _input must hold it off)
func _open_keys_due() -> void:
	if not _scripted():
		return
	for k in open_keys:
		if not k["sent"] and String(d.opening) == String(k["phase"]):
			k["sent"] = true
			k["sent_phase"] = String(d.opening)
			k["sent_frame"] = frames
			k["menu"] = _menu_state()
			print("[realplay] opening key %s in phase %s (frame %d): the opening must hold it off" % [k["name"], d.opening, frames])
			_send(int(k["code"]), true)
			_send(int(k["code"]), false)
			k["after"] = _menu_state()


## {open: the scene menu is open, switching: main.gd started a scene switch, scene: Sim.scene}
func _menu_state() -> Dictionary:
	var main = d.get_parent() if d != null else null
	var menu = main.get("menu") if main != null else null
	return {"open": menu != null and bool(menu.get("is_open")), "switching": main != null and bool(main.get("_switching")),
		"scene": Sim.scene, "paused": get_tree().paused}


## entry 1 of a trip: the player plays by himself (gates after 0.3 s, taps 0.1 s into the window)
func _auto_play(now: int) -> void:
	var t: float = d.t
	for qe in d.timeline.get("QTES", []):
		var id := String(qe[0])
		if String((d.q.get(id, {}) as Dictionary).get("state", "")) != "pending" or _taps_sent.has(id):
			continue
		var code: int = d._keycode(String(qe[2]))
		if String(qe[1]) == "gate":
			if absf(t - float(qe[3])) < 1e-4:
				if not _gate_seen.has(id):
					_gate_seen[id] = now
				elif (now - int(_gate_seen[id])) * 1e-6 >= 0.3:
					_taps_sent[id] = true
					_send(code, true)
					_send(code, false)
		elif t >= float(qe[3]) + 0.1 and t < float(qe[4]):
			_taps_sent[id] = true
			_send(code, true)
			_send(code, false)


func _send(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	print("[realplay] key %s %s at t %.3f (frame %d%s)" % [OS.get_keycode_string(code), "down" if pressed else "up", d.t if d != null else -1.0, frames, ", paused" if get_tree().paused else ""])


## what a key press means for the checks (recorded right before it is sent)
func _on_key(k: Dictionary) -> void:
	var code := int(k["code"])
	if code == KEY_M:
		if get_tree().paused and not _pauses.is_empty():   # the menu is open: this M closes it
			var p: Dictionary = _pauses[_pauses.size() - 1]
			p["close_frame"] = frames
			p["closed_t"] = d.t
			p["closed_sim"] = Sim.t
			p["closed_veil"] = d.veil_alpha(d.t)
			p["closed_veil_shown"] = d._card_bg.color.a if d._card_bg != null else -1.0
		else:
			_pauses.append({"open_t": d.t, "open_sim": Sim.t, "open_idle": d.idle, "open_frame": frames,
				"open_veil": d._card_bg.color.a if d._card_bg != null else -1.0, "paused_frames0": _paused_frames})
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
	var where: String = d.stage.shown if d._built else (String(d.opening) if String(d.opening) != "" else "card")
	print("RP|%d|%.2f|%.2f|%.4f|%.4f|%.3f|%s|%s|%s|%s|%d|%d|%s|%s" % [
		frames, (now - _t0_us) * 1e-3, delta * 1000.0, d.t, d.c.s if d.c != null else 0.0, d.idle,
		d.c.beat if d.c != null else "", d.c.shot if d.c != null else "",
		where, d.phase, d.frame_us, 1 if paused else 0, pr, ev])
	rows += 1


func _ui():
	for m in d.mods:
		if String(m["id"]) == "ui" and m.get("ready", true):
			return m["inst"]
	return null


# ---------------------------------------------------------------------------------------------
# after every director frame

func _on_tick() -> void:
	if d == null or not d._built or d._warming:
		return   # the opening's frames and the warm-up behind the cover are not play
	var t: float = d.t
	var st = d.stage
	# the opening: the first live frame, the fades
	if _open.is_empty() and not d.opening_log.is_empty():
		_open = {"first_t": t, "first_veil": d._card_bg.color.a, "first_title": d._card_title.modulate.a, "cover_dropped": d._cover == null,
			"fade_err": 0.0, "fade": [], "rise": 0}
		_grab_first()
	if not _open.is_empty() and d._card_bg != null and d.restarts == 0 and t <= d.TITLE_FADE + 0.2:
		var va: float = d._card_bg.color.a
		var ta: float = d._card_title.modulate.a
		var want_v: float = d.veil_alpha(t)
		var want_t: float = d.title_alpha(t)
		_open["fade_err"] = maxf(float(_open["fade_err"]), maxf(absf(va - want_v), absf(ta - want_t)))
		var fl: Array = _open["fade"]
		if not fl.is_empty() and (va > float(fl[fl.size() - 1][1]) + 1e-6 or ta > float(fl[fl.size() - 1][2]) + 1e-6):
			_open["rise"] = int(_open["rise"]) + 1
		fl.append([t, va, ta])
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
	# a pause: the first director frame after the menu closed
	if not _pauses.is_empty():
		var p: Dictionary = _pauses[_pauses.size() - 1]
		if p.has("close_frame") and not p.has("t_after"):
			p["t_after"] = t
			p["sim_after"] = Sim.t
			p["dt_after"] = d.c.dt
			p["paused_frames"] = _paused_frames - int(p.get("paused_frames0", 0))
	# the hand-over and the grace
	if _handover.is_empty() and not d.handover_log.is_empty() and d.handover_log.has("cam"):
		_handover = d.handover_log.duplicate()
	if d.handover_log.has("release") and not _handover.has("release"):
		_handover["release"] = d.handover_log["release"]
	# the restart
	if not _restart.is_empty() and not _restart.has("after") and d.restarts > int(_restart.get("restarts0", 0)):
		_restart["after"] = {"t": t, "set": st.shown, "phase": d.phase, "on_mount": d.car_body != null and d.car_body.get_parent() == d.car_mount,
			"parked": d.vehicle == null or not d.vehicle.visible, "veil": d._card_bg.color.a if d._card_bg != null else -1.0,
			"title": d._card_title.modulate.a if d._card_title != null else -1.0}
	_prev = {"t": t, "set": st.shown, "phase": d.phase, "car_kmh": (d.c.car_v as Vector3).length() * 3.6}
	_prev_t = t
	_prev_restarts = d.restarts
	if _scripted():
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
		if String(s["tag"]) == "card" or String(s["tag"]) == "cover":
			return   # saved by _card_snap / _cover_snap
		var after_restart: bool = d.restarts > int(_snap_prev[1])
		if d.t >= float(s["t"]) - 1e-6 and (float(s["t"]) >= float(_snap_prev[0]) or after_restart):
			s["done"] = true
			_snap_prev = [float(s["t"]), d.restarts]
			d.events.append("snap")
			_save(String(s["path"]), "t %.3f" % d.t)
		return   # in list order


## the first live frame exactly as presented (for the cover check; a read-back: tagged snap)
func _grab_first() -> void:
	if _cov() == null:
		return
	d.events.append("snap")
	await RenderingServer.frame_post_draw
	_first_img = get_viewport().get_texture().get_image()


## the opening's cover picture: the director's while the opening runs, its test copy after play started
func _cov() -> Image:
	if d == null:
		return null
	return d.cover_img if d.cover_img != null else d.cover_test


## mean and largest per-channel difference (0..255) of two pictures and the share of pixels
## that differ by more than 8 in a channel (realplay.py image_diff), on every STEP-th pixel
static func image_diff(a: Image, b: Image, step := 2) -> Dictionary:
	if a == null or b == null or a.get_size() != b.get_size():
		return {}
	var ia := a.duplicate() as Image
	var ib := b.duplicate() as Image
	ia.convert(Image.FORMAT_RGB8)
	ib.convert(Image.FORMAT_RGB8)
	var da := ia.get_data()
	var db := ib.get_data()
	var w := ia.get_width()
	var h := ia.get_height()
	var sum := 0
	var big := 0
	var mx := 0
	var n := 0
	for y in range(0, h, step):
		var row := y * w * 3
		for x in range(0, w, step):
			var i := row + x * 3
			var d0 := absi(da[i] - db[i])
			var d1 := absi(da[i + 1] - db[i + 1])
			var d2 := absi(da[i + 2] - db[i + 2])
			var m := maxi(d0, maxi(d1, d2))
			sum += d0 + d1 + d2
			mx = maxi(mx, m)
			if m > 8:
				big += 1
			n += 1
	return {"mean": float(sum) / float(n * 3), "max": mx, "share": float(big) / float(n)}


func _card_snap() -> void:
	if not _scripted():
		return
	for s in snaps:
		if String(s["tag"]) == "card" and not s["done"]:
			s["done"] = true
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(String(s["path"]))
			print("SHOT_SAVED %s (the title card, frame %d, built %s)" % [s["path"], frames, d._built if d != null else false])


## the opening's painting as the director grabbed it (the cover), saved once it exists
func _cover_snap() -> void:
	if not _scripted() or d.cover_img == null:
		return
	for s in snaps:
		if String(s["tag"]) == "cover" and not s["done"]:
			s["done"] = true
			var err: int = (d.cover_img as Image).save_png(String(s["path"]))
			print("SHOT_SAVED %s %dx%d err=%d (the cover: the painting as presented, opening %s, frame %d)" % [
				s["path"], d.cover_img.get_width(), d.cover_img.get_height(), err, d.opening, frames])


func _save(p: String, what: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(p)
	print("SHOT_SAVED %s %dx%d err=%d (real %s, frame %d, phase %s, idle %.2f)" % [p, img.get_width(), img.get_height(), err, what, frames, d.phase if d != null else "-", d.idle if d != null else 0.0])


# ---------------------------------------------------------------------------------------------
# the trip: leaving the getaway, the other scene, coming back

func _leave() -> void:
	trip_state = "leaving"
	var sv: Dictionary = d._saved
	trip = {"t": d.t, "phase": d.phase, "beat": d.c.beat, "shot": d.c.shot, "set": d.stage.shown,
		"want": {"frozen": bool(sv["frozen"]), "shot_mode": bool(sv["shot_mode"]), "scale": float(sv["scale"]), "tps": int(sv["tps"]),
			"steps": int(sv["steps"]), "mouse": int(sv["mouse"]), "fog": sv["fog"], "sim_t": float(sv["sim_t"])},
		"left_ms": (Time.get_ticks_usec() - _t0_us) / 1000}
	print("[realplay] trip: leaving the getaway at t %.3f (%s, %s, phase %s) with key %s" % [d.t, d.c.beat, d.c.shot, d.phase, OS.get_keycode_string(trip_key)])
	_send(trip_key, true)
	_send(trip_key, false)


## every node that enters the tree during the trip: the other scene's main arrives first
func _on_node_added(n: Node) -> void:
	if trip_state == "leaving" and n.get_parent() == get_tree().root and n != self:
		# the globals exactly as the getaway left them, before the next scene's _ready touches them
		trip["at_arrival"] = {"frozen": Sim.frozen, "shot_mode": Sim.shot_mode, "scale": Engine.time_scale, "tps": Engine.physics_ticks_per_second,
			"steps": Engine.max_physics_steps_per_frame, "mouse": Input.mouse_mode, "fog_same": Builder.fog_params == trip["want"]["fog"],
			"sim_t": Sim.t, "paused": get_tree().paused}
		trip["scene"] = Sim.scene
		trip_state = "arrived"
	elif trip_state == "arrived" and String(n.name) == "SceneMenu":
		# the other scene's main._ready is done but for the menu and the deferred shot: undo what
		# --shot did to it, as the game would have it
		var main := n.get_parent()
		var a: Dictionary = trip["at_arrival"]
		if main != null and main.get("opts") is Dictionary:
			(main.opts as Dictionary)["shot-frames"] = "1000000000"   # main._take_shot never fires
		Sim.shot_mode = bool(a["shot_mode"])
		Sim.frozen = bool(a["frozen"])
		Sim.t = float(a["sim_t"])
		trip_state = "other"
		trip["other_us"] = Time.get_ticks_usec()
		trip["other_frames"] = 0
		trip["sim_t0"] = Sim.t
		trip["delta_sum"] = 0.0


func _trip_away(now: int, delta: float) -> void:
	match trip_state:
		"leaving", "arrived":
			if (now - _t0_us) * 1e-6 > wall_max + 600.0:
				_trip_fail("the other scene never arrived")
		"other":
			trip["other_frames"] = int(trip["other_frames"]) + 1
			if int(trip["other_frames"]) > 1:
				trip["delta_sum"] = float(trip["delta_sum"]) + delta
			var wall: float = (now - int(trip["other_us"])) * 1e-6
			if wall >= 2.0 and int(trip["other_frames"]) >= 30:
				_check_other()
				trip_state = "snapping"
				_trip_snap()
		"menu":
			var menu := get_tree().root.find_child("SceneMenu", true, false)
			if menu != null and bool(menu.get("is_open")):
				var code := KEY_NONE
				var quick: Dictionary = menu.get("_quick")
				var rows_: Array = menu.get("_rows")
				for k in quick:
					if String(rows_[int(quick[k])]["name"]) == "getaway":
						code = int(k)
				trip["menu_key"] = OS.get_keycode_string(code)
				trip["menu_paused"] = get_tree().paused
				trip_state = "returning"
				print("[realplay] trip: the scene menu is open (tree paused %s); the getaway's quick key is %s" % [get_tree().paused, trip["menu_key"]])
				_send(code, true)
				_send(code, false)
		"returning":
			if (now - _t0_us) * 1e-6 > wall_max + 900.0:
				_trip_fail("the getaway never came back")


func _check_other() -> void:
	var w: Dictionary = trip["want"]
	var a: Dictionary = trip["at_arrival"]
	_trip_check(a["frozen"] == w["frozen"] and a["shot_mode"] == w["shot_mode"] and not a["paused"], "trip: Sim.frozen / Sim.shot_mode as before the getaway, the tree not paused",
		"frozen %s (want %s), shot_mode %s (want %s), paused %s" % [a["frozen"], w["frozen"], a["shot_mode"], w["shot_mode"], a["paused"]])
	_trip_check(absf(float(a["scale"]) - float(w["scale"])) < 1e-6 and int(a["tps"]) == int(w["tps"]) and int(a["steps"]) == int(w["steps"]),
		"trip: Engine.time_scale, the physics tick rate and max_physics_steps_per_frame as before",
		"time scale %.2f (want %.2f), ticks %d/s (want %d), max steps %d (want %d)" % [a["scale"], w["scale"], a["tps"], w["tps"], a["steps"], w["steps"]])
	_trip_check(int(a["mouse"]) == int(w["mouse"]) and bool(a["fog_same"]), "trip: the mouse mode and Builder.fog_params as before",
		"mouse %d (want %d), fog_params restored %s" % [a["mouse"], w["mouse"], a["fog_same"]])
	var wall: float = (Time.get_ticks_usec() - int(trip["other_us"])) * 1e-6
	var ran: float = Sim.t - float(trip["sim_t0"])
	var ds: float = float(trip["delta_sum"])
	_trip_check(ran > 0.5 and absf(ran - ds) <= 0.05 * ds + 0.1, "trip: Sim.t runs in the other scene",
		"Sim.t %.3f -> %.3f (+%.3f s) over %d frames, %.3f s of frame deltas, %.2f s of wall time; Engine.time_scale now %.2f" % [
			float(trip["sim_t0"]), Sim.t, ran, int(trip["other_frames"]), ds, wall, Engine.time_scale])
	var left: Array = []
	for n in get_tree().root.find_children("*", "", true, false):
		if n == self:
			continue
		var scr = n.get_script()
		var p: String = scr.resource_path if scr != null else ""
		if n.is_in_group("getaway_director") or p.begins_with("res://getaway/") or String(n.name) in ["TitleCard", "GetawayMood"]:
			left.append("%s (%s)" % [n.get_path(), p.get_file()])
	_trip_check(left.is_empty(), "trip: no node of the getaway left (director, stage, title card, prompt layer, mood, modules)",
		"%d left%s" % [left.size(), (": " + str(left.slice(0, 6))) if not left.is_empty() else ""])
	print("[realplay] trip: in scene %s %.2f s, %d frames (main at %s)" % [trip.get("scene", "?"), wall, int(trip["other_frames"]), get_tree().current_scene.name if get_tree().current_scene != null else "-"])


func _trip_check(ok: bool, what: String, numbers: String) -> void:
	trip_checks.append([ok, what, numbers])
	print("[realplay] %s %s: %s" % ["PASS" if ok else "FAIL", what, numbers])


func _trip_snap() -> void:
	await RenderingServer.frame_post_draw
	var p := "%s_trip.png" % shot_path.get_basename()
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(p)
	print("SHOT_SAVED %s %dx%d err=%d (the other scene %s during the trip)" % [p, img.get_width(), img.get_height(), err, trip.get("scene", "?")])
	trip_state = "menu"
	_send(KEY_M, true)
	_send(KEY_M, false)


func _trip_fail(why: String) -> void:
	trip_state = "failed"
	print("[realplay] FAIL trip: %s (state at %s)" % [why, str(trip.keys())])
	print("GETAWAY REALPLAY FAIL")
	get_tree().quit(1)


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
	if trip_state != "":
		check(trip_state == "back" and entry == 2, "trip: left at t %.2f (%s), came back into the getaway in the same run" % [float(trip.get("t", -1.0)), trip.get("shot", "?")],
			"state %s, entry %d, other scene %s, menu key %s" % [trip_state, entry, trip.get("scene", "-"), trip.get("menu_key", "-")])
		for tc in trip_checks:
			check(bool(tc[0]), String(tc[1]) + " (again)", String(tc[2]))
	check(d.card_frames >= 1 and not d.card_up(), "the title card shows and goes", "drawn %d frames, the card's layer gone by the end %s" % [d.card_frames, not d.card_up()])
	var built: Dictionary = d.stage.built
	var once: bool = d.builds == 1
	for k in built:
		once = once and int(built[k]) == 1
	for k in d.setups:
		once = once and int(d.setups[k]) == 1
	check(once and d.setups.size() == d.mods.size(), "each set is built once, each module set up once",
		"%d builds; sets %s; module setups %s" % [d.builds, built, d.setups])
	_check_opening()
	_check_cover_and_keys()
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
		check(absf(float(a.get("veil", -1.0)) - d.VEIL_A) < 0.02 and float(a.get("title", -1.0)) == 0.0,
			"after Backspace the veil fades again (no title)", "veil %.3f, title %.3f in the first frame after the restart" % [float(a.get("veil", -1.0)), float(a.get("title", -1.0))])
	for p in _pauses:
		var ok_p: bool = p.has("t_after") and absf(float(p.get("closed_t", -1.0)) - float(p["open_t"])) < 1e-6 \
			and absf(float(p.get("closed_sim", -1.0)) - float(p["open_sim"])) < 1e-6 \
			and float(p["t_after"]) - float(p["open_t"]) <= float(p.get("dt_after", 0.0)) + 1e-6 \
			and float(p.get("dt_after", 1.0)) <= d.MAX_DT + 1e-6 and int(p.get("paused_frames", 0)) > 5
		var veil_held := absf(float(p.get("closed_veil_shown", -1.0)) - float(p.get("open_veil", -2.0))) < 1e-6
		var during_fade: bool = float(p.get("open_veil", 0.0)) > 0.0
		check(ok_p and (veil_held or not during_fade), "M pauses at t %.2f: the clock and Sim.t stand%s, and go on without a jump" % [float(p.get("open_t", -1.0)), ", the veil holds its fade" if during_fade else ""],
			"open at t %.4f (Sim.t %.4f, veil %.3f), at close t %.4f (Sim.t %.4f, veil %.3f), first frame after t %.4f (+%.4f, its dt %.4f), %d paused frames" % [
				float(p.get("open_t", -1.0)), float(p.get("open_sim", -1.0)), float(p.get("open_veil", -1.0)), float(p.get("closed_t", -1.0)), float(p.get("closed_sim", -1.0)),
				float(p.get("closed_veil_shown", -1.0)), float(p.get("t_after", -1.0)), float(p.get("t_after", 0.0)) - float(p.get("open_t", 0.0)), float(p.get("dt_after", -1.0)), int(p.get("paused_frames", 0))])
	check(_back.is_empty(), "the clock never runs backwards (except by a restart)", "%d steps back %s" % [_back.size(), _back.slice(0, 3)])
	print("[realplay] %d frames logged, %d checks failed" % [rows, _fails])
	print("GETAWAY REALPLAY %s" % ("PASS" if _fails == 0 else "FAIL"))
	if get_tree().paused:
		get_tree().paused = false
	d._halt = true
	await RenderingServer.frame_post_draw
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
	if d != null:
		d._restore_globals()
	get_tree().quit(0 if _fails == 0 else 1)


## the opening (DESIGN.md section 5): the painting stood on the screen behind the title while the
## city built, the cover stayed up until play, play started from it at the start time with the
## veil and the title as in the painting, and they faded as pure functions of t
func _check_opening() -> void:
	var o: Dictionary = d.opening_log
	if o.is_empty():
		check(false, "the opening: the painting stands behind the title while the city builds, and play starts from it", "no opening log (not the phased start)")
		return
	var cov: Image = _cov()
	check(d.cover_img == null and (d.cover_test != null or cov == null), "the opening: the cover's picture is freed once play has started",
		"d.cover_img %s after play (kept for this test as d.cover_test: %s)" % ["null" if d.cover_img == null else "STILL HELD", d.cover_test != null])
	var vs := get_viewport().get_visible_rect().size
	var size_ok: bool = cov != null and cov.get_width() == int(vs.x) and cov.get_height() == int(vs.y)
	var before_city: bool = int(o.get("cover_ms", 1 << 30)) <= int(o.get("city_start_ms", -1))
	var covered: bool = int(o.get("cover_frames", 0)) >= int(d.warmed)
	var first_ok: bool = not _open.is_empty() and absf(float(_open["first_t"]) - float(o.get("play_t", -1.0))) < 1e-6 and bool(_open["cover_dropped"]) \
		and absf(float(_open["first_veil"]) - d.VEIL_A) < 1e-4 and absf(float(_open["first_title"]) - 1.0) < 1e-4
	check(size_ok and before_city and covered and first_ok, "the opening: the painting stands behind the title while the city builds, and play starts from it",
		"painting after %d ms (hall + EARLY modules %s), cover %s, city + other modules %d..%d ms behind it, %d of %d warm frames under the cover, play at %d ms; first live frame t %.4f (start %.4f), veil %.3f, title %.3f, cover gone %s" % [
			int(o.get("cover_ms", -1)), d._mod_ids(true), ("%dx%d" % [cov.get_width(), cov.get_height()]) if cov != null else "none",
			int(o.get("city_start_ms", -1)), int(o.get("city_end_ms", -1)), int(o.get("cover_frames", 0)), int(d.warmed), int(o.get("play_ms", -1)),
			float(_open.get("first_t", -1.0)), float(o.get("play_t", -1.0)), float(_open.get("first_veil", -1.0)), float(_open.get("first_title", -1.0)), _open.get("cover_dropped", false)])
	var fl: Array = _open.get("fade", [])
	var at := func(tt: float) -> String:
		for f in fl:
			if float(f[0]) >= tt - 1e-6:
				return "t %.3f veil %.3f title %.3f" % [f[0], f[1], f[2]]
		return "-"
	var last_v := 1.0
	var last_t := 1.0
	for f in fl:
		if float(f[0]) >= d.TITLE_FADE:
			last_v = float(f[1])
			last_t = float(f[2])
			break
	check(not fl.is_empty() and float(_open.get("fade_err", 1.0)) < 1e-4 and int(_open.get("rise", 1)) == 0 and last_v == 0.0 and last_t == 0.0,
		"the opening: the veil fades over %.1f s and the title over %.1f s, pure functions of t" % [d.VEIL_FADE, d.TITLE_FADE],
		"%d frames, largest error against f(t) %.6f, %d rises; %s | %s | %s | %s" % [fl.size(), float(_open.get("fade_err", -1.0)), int(_open.get("rise", -1)),
			at.call(0.0), at.call(0.4), at.call(0.8), at.call(d.TITLE_FADE)])


## play starts from the painting: the first live frame is the cover, pixel for pixel (a module
## that draws at the start time but is set up only after the city would make a pop here), and
## the keys pressed in the opening (--gw-open-keys) left the scene and the menu alone
func _check_cover_and_keys() -> void:
	var dd := image_diff(_cov(), _first_img)
	check(not dd.is_empty() and float(dd["mean"]) < COVER_MEAN and float(dd["share"]) < COVER_SHARE,
		"the opening: the first live frame is the cover (no pop when it drops)",
		("mean %.3f (under %.1f), largest %d of 255, %.3f %% of the pixels differ by more than 8 (under %.1f %%), every 2nd pixel; EARLY modules %s" % [
			float(dd["mean"]), COVER_MEAN, int(dd["max"]), 100.0 * float(dd["share"]), 100.0 * COVER_SHARE, d._mod_ids(true)]) if not dd.is_empty()
			else "no picture to compare (cover %s, first live frame %s)" % [_cov() != null, _first_img != null])
	if open_keys.is_empty():
		return
	var ok := true
	var info: Array = []
	for k in open_keys:
		var a: Dictionary = k.get("after", {})
		var good: bool = bool(k["sent"]) and not a.is_empty() and not bool(a["open"]) and not bool(a["switching"]) and String(a["scene"]) == "getaway" and not bool(a["paused"])
		ok = ok and good
		info.append("%s in %s: %s" % [k["name"], k.get("sent_phase", "never sent (phase %s not seen)" % k["phase"]), str(a)])
	var eaten: Array = d.opening_keys
	ok = ok and eaten.size() == open_keys.size() and _menu_state()["open"] == false and Sim.scene == "getaway" and _menu_reads()
	check(ok, "the opening holds the scene keys: no scene switch, no menu while it waits (play starts, the getaway stays)",
		"%s; the director held off %s; the menu reads input again %s" % ["; ".join(info), str(eaten), _menu_reads()])


func _menu_reads() -> bool:
	var main = d.get_parent()
	var menu = main.get("menu") if main != null else null
	return menu != null and (menu as Node).is_processing_input()


const COVER_MEAN := 1.0     ## the cover check: mean difference (of 255) at most
const COVER_SHARE := 0.01   ## the cover check: share of pixels that differ by more than 8 at most


static func _fmt(v) -> String:
	if v == null:
		return "-"
	return "%.3f" % float(v)
