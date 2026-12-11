extends "res://tower/fly_cam.gd"
## Fly camera of scene "lineup": the tower scene's fly camera (openworld/fly_cam.gd keys and HUD,
## the style lens, no fog; F previews the city haze), plus
##   N / P   step to the next / previous building: a straight view of its front, the whole
##           building in the frame
##   H       the whole row (the start pose)
## and one caption line at the bottom (the speeder HUD's prompt line: speeder/hud.gd) naming the
## building in front of the camera (the one whose stretch of the row the camera is over), also
## while flying freely. N / P are free in the fly camera; nothing else in this scene uses them.
## Game args: --lineup-at=<name or 1-based number> starts in front of that building (for shots);
## --pose=x,y,z,yaw[,pitch] as in every fly camera.

const NEXT_KEY := KEY_N
const PREV_KEY := KEY_P
const MARGIN := 1.12      ## the row / a broad building fills about 1 / MARGIN of the frame width
const V_GROUND := 800.0   ## frame row (px of 941) of the ground line in a stepped view
const V_TOP := 40.0       ## frame row of a tall building's top
const INK := Color("#f6c27a")   ## = speeder/hud.gd AMBER

var entries: Array = []
var at := -1              ## the building last stepped to, -1 = the whole row
var _caption: Label
var _shown := ""


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	var row := get_tree().get_first_node_in_group("lineup_row") if is_inside_tree() else null
	if row != null and row.has_meta("entries"):
		entries = row.get_meta("entries")
	_make_caption()
	if opts.has("pose"):
		_update_caption()
		return
	var want := String(opts.get("lineup-at", ""))
	var i := -1
	if want != "":
		i = int(want) - 1 if want.is_valid_int() else _index_of(want)
	go_to(i)


func _index_of(n: String) -> int:
	for i in entries.size():
		if String(entries[i]["name"]) == n:
			return i
	return -1


func _unhandled_input(event: InputEvent) -> void:
	if camera != null and not Sim.shot_mode and active and event is InputEventKey and event.pressed \
			and not event.echo:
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
	var cur := in_front()
	if cur < 0:
		cur = at
	if cur < 0:
		go_to(0 if dir > 0 else entries.size() - 1)
	else:
		go_to(posmod(cur + dir, entries.size()))


## H: the whole row.
func home() -> void:
	go_to(-1)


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
	var x1 := float(entries[-1]["x1"]) if i < 0 else float(entries[i]["x1"])
	var z1 := -INF
	var y1 := -INF
	for e in (entries if i < 0 else [entries[i]]):
		z1 = maxf(z1, float(e["z1"]))
		y1 = maxf(y1, float(e["y1"]))
	var gy := Plan.ground_y()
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
	if entries.is_empty():
		t = "no buildings built"
	elif at < 0 and _near_home():
		t = "ALL %d BUILDINGS IN A ROW   ·   N next   ·   P previous" % entries.size()
	else:
		var i := in_front()
		if i < 0:
			i = at
		if i >= 0:
			var e: Dictionary = entries[i]
			t = "%d / %d   %s" % [i + 1, entries.size(), String(e["caption"])]
			if String(e["what"]) != "":
				t += "   ·   " + String(e["what"])
	if t != _shown:
		_shown = t
		_caption.text = t


## Still at (or close to) the whole-row pose.
func _near_home() -> bool:
	return absf(yaw) < 0.05 and pos.distance_to(_pose_for(-1)) < 30.0


## The caption: one line, centre bottom, as the speeder HUD's prompt (speeder/hud.gd).
func _make_caption() -> void:
	var layer := CanvasLayer.new()
	layer.name = "LineupCaption"
	layer.layer = 105
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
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
