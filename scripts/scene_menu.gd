extends CanvasLayer
## The scene overview menu: every scene of scripts/main.gd SCENES, grouped (main.gd SCENE_GROUPS,
## SCENE_INFO), with its title (the config's TITLE), a one-line description and its key.
## Created by main.gd in every scene; closed it draws nothing.
##
## M opens and closes it (free in every scene and camera rig; Tab is the fly camera's mouse
## toggle). While it is open: Esc closes it (instead of quitting), W / S or the arrows move the
## selection, Enter or Space switches to the selected scene, a click on a row switches, hovering
## selects. Every row has a quick key, shown at the row: the scene's own digit if it has one
## (main.gd SCENE_KEYS, the same key that switches without the menu), otherwise a letter.
## Choosing the current scene only closes the menu.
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
var _rows: Array = []        ## [{name, row, title, desc, cap, cap_label, now}]
var _quick := {}             ## physical keycode -> row index
var _sel := 0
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
	_select(_current_index(), false)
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


func choose(i: int) -> void:
	if i < 0 or i >= _rows.size():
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
			_select(_sel - 1)
			return
		KEY_DOWN, KEY_S:
			_select(_sel + 1)
			return
	if key.echo:
		return
	match k:
		OPEN_KEY, KEY_ESCAPE:
			close()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			choose(_sel)
		_:
			if _quick.has(k):
				choose(int(_quick[k]))


func _select(i: int, scroll := true) -> void:
	if _rows.is_empty():
		return
	_sel = posmod(i, _rows.size())
	for j in _rows.size():
		_style_row(j)
	if scroll and _scroll != null:
		_scroll.ensure_control_visible(_rows[_sel]["row"])


func _current_index() -> int:
	for i in _rows.size():
		if _rows[i]["name"] == Sim.scene:
			return i
	return 0


# =====================================================================================
# content: SCENES + SCENE_INFO / SCENE_GROUPS of main.gd
# =====================================================================================

## [[heading, [scene names]], ...]: the groups in SCENE_GROUPS order, each in SCENE_INFO order,
## then every scene of SCENES that SCENE_INFO does not list, under "Other".
func _groups() -> Array:
	var scenes: Dictionary = _main.SCENES
	var info: Dictionary = _main.SCENE_INFO
	var out: Array = []
	for g in _main.SCENE_GROUPS:
		var names: Array = []
		for n in info:
			if scenes.has(n) and String(info[n][0]) == String(g[0]):
				names.append(n)
		if not names.is_empty():
			out.append([String(g[1]), names])
	var rest: Array = []
	for n in scenes:
		var placed := false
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
	var title := _label("SCENES", 34, C_AMBER, true)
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

	var scenes: Dictionary = _main.SCENES
	var info: Dictionary = _main.SCENE_INFO
	var keys: Array = _main.SCENE_KEYS
	var letter := 0
	for grp in _groups():
		list.add_child(_heading(String(grp[0])))
		for n in grp[1]:
			var cap := ""
			var code := 0
			var ki := keys.find(n)
			if ki >= 0 and ki < 9:
				cap = str(ki + 1)
				code = KEY_1 + ki
			elif letter < LETTERS.length():
				cap = LETTERS[letter]
				code = OS.find_keycode_from_string(cap)
				letter += 1
			var desc: String = String(info[n][1]) if info.has(n) and (info[n] as Array).size() > 1 else ""
			_add_row(list, String(n), _title_of(String(scenes[n]), String(n)), desc, cap)
			if code != 0:
				_quick[code] = _rows.size() - 1
	list.add_child(_gap(4))
	_scroll.custom_minimum_size = Vector2(0, minf(list.get_combined_minimum_size().y, LIST_MAX_H))

	# footer
	col.add_child(_gap(8))
	col.add_child(_rule(C_FRAME_IN))
	col.add_child(_gap(10))
	var help := _label("W S  CHOOSE      ENTER  OPEN      M  ESC  CLOSE", 12, C_SUB, true)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help)
	var help2 := _label("the digit keys also switch scene without the menu", 12, C_FAINT)
	help2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help2)


func _add_row(list: Control, scene_name: String, title: String, desc: String, cap: String) -> void:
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

	var now := _label("NOW" if scene_name == Sim.scene else "", 11, C_AMBER_SUB, true)
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	now.custom_minimum_size = Vector2(44, 0)
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(now)

	_rows.append({"name": scene_name, "row": row, "title": tl, "desc": dl, "cap": capbox, "cap_label": capl, "now": now})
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


func _run_selftest() -> void:
	await _frames(5)
	var reqs: Array = []
	_main.set("switch_log", reqs)   # main.gd: record switch requests instead of switching
	var was_shot := Sim.shot_mode
	Sim.shot_mode = false          # the walker and the fly camera react to input from here on
	var pl := get_tree().get_first_node_in_group("player")
	if pl != null and "_active" in pl:
		pl.set("_active", true)
	var keys: Array = _main.SCENE_KEYS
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

	var s0 := _sel
	_tap(KEY_DOWN)
	_check(_sel == posmod(s0 + 1, _rows.size()), "Down moves the selection down (%d -> %d)" % [s0, _sel])
	_tap(KEY_UP)
	_check(_sel == s0, "Up moves it back (%d)" % _sel)
	_tap(KEY_S)
	_check(_sel == posmod(s0 + 1, _rows.size()), "S moves down")
	_tap(KEY_W)
	_check(_sel == s0, "W moves up")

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
	_select(s0, false)

	# digit keys while open: no scene switch behind the menu; a key without a row does nothing
	reqs.clear()
	_tap(KEY_8)
	_tap(KEY_9)
	await _frames(1)
	_check(reqs.is_empty() and is_open, "8 and 9 do nothing while open (requests: %s)" % str(reqs))
	var other := String(keys[1] if Sim.scene == keys[0] else keys[0])
	reqs.clear()
	_tap(KEY_1 + keys.find(other))
	await _frames(1)
	_check(reqs == [other] and not is_open, "digit %d while open: the menu row switches, once, main.gd's key does not (requests: %s)" % [keys.find(other) + 1, str(reqs)])
	_tap(OPEN_KEY)
	reqs.clear()
	_tap(KEY_A)
	await _frames(1)
	var ra := String(_rows[int(_quick.get(KEY_A, 0))]["name"])
	_check(reqs == ([] if ra == Sim.scene else [ra]), "letter A while open switches to its row %s (requests: %s)" % [ra, str(reqs)])

	# mouse mode: released while open, restored on close (HIDDEN stands in for the fly camera's
	# CAPTURED, which this hidden-desktop run does not take)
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

	# hover and click
	_tap(OPEN_KEY)
	await _frames(1)
	var target := _row_of("interior" if Sim.scene != "interior" else "undercity")
	var rc: Rect2 = (_rows[target]["row"] as Control).get_global_rect()
	var mv := InputEventMouseMotion.new()
	mv.position = rc.get_center()
	mv.global_position = rc.get_center()
	get_viewport().push_input(mv, true)
	await _frames(1)
	_check(_sel == target, "hover selects the row under the mouse (%d, wanted %d)" % [_sel, target])
	reqs.clear()
	for down in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.position = rc.get_center()
		mb.global_position = rc.get_center()
		get_viewport().push_input(mb, true)
	await _frames(1)
	_check(reqs == [_rows[target]["name"]] and not is_open, "a click on the row switches to it (requests: %s)" % str(reqs))

	# Enter on another scene, Enter on the current one
	_tap(OPEN_KEY)
	await _frames(1)
	var cur := _current_index()
	_check(_sel == cur, "opens with the current scene selected (%s)" % Sim.scene)
	reqs.clear()
	_tap(KEY_DOWN)
	var want := String(_rows[_sel]["name"])
	_tap(KEY_ENTER)
	await _frames(1)
	_check(reqs == [want] and not is_open, "Enter switches to the selected scene %s (requests: %s)" % [want, str(reqs)])
	_tap(OPEN_KEY)
	reqs.clear()
	_tap(KEY_SPACE)
	await _frames(1)
	_check(reqs.is_empty() and not is_open and not get_tree().paused, "Space on the current scene only closes the menu")

	# closed: digits 1..7 switch as before, 8 and 9 do nothing
	var bad: Array = []
	for d in 9:
		reqs.clear()
		_tap(KEY_1 + d)
		await _frames(1)
		var wanted: Array = []
		if d < keys.size() and keys[d] != Sim.scene:
			wanted = [keys[d]]
		if reqs != wanted:
			bad.append("%d: %s (wanted %s)" % [d + 1, str(reqs), str(wanted)])
	_check(bad.is_empty(), "closed: keys 1-7 switch to %s, 8 and 9 nothing %s" % [str(keys), str(bad)])
	_check(keys.size() == 7 and not keys.has("tower") and not keys.has("press"), "SCENE_KEYS has 7 keys, no tower / press")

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
	# last step: a real switch through the menu, checked after the reload (setup above)
	_main.set("switch_log", null)
	Sim.shot_mode = was_shot
	var to := "interior" if Sim.scene != "interior" else "city"
	_tap(OPEN_KEY)
	_select(_row_of(to), false)
	_pending_target = to
	_tap(KEY_ENTER)
