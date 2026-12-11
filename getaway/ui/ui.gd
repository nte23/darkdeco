extends Node
## The getaway's ui module (director id "ui"; getaway/DESIGN.md section 11): the game's own
## prompt line ("F · Motor starten") at the moment the figure would act, and its keys.
## Nothing else goes on screen.
##
## The list is timeline QTES [id, kind, key, t_open, t_close, hold_seconds, label]:
##   gate  t_open = t_close. The line fades in over GATE_IN s before t_open and stays while the
##         director holds the clock there (state "pending"). A fresh press of its key while the
##         line is up -> director.q[id] = {state "hit", grade 1, t}.
##   tap   a window [t_open, t_close). A fresh press of its key inside it -> "hit"; still pending
##         when it closes -> "miss". Never changes the timing.
## Input: physical key codes, pressed and not echo (a key already down gives no new press, so it
## does not count), wrong keys do nothing, nothing is ever consumed (Esc, the digits, M, the
## menu all keep working; while the menu pauses the tree no input reaches this node).
##
## What shows is a pure function of (c.t, director.q) so stills and sheets show it: in a still a
## time inside a window (a gate: the GATE_IN s before its time and the time itself) shows the
## line waiting, whatever --gw-q says. On the key the line brightens for FLASH s and is gone; on
## a miss it fades over MISS_FADE s. After the hand-over nothing shows (the speeder's HUD).
## While a gate holds the clock the text breathes very slightly with c.idle (BREATHE; 0 in a
## still, so stills are unchanged). EARLY (director, section 5): setup needs no city, so the ui is
## set up before the opening's painting.
## Game args: --gw-prompts=0 hides every line; --gw-prompt-bar=1 is variant B (a hairline under
## the text that runs out while a tap's window closes).

const Prompt = preload("res://getaway/ui/prompt.gd")
const EARLY := true      ## the director sets this module up before the city (it needs none)

const GATE_IN := 0.3     ## a gate's line fades in over this before its time
const TAP_IN := 0.12     ## a tap's line fades in over this before its window opens
const FLASH := 0.08      ## on the key: the line goes at once (bright, fading out over this; 2 frames at 25 fps, 5 at 60)
const MISS_FADE := 0.25  ## on a miss: fades over this after the window closed
const BREATHE := 0.45    ## a waiting gate: the text's warmth swings this far toward HOT (pure in c.idle)
const BREATHE_S := 1.8   ## ... over this period

var d                    ## the director
var line                 ## getaway/ui/prompt.gd
var qtes: Array = []     ## [{id, kind, code, t0, t1, label}]
var enabled := true
var bar_on := false
var _released := false


func setup(p_d) -> void:
	d = p_d
	process_priority = -101   # before the director (-100): a window that closes this frame is a miss before it can be resolved elsewhere
	enabled = String(d.opts.get("gw-prompts", "1")) != "0"
	bar_on = String(d.opts.get("gw-prompt-bar", "0")) == "1"
	for qe in d.timeline.get("QTES", []):
		var e := {
			"id": String(qe[0]),
			"kind": String(qe[1]),
			"code": int(OS.find_keycode_from_string(String(qe[2]))),
			"t0": float(qe[3]),
			"t1": maxf(float(qe[4]), float(qe[3])),
			"label": String(qe[6]),
		}
		if e["code"] == KEY_NONE:
			print("[getaway] ui: %s has an unknown key \"%s\"" % [e["id"], qe[2]])
		qtes.append(e)
	line = Prompt.new()
	add_child(line)
	print("[getaway] ui: %d prompts, %s%s" % [qtes.size(), "on" if enabled else "off (--gw-prompts=0)", ", variant B (hairline)" if bar_on else ""])


func update(c) -> void:
	if line == null:
		return
	if not enabled or _released or c.free_flight:
		line.hide_line()
		return
	if not c.still:
		_close_windows(c.t)
	var best := [0.0, 0.0, -1.0, ""]
	for e in qtes:
		var r := _look(e, c.t, c.q.get(e["id"], {}), c.still, c.idle)
		if r[0] > best[0]:
			best = [r[0], r[1], r[2], e["label"]]
	line.show_line(String(best[3]), float(best[0]), float(best[1]), float(best[2]))


func release(_d) -> void:
	_released = true
	if line != null:
		line.hide_line()


## [alpha, flash, bar] of one prompt at screen time t; e: the entry, r: its director.q record
func _look(e: Dictionary, t: float, r: Dictionary, still: bool, idle := 0.0) -> Array:
	var t0: float = e["t0"]
	var t1: float = e["t1"]
	var gate: bool = e["kind"] == "gate"
	var lead := GATE_IN if gate else TAP_IN
	var bar := -1.0
	if bar_on and not gate:
		bar = clampf((t1 - t) / maxf(t1 - t0, 1e-6), 0.0, 1.0)
	var waiting := clampf((t - (t0 - lead)) / lead, 0.0, 1.0)
	var in_window := t >= t0 - lead and (t <= t1 + 1e-4 if gate else t < t1)
	var state := String(r.get("state", "pending"))
	if still and in_window:
		return [waiting, 0.0, bar]
	match state:
		"pending":
			if gate and t >= t0 - lead:
				# the clock holds here: breathe with c.idle (0 until the hold begins)
				var br := 0.0
				if t >= t0 - 1e-4:
					br = BREATHE * (0.5 - 0.5 * cos(idle * TAU / BREATHE_S))
				return [waiting, br, -1.0]
			if in_window:
				return [waiting, 0.0, bar]
		"hit":
			var th := float(r.get("t", t0))
			if t >= th and t < th + FLASH:
				var u := (t - th) / FLASH
				return [1.0 - u, 1.0, -1.0]
		"miss":
			if not gate and t >= t1 and t < t1 + MISS_FADE:
				return [1.0 - (t - t1) / MISS_FADE, 0.0, 0.0 if bar_on else -1.0]
	return [0.0, 0.0, -1.0]


## live: a tap still pending when its window closes is a miss
func _close_windows(t: float) -> void:
	for e in qtes:
		if e["kind"] != "tap" or t < float(e["t1"]):
			continue
		var r: Dictionary = d.q.get(e["id"], {})
		if String(r.get("state", "")) == "pending":
			d.q[e["id"]] = {"state": "miss", "grade": 0.0, "t": float(e["t1"])}


func _process(delta: float) -> void:
	# runs just before the director's frame: if this frame's step closes a window, the tap is a
	# miss now (the director's own fallback would otherwise resolve it first)
	if d == null or d.still or _released or not enabled or d.live_step > 0.0 or d.opening != "":
		return   # a fixed-step run closes the windows in update(c) (the process delta is scaled there)
	_close_windows(float(d.t) + delta)


func _input(event: InputEvent) -> void:
	if d == null or d.still or _released or not enabled or d.opening != "":
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var code := int(k.physical_keycode)
	var t := float(d.t)
	for e in qtes:
		if int(e["code"]) != code:
			continue
		if String((d.q.get(e["id"], {}) as Dictionary).get("state", "")) != "pending":
			continue
		var t0: float = e["t0"]
		var ok := false
		if e["kind"] == "gate":
			ok = t >= t0 - GATE_IN   # the line is up (and stays up while the clock holds)
		else:
			ok = t >= t0 - TAP_IN and t < float(e["t1"])
		if ok:
			d.q[e["id"]] = {"state": "hit", "grade": 1.0, "t": t}
			print("[getaway] ui: %s hit at t %.2f" % [e["id"], t])
			return
