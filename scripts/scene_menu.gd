extends CanvasLayer
## The scene overview menu. On top the main scenes, one row each, in main.gd SCENE_KEYS order
## (Lantern Quarter, lineup of buildings, getaway, THE CITY and test pier), each with its digit;
## a scene of SCENE_KEYS that is not registered in SCENES is left out. Below them one row MORE
## that unfolds every other scene of SCENES, grouped (main.gd SCENE_GROUPS, SCENE_INFO), with its
## title (the config's TITLE), a one-line description and a quick letter. MORE is folded when the
## menu opens, unless the current scene is one of its rows. Created by main.gd in every scene;
## closed it draws nothing.
##
## M opens and closes it (free in every scene and camera rig; Tab is the fly camera's mouse
## toggle). While it is open: Esc closes it (instead of quitting), W / S or the arrows move the
## selection (over the rows that show: folded rows are skipped), Enter or Space switches to the
## selected scene (on MORE: folds / unfolds), a click on a row does the same, hovering selects.
## Quick keys, shown at the row: the digit (the same key that switches without the menu) or a
## letter; a letter of a folded row does nothing. Choosing the current scene only closes the menu.
##
## The pause: opening pauses the scene tree (get_tree().paused) and this layer runs with
## PROCESS_MODE_ALWAYS, so nothing underneath reacts: the walker, the camera rigs, the fly camera,
## main.gd's digit and Esc keys, the clock (Sim.t). The mouse is made visible (the fly camera
## captures it) and the previous mouse mode is put back on close. Every key event is consumed while
## it is open. In shot mode (--shot) the menu is drawn but the tree is not paused.
##
## Game args: --menu (start with the menu open, for a shot), --menu-selftest (drives the menu with
## synthetic input events a few frames after start and prints one PASS / FAIL line per step; the
## last step really switches scene and is checked after the reload).

const Sim = preload("res://scripts/sim.gd")

const OPEN_KEY := KEY_M
const LETTERS := "ABCDEFGHIJKLNOPQRTUVXYZ"   ## quick keys after the digits (no M, S, W: menu keys)
const PANEL_W := 620.0
const LIST_MAX_H := 700.0   ## the list scrolls beyond this (canvas px; the canvas is 1672 x 941)
const TOP_TITLES := {"openworld": "THE CITY"}   ## top rows: this title, else the config's TITLE in capitals

# palette (.agents/skills/darkdeco-style): near-black teal, haze teal, cool grey-teal text, amber
const C_DIM := Color(0.012, 0.02, 0.026, 0.66)
const C_PANEL := Color("#0b1116f2")
const C_FRAME := Color("#3c5764")
const C_FRAME_IN := Color("#22333a")
const C_TEXT := Color("#b9c7c9")
const C_SUB := Color("#6f8b93")
const C_FAINT := Color("#4f5c64")
const C_AMBER := Color("#f2a04e")
const C_AMBER_SUB := Color("#c58557")
const C_SEL_BG := Color(0.95, 0.63, 0.31, 0.075)
const FONT_NAMES := ["Bahnschrift", "Century Gothic", "Futura", "Gill Sans MT", "Gill Sans"]   ## system fonts, else Godot's default

static var _pending_target := ""   ## selftest: the scene the last step switched to (checked after the reload)
static var _selftest_done := false

var is_open := false
var _main: Node
var _opts: Dictionary = {}
var _built := false
var _rows: Array = []        ## [{name, row, title, desc, cap, cap_label, now, more, toggle}]
var _quick := {}             ## physical keycode -> row index
var _sel := 0
var _more_open := false      ## MORE unfolded
var _more_nodes: Array = []  ## the group headings under MORE (shown only while unfolded)
var _list: VBoxContainer
var _saved_mouse := Input.MOUSE_MODE_VISIBLE
var _paused_by_us := false
var _scroll: ScrollContainer
var _font: Font
var _font_wide: Font


func _init() -> void:
	name = "SceneMenu"
	layer = 108   # above the fly camera HUD (105), below the scene-switch fade (110)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func setup(main: Node, opts: Dictionary) -> void:
	_main = main
	_opts = opts
	if opts.has("menu"):
		open()
	if _pending_target != "":
		var ok := Sim.scene == _pending_target
		print("[menu-test] %s Enter switched the scene (Sim.scene after the reload: %s, wanted %s)" % [
			"PASS" if ok else "FAIL", Sim.scene, _pending_target])
		_pending_target = ""
		var was_open := is_open
		open()
		var r := _row_of(Sim.scene)
		var unf := _more_open and r >= 0 and bool(_rows[r]["more"]) and (_rows[r]["row"] as Control).visible and _sel == r
		print("[menu-test] %s in %s (a MORE scene) the menu opens unfolded with %s selected" % [
			"PASS" if unf else "FAIL", Sim.scene, Sim.scene])
		if not was_open:
			close()
	if opts.has("menu-selftest") and not _selftest_done:
		_selftest_done = true
		_run_selftest.call_deferred()


# =====================================================================================
# open / close / choose
# =====================================================================================

func open() -> void:
	if is_open:
		return
	if not _built:
		_build()
	is_open = true
	visible = true
	var cur := _current_index()
	_set_more(cur >= 0 and bool(_rows[cur]["more"]))
	_select(maxi(cur, 0), false)
	_saved_mouse = Input.mouse_mode
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_paused_by_us = not get_tree().paused
		get_tree().paused = true


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	if _paused_by_us:
		get_tree().paused = false
		_paused_by_us = false
	if not Sim.shot_mode:
		Input.mouse_mode = _saved_mouse


## Row i chosen (Enter, Space, click, quick key): switch to its scene; the MORE row folds / unfolds.
func choose(i: int) -> void:
	if i < 0 or i >= _rows.size():
		return
	if bool(_rows[i]["toggle"]):
		_set_more(not _more_open)
		_select(i)
		return
	var to: String = _rows[i]["name"]
	close()
	if to != Sim.scene and _main != null:
		_main.switch_scene(to)


func _switching() -> bool:
	return _main != null and bool(_main.get("_switching"))


# =====================================================================================
# input (this layer always processes; while open it eats every key)
# =====================================================================================

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not is_open:
		if key != null and key.pressed and not key.echo and key.physical_keycode == OPEN_KEY and not _switching():
			open()
			get_viewport().set_input_as_handled()
		return
	if key == null:
		return   # mouse events go on to the rows (GUI); nothing else listens while paused
	get_viewport().set_input_as_handled()
	if not key.pressed:
		return
	var k := key.physical_keycode
	match k:
		KEY_UP, KEY_W:
			_step(-1)
			return
		KEY_DOWN, KEY_S:
			_step(1)
			return
	if key.echo:
		return
	match k:
		OPEN_KEY, KEY_ESCAPE:
			close()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			choose(_sel)
		_:
			if _quick.has(k) and _shown(int(_quick[k])):
				choose(int(_quick[k]))


func _select(i: int, scroll := true) -> void:
	if _rows.is_empty():
		return
	_sel = posmod(i, _rows.size())
	for j in _rows.size():
		_style_row(j)
	if scroll and _scroll != null:
		_scroll.ensure_control_visible(_rows[_sel]["row"])


## Move the selection to the next shown row in direction dir (+1 down, -1 up), wrapping round.
func _step(dir: int) -> void:
	for k in range(1, _rows.size() + 1):
		var j := posmod(_sel + dir * k, _rows.size())
		if _shown(j):
			_select(j)
			return


## Row i shows: a top row or MORE, or a row under MORE while it is unfolded.
func _shown(i: int) -> bool:
	return i >= 0 and i < _rows.size() and (_more_open or not bool(_rows[i]["more"]))


## The current scene's row, -1 if it has none.
func _current_index() -> int:
	for i in _rows.size():
		if _rows[i]["name"] == Sim.scene and not bool(_rows[i]["toggle"]):
			return i
	return -1


## Fold (false) or unfold (true) the rows under MORE.
func _set_more(on: bool) -> void:
	_more_open = on
	for n in _more_nodes:
		(n as Control).visible = on
	for r in _rows:
		if bool(r["more"]):
			(r["row"] as Control).visible = on
		if bool(r["toggle"]):
			(r["cap_label"] as Label).text = "-" if on else "+"
			(r["desc"] as Label).text = "Fold the list" if on else "Every other scene, grouped"
			(r["desc"] as Label).visible = true
	if not _shown(_sel):
		_sel = _toggle_index()
	_fit_list()


func _toggle_index() -> int:
	for i in _rows.size():
		if bool(_rows[i]["toggle"]):
			return i
	return 0


## The list's height: its content, up to LIST_MAX_H (then it scrolls).
func _fit_list() -> void:
	if _scroll == null or _list == null:
		return
	_scroll.custom_minimum_size = Vector2(0, minf(_list.get_combined_minimum_size().y, LIST_MAX_H))


# =====================================================================================
# content: SCENES + SCENE_INFO / SCENE_GROUPS of main.gd
# =====================================================================================

## The top rows: the scenes of SCENE_KEYS that SCENES registers, in SCENE_KEYS order.
func _top() -> Array:
	var scenes: Dictionary = _main.scenes
	var out: Array = []
	for n in _main.scene_keys:
		if scenes.has(n) and not out.has(n):
			out.append(n)
	return out


## The rows under MORE, [[heading, [scene names]], ...]: the groups in SCENE_GROUPS order, each in
## SCENE_INFO order, then every scene of SCENES that SCENE_INFO does not list, under "Other";
## the top rows (skip) left out.
func _groups(skip: Array) -> Array:
	var scenes: Dictionary = _main.scenes
	var info: Dictionary = _main.SCENE_INFO
	var out: Array = []
	for g in _main.SCENE_GROUPS:
		var names: Array = []
		for n in info:
			if scenes.has(n) and not skip.has(n) and String(info[n][0]) == String(g[0]):
				names.append(n)
		if not names.is_empty():
			out.append([String(g[1]), names])
	var rest: Array = []
	for n in scenes:
		var placed := skip.has(n)
		for grp in out:
			if (grp[1] as Array).has(n):
				placed = true
		if not placed:
			rest.append(n)
	if not rest.is_empty():
		out.append(["Other", rest])
	return out


## The config's TITLE, read from the file text (no load: a broken WIP scene must not cost the others).
static func _title_of(path: String, fallback: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return fallback
	var re := RegEx.create_from_string("(?m)^const\\s+TITLE\\s*:?=\\s*\"([^\"]*)\"")
	var m := re.search(f.get_as_text())
	return m.get_string(1) if m != null else fallback


# =====================================================================================
# building the overlay (once, on first open)
# =====================================================================================

func _build() -> void:
	_built = true
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(FONT_NAMES)
	_font = sf
	var wide := FontVariation.new()
	wide.base_font = sf
	wide.spacing_glyph = 4
	_font_wide = wide

	var dim := ColorRect.new()
	dim.color = C_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	# a double frame: the outer line in haze teal, a fainter inner line, deco proportions
	var outer := PanelContainer.new()
	outer.custom_minimum_size = Vector2(PANEL_W, 0)
	outer.mouse_filter = Control.MOUSE_FILTER_STOP
	outer.add_theme_stylebox_override("panel", _box(C_PANEL, C_FRAME, 1, 5))
	center.add_child(outer)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0), C_FRAME_IN, 1, 0, Vector4(36, 30, 36, 26)))
	outer.add_child(inner)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	inner.add_child(col)

	# title block
	var kicker := _label("DARK  DECO", 12, C_SUB, true)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(kicker)
	var desktop := _opts.has("desktop")
	var title := _label("SZENEN" if desktop else "SCENES", 34, C_AMBER, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	col.add_child(_gap(10))
	col.add_child(_rule(C_FRAME))
	col.add_child(_gap(3))
	col.add_child(_rule(C_FRAME_IN))
	col.add_child(_gap(10))

	# the list
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	col.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	_scroll.add_child(list)
	_list = list

	var scenes: Dictionary = _main.scenes
	var info: Dictionary = _main.DESKTOP if _opts.has("desktop") else _main.SCENE_INFO
	var keys: Array = _main.scene_keys
	var desc_of := func(n: String) -> String:
		return String(info[n][1]) if info.has(n) and (info[n] as Array).size() > 1 else ""
	# the top rows, each with its digit
	var top := _top()
	for n in top:
		var ki := keys.find(n)
		var row_title: String = TOP_TITLES.get(n, _title_of(String(scenes[n]), String(n)).to_upper())
		if _opts.has("desktop"):
			row_title = info[n][0]
		_add_row(list, String(n), row_title, desc_of.call(n), str(ki + 1) if ki < 9 else "")
		if ki < 9:
			_quick[KEY_1 + ki] = _rows.size() - 1
	# MORE, then everything else (folded)
	var groups := _groups(top)
	if not groups.is_empty():
		list.add_child(_gap(6))
		_add_row(list, "", "MORE", "", "+", false, true)
	var letter := 0
	for grp in groups:
		var hd := _heading(String(grp[0]))
		list.add_child(hd)
		_more_nodes.append(hd)
		for n in grp[1]:
			var cap := ""
			var code := 0
			if letter < LETTERS.length():
				cap = LETTERS[letter]
				code = OS.find_keycode_from_string(cap)
				letter += 1
			_add_row(list, String(n), _title_of(String(scenes[n]), String(n)), desc_of.call(n), cap, true)
			if code != 0:
				_quick[code] = _rows.size() - 1
	list.add_child(_gap(4))
	_set_more(false)

	# footer
	col.add_child(_gap(8))
	col.add_child(_rule(C_FRAME_IN))
	col.add_child(_gap(10))
	var help := _label("W S  AUSWAHL      ENTER  ÖFFNEN      M  ESC  SCHLIESSEN" if desktop else
		"W S  CHOOSE      ENTER  OPEN      M  ESC  CLOSE", 12, C_SUB, true)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help)
	var help2 := _label("Mit den Tasten 1 bis 4 wechselst du auch direkt im Spiel." if desktop else
		"the digit keys of the top rows also switch scene without the menu", 12, C_FAINT)
	help2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help2)


func _add_row(list: Control, scene_name: String, title: String, desc: String, cap: String, more := false, toggle := false) -> void:
	var idx := _rows.size()
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_entered.connect(func() -> void: _select(idx, false))
	row.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			choose(idx))
	list.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)

	var capbox := PanelContainer.new()
	capbox.custom_minimum_size = Vector2(28, 28)
	capbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	capbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(capbox)
	var capl := _label(cap, 13, C_SUB)
	capl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	capl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	capbox.add_child(capl)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var tl := _label(title, 18, C_TEXT)
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(tl)
	var dl := _label(desc, 13, C_SUB)
	dl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dl.visible = desc != ""
	v.add_child(dl)

	var marker := "HIER" if _opts.has("desktop") else "NOW"
	var now := _label(marker if scene_name == Sim.scene and not toggle else "", 11, C_AMBER_SUB, true)
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	now.custom_minimum_size = Vector2(44, 0)
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(now)

	_rows.append({"name": scene_name, "row": row, "title": tl, "desc": dl, "cap": capbox, "cap_label": capl, "now": now,
		"more": more, "toggle": toggle})
	_style_row(idx)


func _style_row(i: int) -> void:
	var r: Dictionary = _rows[i]
	var on := i == _sel
	var cur: bool = r["name"] == Sim.scene
	var bg := _box(C_SEL_BG if on else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, Vector4(14, 5, 12, 5))
	bg.border_width_left = 2
	bg.border_color = C_AMBER if on else (C_FAINT if cur else Color(0, 0, 0, 0))
	(r["row"] as Control).add_theme_stylebox_override("panel", bg)
	(r["title"] as Label).add_theme_color_override("font_color", C_AMBER if on else C_TEXT)
	(r["desc"] as Label).add_theme_color_override("font_color", C_AMBER_SUB if on else C_SUB)
	(r["cap"] as Control).add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0), C_AMBER if on else C_FRAME, 1, 0))
	(r["cap_label"] as Label).add_theme_color_override("font_color", C_AMBER if on else C_SUB)


func _heading(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 4)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	h.add_child(_label(text.to_upper(), 11, C_SUB, true))
	var r := _rule(C_FRAME_IN)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(r)
	return m


func _label(text: String, size: int, color: Color, wide := false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _font_wide if wide else _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _rule(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _box(bg: Color, border: Color, bw: int, pad: float, margins := Vector4(-1, -1, -1, -1)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	if margins.x >= 0.0:
		s.content_margin_left = margins.x
		s.content_margin_top = margins.y
		s.content_margin_right = margins.z
		s.content_margin_bottom = margins.w
	else:
		s.set_content_margin_all(pad)
	return s


# =====================================================================================
# selftest (--menu-selftest): synthetic input events, one PASS / FAIL line per step
# =====================================================================================

var _fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print("[menu-test] %s %s" % ["PASS" if ok else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(code: int, pressed := true) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	get_viewport().push_input(ev)


func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)


## The key held in the Input singleton (as a real key press would), so polling code
## (Input.get_vector, Input.is_physical_key_pressed) sees it.
func _hold(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _probe() -> Array:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var cam := get_viewport().get_camera_3d()
	return [pl.global_position if pl != null else Vector3.ZERO, cam.global_transform if cam != null else Transform3D()]


func _row_of(scene_name: String) -> int:
	for i in _rows.size():
		if _rows[i]["name"] == scene_name:
			return i
	return -1


## Hover the mouse over row i and (click) press and release the left button on it.
func _mouse_on(i: int, click: bool) -> void:
	var rc: Rect2 = (_rows[i]["row"] as Control).get_global_rect()
	var mv := InputEventMouseMotion.new()
	mv.position = rc.get_center()
	mv.global_position = rc.get_center()
	get_viewport().push_input(mv, true)
	await _frames(1)
	if not click:
		return
	for down in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.position = rc.get_center()
		mb.global_position = rc.get_center()
		get_viewport().push_input(mb, true)
	await _frames(1)


func _more_rows_shown(on: bool) -> bool:
	for r in _rows:
		if bool(r["more"]) and (r["row"] as Control).visible != on:
			return false
	for n in _more_nodes:
		if (n as Control).visible != on:
			return false
	return true


func _run_selftest() -> void:
	await _frames(5)
	var reqs: Array = []
	_main.set("switch_log", reqs)   # main.gd: record switch requests instead of switching
	var was_shot := Sim.shot_mode
	Sim.shot_mode = false          # the walker and the fly camera react to input from here on
	# Shot mode skips mouse capture, but the on-foot pilot requires it for movement.
	var saved_mouse_mode := Input.mouse_mode
	if was_shot and get_tree().has_group("speeder_vehicle"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var pl := get_tree().get_first_node_in_group("player")
	if pl != null and "_active" in pl:
		pl.set("_active", true)
	var keys: Array = _main.scene_keys
	var scenes: Dictionary = _main.scenes
	print("[menu-test] scene %s, walker %s, camera rig %s" % [Sim.scene, "yes" if pl != null else "no",
		_main.rig.get_script().resource_path if _main.rig != null else "none"])

	_check(not is_open, "starts closed")
	_tap(OPEN_KEY)
	await _frames(1)
	_check(is_open and get_tree().paused and visible, "M opens the menu and pauses the tree")
	_tap(KEY_ESCAPE)
	await _frames(2)
	_check(not is_open and not get_tree().paused and not visible, "Esc closes the menu (and the game still runs 2 frames later: no quit)")
	_tap(OPEN_KEY)
	await _frames(1)
	_check(is_open, "M opens it again")

	if _opts.has("desktop"):
		_check(_top() == ["lantern", "pier", "charsheet", "lineup"] and _rows.size() == 4, "four desktop scenes only")
		for i in keys.size():
			_tap(KEY_1 + i)
			_check(not is_open and reqs == ([] if keys[i] == Sim.scene else [keys[i]]), "desktop key %d" % (i + 1))
			reqs.clear()
			_tap(OPEN_KEY)
		close()
		_main.set("switch_log", null)
		Input.mouse_mode = saved_mouse_mode
		Sim.shot_mode = was_shot
		return

	# layout: the registered top scenes in SCENE_KEYS order, then MORE, then every other scene
	var top := _top()
	var tg := _toggle_index()
	var first: Array = []
	for i in tg:
		first.append(String(_rows[i]["name"]))
	_check(keys == ["lantern", "lineup", "getaway", "", "", "", "openworld", "pier"],
		"Lantern Quarter, lineup, getaway, city and pier on 1, 2, 3, 7 and 8")
	_check(first == top and not first.is_empty() and bool(_rows[tg]["toggle"]) and (_rows[tg]["title"] as Label).text == "MORE",
		"top rows %s (the registered SCENE_KEYS; %s not registered here), then MORE" % [str(first),
		str(keys.filter(func(n): return not scenes.has(n)))])
	_check(not scenes.has("openworld") or (_rows[_row_of("openworld")]["title"] as Label).text == "THE CITY", "the open world's row reads THE CITY")
	var bad_rows: Array = []
	for n in scenes:
		var cnt := 0
		for r in _rows:
			if r["name"] == n:
				cnt += 1
		if cnt != 1:
			bad_rows.append("%s x%d" % [n, cnt])
	_check(bad_rows.is_empty(), "every scene of SCENES has exactly one row (%d scenes) %s" % [scenes.size(), str(bad_rows)])
	var ci := _current_index()
	var in_more := ci >= 0 and bool(_rows[ci]["more"])
	_check(_more_open == in_more and _more_rows_shown(in_more) and _sel == maxi(ci, 0),
		"opens %s with the current scene %s selected (row %d)" % ["unfolded (a MORE scene)" if in_more else "folded", Sim.scene, _sel])

	# folded: W / S and the arrows skip the folded rows
	_set_more(false)
	_check(_more_rows_shown(false), "folded: every row and heading under MORE is hidden")
	_select(0, false)
	var seen := {}
	for k in _rows.size():
		_tap(KEY_DOWN)
		seen[_sel] = true
	var only_shown := seen.size() == tg + 1
	for i in seen:
		only_shown = only_shown and _shown(i)
	_check(only_shown and seen.has(tg), "folded: Down visits only the %d top rows and MORE, wrapping (%s)" % [tg, str(seen.keys())])
	_select(0, false)
	_tap(KEY_UP)
	_check(_sel == tg, "folded: Up from the first row wraps to MORE (%d)" % _sel)
	_select(0, false)
	_tap(KEY_S)
	var s1 := _sel
	_tap(KEY_W)
	_check(s1 == mini(1, tg) and _sel == 0, "folded: S moves down (%d), W back up (%d)" % [s1, _sel])
	reqs.clear()
	_tap(KEY_A)
	await _frames(1)
	_check(reqs.is_empty() and is_open and not _more_open, "folded: the letter A (a folded row) does nothing (requests: %s)" % str(reqs))

	# MORE: Enter unfolds, Down goes into the list, Space folds again
	_select(tg, false)
	_tap(KEY_ENTER)
	await _frames(1)
	_check(_more_open and _more_rows_shown(true) and is_open and reqs.is_empty(), "Enter on MORE unfolds it (no switch, still open)")
	_tap(KEY_DOWN)
	_check(_sel == tg + 1 and bool(_rows[_sel]["more"]), "unfolded: Down from MORE goes to the first row under it (%d)" % _sel)
	_tap(KEY_UP)
	_tap(KEY_SPACE)
	await _frames(1)
	_check(not _more_open and _more_rows_shown(false) and _sel == tg and is_open, "Space on MORE folds it again")

	# frozen underneath: hold W (walker forward, fly camera forward) and Shift, move the mouse
	var p0 := _probe()
	_hold(KEY_W, true)
	_hold(KEY_SHIFT, true)
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(240, 60)
	mm.position = Vector2(900, 500)
	get_viewport().push_input(mm)
	await get_tree().create_timer(0.6, true).timeout
	var p1 := _probe()
	_hold(KEY_SHIFT, false)
	_hold(KEY_W, false)
	_check((p1[0] as Vector3).is_equal_approx(p0[0]), "walker did not move while open (W held 0.6 s)")
	_check((p1[1] as Transform3D).is_equal_approx(p0[1]), "camera did not move or turn while open (W + Shift held, mouse moved)")

	# Unbound digits are ignored. A top row's digit switches through the menu once.
	reqs.clear()
	for d in 9:
		if d >= keys.size() or not scenes.has(keys[d]):
			_tap(KEY_1 + d)
	await _frames(1)
	_check(reqs.is_empty() and is_open, "unbound digits do nothing while open (requests: %s)" % str(reqs))
	var other: String = top[0] if top[0] != Sim.scene else (top[1] if top.size() > 1 else "")
	if other != "":
		reqs.clear()
		_tap(KEY_1 + keys.find(other))
		await _frames(1)
		_check(reqs == [other] and not is_open, "digit %d while open: the menu row switches to %s, once, main.gd's key does not (requests: %s)" % [keys.find(other) + 1, other, str(reqs)])
	# a letter while unfolded switches to its row
	if not is_open:
		_tap(OPEN_KEY)
		await _frames(1)
	if not _more_open:
		choose(_toggle_index())
	reqs.clear()
	_tap(KEY_A)
	await _frames(1)
	var ra := String(_rows[int(_quick.get(KEY_A, 0))]["name"])
	_check(reqs == ([] if ra == Sim.scene else [ra]), "unfolded: the letter A switches to its row %s (requests: %s)" % [ra, str(reqs)])

	# mouse mode: released while open, restored on close (HIDDEN stands in for the fly camera's
	# CAPTURED, which this hidden-desktop run does not take)
	if is_open:
		close()
	var m_was := Input.mouse_mode
	var stand_in := Input.MOUSE_MODE_HIDDEN
	Input.mouse_mode = stand_in
	_tap(OPEN_KEY)
	await _frames(1)
	var m_open := Input.mouse_mode
	_tap(KEY_ESCAPE)
	await _frames(1)
	var m_closed := Input.mouse_mode
	_check(m_open == Input.MOUSE_MODE_VISIBLE and m_closed == stand_in, "mouse visible while open (%d), the earlier mode back on close (%d)" % [m_open, m_closed])
	Input.mouse_mode = m_was

	# the mouse: a click on MORE unfolds, hover selects a row under it, a click switches to it
	_tap(OPEN_KEY)
	await _frames(1)
	if _more_open:
		choose(_toggle_index())
		await _frames(2)
	reqs.clear()
	await _mouse_on(_toggle_index(), true)
	await _frames(2)
	_check(_more_open and is_open and reqs.is_empty(), "a click on MORE unfolds it (requests: %s)" % str(reqs))
	var target := _row_of("interior" if Sim.scene != "interior" else "undercity")
	_scroll.ensure_control_visible(_rows[target]["row"])
	await _frames(2)
	await _mouse_on(target, false)
	_check(_sel == target, "hover selects the row under the mouse (%d, wanted %d)" % [_sel, target])
	reqs.clear()
	await _mouse_on(target, true)
	_check(reqs == [_rows[target]["name"]] and not is_open, "a click on the row switches to it (requests: %s)" % str(reqs))

	# Enter on another top scene, Space on the current one
	_tap(OPEN_KEY)
	await _frames(1)
	ci = _current_index()
	_check(_sel == maxi(ci, 0), "opens with the current scene selected (%s)" % Sim.scene)
	if other != "":
		reqs.clear()
		_select(_row_of(other), false)
		_tap(KEY_ENTER)
		await _frames(1)
		_check(reqs == [other] and not is_open, "Enter switches to the selected scene %s (requests: %s)" % [other, str(reqs)])
		_tap(OPEN_KEY)
		await _frames(1)
	reqs.clear()
	_tap(KEY_SPACE)
	await _frames(1)
	_check(reqs.is_empty() and not is_open and not get_tree().paused, "Space on the current scene only closes the menu")

	# Closed: only the registered top scenes have digit shortcuts.
	var bad: Array = []
	for d in 9:
		reqs.clear()
		_tap(KEY_1 + d)
		await _frames(1)
		var wanted: Array = []
		if d < keys.size() and scenes.has(keys[d]) and keys[d] != Sim.scene:
			wanted = [keys[d]]
		if reqs != wanted:
			bad.append("%d: %s (wanted %s)" % [d + 1, str(reqs), str(wanted)])
	_check(bad.is_empty(), "closed: digits switch only to the registered %s %s" % [str(top), str(bad)])

	# the control: with the menu closed the same held key does move things
	var q0 := _probe()
	_hold(KEY_W, true)
	await get_tree().create_timer(0.6, true).timeout
	_hold(KEY_W, false)
	var q1 := _probe()
	var moved := not (q1[0] as Vector3).is_equal_approx(q0[0]) or not (q1[1] as Transform3D).is_equal_approx(q0[1])
	_check(moved, "control: closed, W held 0.6 s moves the walker or the camera (walker %s -> %s, camera %s -> %s)" % [
		str(q0[0]), str(q1[0]), str((q0[1] as Transform3D).origin), str((q1[1] as Transform3D).origin)])

	print("[menu-test] %s: %d failed before the real switch" % [Sim.scene, _fails])
	# last step: a real switch through MORE, checked after the reload (setup above)
	_main.set("switch_log", null)
	Input.mouse_mode = saved_mouse_mode
	Sim.shot_mode = was_shot
	var to := "interior" if Sim.scene != "interior" else "city"
	_tap(OPEN_KEY)
	if not _more_open:
		choose(_toggle_index())
	_select(_row_of(to), false)
	_pending_target = to
	_tap(KEY_ENTER)


