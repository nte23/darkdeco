extends "res://tower/fly_cam.gd"
## Fly camera of scene "lineup": the tower scene's fly camera (openworld/fly_cam.gd keys and HUD,
## the style lens, no fog; F previews the city haze), plus
##   N / P   next / previous. The studies are framed from street level.
##   B       four studies from the promenade up (the start pose)
##   H       load and frame the whole collection
##   Z / X   entrance or crown of the current study
## and one caption line at the bottom (the speeder HUD's prompt line: speeder/hud.gd) naming the
## building in front of the camera (the one whose stretch of the row the camera is over), also
## while flying freely. N / P are free in the fly camera; nothing else in this scene uses them.
## Game args: --lineup-at=<name or 1-based number> starts in front of that building (for shots);
## --pose=x,y,z,yaw[,pitch] as in every fly camera.

const Row = preload("res://lineup/regions/row.gd")
const LinePlan = preload("res://lineup/plan.gd")
const NEXT_KEY := KEY_N
const PREV_KEY := KEY_P
const MARGIN := 1.12      ## the row / a broad building fills about 1 / MARGIN of the frame width
const V_GROUND := 800.0   ## frame row (px of 941) of the ground line in a stepped view
const V_TOP := 40.0       ## frame row of a tall building's top
const INK := Color("#f6c27a")   ## = speeder/hud.gd AMBER

var _row: Node3D
var _studies := false
var _loading := false
var entries: Array = []
var at := -1              ## the building last stepped to, -1 = the whole row
var _caption: Label
var _shown := ""


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	_row = get_tree().get_first_node_in_group("lineup_row") if is_inside_tree() else null
	if _row != null and _row.has_meta("entries"):
		entries = _row.get_meta("entries")
		_studies = _row.get_meta("studies_only", false)
	_make_caption()
	if opts.has("pose"):
		_update_caption()
		return
	var want := String(opts.get("lineup-at", ""))
	var i := -1
	if want != "":
		i = int(want) - 1 if want.is_valid_int() else _index_of(want)
	go_to(i)


func _refresh_hud() -> void:
	if hud == null or not hud.visible:
		return
	var views := "B   Vier Entwürfe     H   Gesamtreihe"
	if opts.has("desktop"):
		views = "B   Übersicht     Z / X   Eingang / Dach"
	hud.show_hint("N / P   Weiter / Zurück     " + views + "\nWASD   Flug     E / Q   Höhe     Mausrad   Tempo     F3   Anzeigen")


func _index_of(n: String) -> int:
	for i in entries.size():
		if String(entries[i]["name"]) == n:
			return i
	return -1


func _unhandled_input(event: InputEvent) -> void:
	if camera != null and not Sim.shot_mode and active and event is InputEventKey and event.pressed \
			and not event.echo:
		if _loading:
			return
		if event.physical_keycode == KEY_B and _has_set():
			_show_collection(true)
			return
		if event.physical_keycode in [KEY_Z, KEY_X]:
			var i := in_front() if at >= 0 else 0
			if i >= 0 and i < entries.size() and entries[i]["name"] in LinePlan.STUDIES:
				detail(i, event.physical_keycode == KEY_X)
				return
		if event.physical_keycode == NEXT_KEY:
			step(1)
			return
		if event.physical_keycode == PREV_KEY:
			step(-1)
			return
	super._unhandled_input(event)


func _process(delta: float) -> void:
	super._process(delta)
	_update_caption()


## One building on (+1) or back (-1), from the one in front of the camera; wraps round the row.
func step(dir: int) -> void:
	if entries.is_empty():
		return
	var count := LinePlan.STUDIES.size() if _studies else entries.size()
	if at < 0 and _near_home():
		go_to(0 if dir > 0 else count - 1)
		return
	var cur := in_front()
	go_to(posmod(cur + dir, count))


func _has_set() -> bool:
	if entries.size() < LinePlan.STUDIES.size():
		return false
	for i in LinePlan.STUDIES.size():
		if entries[i]["name"] != LinePlan.STUDIES[i]:
			return false
	return true


func home() -> void:
	if _loading or _row == null:
		return
	if opts.has("desktop"):
		_show_collection(true)
		return
	if _row.get_meta("studies_only", false):
		_loading = true
		# The older buildings take much longer than the four studies. Return
		# to the game between them so progress is visible and M still works.
		for item in LinePlan.entries().slice(LinePlan.STUDIES.size()):
			_update_caption()
			await get_tree().process_frame
			if not is_inside_tree() or not is_instance_valid(_row):
				return
			Row.install(_row, PackedStringArray([item["name"]]))
			entries = _row.get_meta("entries")
		_row.set_meta("studies_only", false)
		_loading = false
	_show_collection(false)


func _show_collection(only_studies: bool) -> void:
	_studies = only_studies
	for node in _row.get_children():
		node.visible = not only_studies or String(node.name) in LinePlan.STUDIES
	go_to(-1)


## A repeatable closer look without losing the free camera or selection.
func detail(i: int, roof: bool) -> void:
	go_to(i)
	var e: Dictionary = entries[i]
	var x := (float(e.x0) + float(e.x1)) * 0.5
	var mast: bool = e.name == "mercury"
	var h := float(e.y1) - (76 if mast else 31) if roof else Plan.layer_y(3) + (25 if mast else 18)
	var dist := (205.0 if mast else 123.0) if roof else (84.0 if mast else 64.0)
	yaw = deg_to_rad(38 if roof else 16)
	pos = Vector3(x, h, 5 if roof else 33) + Basis(Vector3.UP, yaw) * Vector3(
		(Builder.U0 - Builder.W * 0.5) * dist / Builder.F, (Builder.H * 0.5 - Builder.V0) * dist / Builder.F, dist)
	_apply()
	_update_caption()


## A straight view of building i's front (i = -1: the whole row), level, lens not shifted.
func go_to(i: int) -> void:
	if entries.is_empty():
		super.home()
		return
	at = clampi(i, -1, entries.size() - 1)
	pos = _pose_for(at)
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	if not style:
		set_style(true)
	_apply()
	_update_caption()


## The camera position for go_to(i): level, looking north, the building (or the row) centred.
## The style lens (Builder: focal length F px, principal point U0, V0 in a W x H frame) is off
## centre: at distance dist the frame spans W / F * dist in width and H / F * dist in height.
func _pose_for(i: int) -> Vector3:
	var x0 := float(entries[0]["x0"]) if i < 0 else float(entries[i]["x0"])
	var framed: Array = entries.slice(0, LinePlan.STUDIES.size()) if _studies else entries
	var x1 := float(framed[-1]["x1"]) if i < 0 else float(entries[i]["x1"])
	var z1 := -INF
	var y1 := -INF
	for e in (framed if i < 0 else [entries[i]]):
		z1 = maxf(z1, float(e["z1"]))
		y1 = maxf(y1, float(e["y1"]))
	var gy := Plan.ground_y()
	if _studies or (i >= 0 and entries[i]["name"] in LinePlan.STUDIES):
		gy = Plan.layer_y(3) - 5.0
	# the ground line at frame row V_GROUND (the caption sits below it), the top at V_TOP or lower
	var dist := maxf((y1 - gy) * Builder.F / (V_GROUND - V_TOP), (x1 - x0) * MARGIN * Builder.F / Builder.W)
	return Vector3((x0 + x1) * 0.5 - (Builder.W * 0.5 - Builder.U0) / Builder.F * dist,
		gy + (V_GROUND - Builder.V0) / Builder.F * dist, z1 + dist)


## The building whose stretch of the row (half the gap either side) the middle of the frame is
## over, -1 outside the row.
func in_front() -> int:
	if entries.is_empty() or camera == null:
		return -1
	# the frame's centre column at the row's front: the style lens is off centre (U0 < W / 2)
	var cp := camera.global_position
	var dist := maxf(cp.z - float(entries[0]["z1"]), 1.0)
	var vx := cp.x - sin(yaw) * dist
	if style:
		vx += (Builder.W * 0.5 - Builder.U0) / Builder.F * dist
	for i in entries.size():
		var e: Dictionary = entries[i]
		var lo := float(e["x0"]) - (float(e["x0"]) - float(entries[i - 1]["x1"])) * 0.5 if i > 0 else -INF
		var hi := float(e["x1"]) + (float(entries[i + 1]["x0"]) - float(e["x1"])) * 0.5 if i < entries.size() - 1 else INF
		if vx >= lo and vx < hi:
			return i
	return -1


func _update_caption() -> void:
	if _caption == null:
		return
	var t := ""
	if _loading:
		t = "Gesamtreihe wird aufgebaut   ·   %d Gebäude" % entries.size()
	elif entries.is_empty():
		t = "Keine Gebäude ausgewählt"
	elif at < 0 and _near_home():
		t = "Drei Wohnhäuser und ein Funkhaus     ·     N   Ersten Entwurf ansehen" if _studies else "ALLE %d GEBÄUDE     ·     N / P   Auswahl" % entries.size()
	else:
		var i := in_front()
		if i < 0:
			i = at
		if i >= 0:
			var e: Dictionary = entries[i]
			var count := LinePlan.STUDIES.size() if _studies and i < LinePlan.STUDIES.size() else entries.size()
			t = "%d / %d   %s" % [i + 1, count, String(e["caption"])]
			if String(e["what"]) != "":
				t += "   ·   " + String(e["what"])
			if e["name"] in LinePlan.STUDIES:
				t += "     ·     Z   Eingang     X   Dach"
	if t != _shown:
		_shown = t
		_caption.text = t


## Still at (or close to) the whole-row pose.
func _near_home() -> bool:
	return absf(yaw) < 0.05 and pos.distance_to(_pose_for(-1)) < 30.0


## The caption: one line, centre bottom, as the speeder HUD's prompt (speeder/hud.gd).
func _make_caption() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.025, 0.04, 0.05, 0.88)
	box.content_margin_left = 15
	box.content_margin_right = 15
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	box.border_width_left = 2
	box.border_color = Color("#526b72")
	p.add_theme_stylebox_override("panel", box)
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = 0.0
	p.offset_right = 0.0
	p.offset_top = -40.0
	p.offset_bottom = -40.0
	root.add_child(p)
	_caption = Label.new()
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "Arial", "DejaVu Sans", "sans-serif"])
	_caption.add_theme_font_override("font", font)
	_caption.add_theme_font_size_override("font_size", 18)
	_caption.add_theme_color_override("font_color", INK)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(_caption)
