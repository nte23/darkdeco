extends Node
## Level studio lens. The camera stays put while the chosen outfit moves forward.
const Sim = preload("res://scripts/sim.gd")
const Sheet = preload("res://charsheet/actors/sheet.gd")
const DIST := 7.65
var camera: Camera3D
var sheet: Sheet
var selected := -1
var walking := false
var caption: Label


func setup(look, _cfg, opts: Dictionary) -> void:
	camera = look.camera
	camera.position = Vector3(0, 0.84, DIST)
	get_viewport().size_changed.connect(_fit)
	_fit()
	sheet = get_tree().get_first_node_in_group("studio_cast")
	if sheet == null:
		return
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer = 105
	add_child(layer)
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_color_override("font_color", Color("#d3d5c9"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -53
	caption.offset_bottom = -18
	caption.visible = not opts.has("no-hud") and (not Sim.shot_mode or opts.has("hud"))
	_caption()


func _fit() -> void:
	var size := get_viewport().get_visible_rect().size
	var height := maxf(3.45, 6.48 * size.y / maxf(1, size.x))
	camera.size = camera.near * height / DIST
	camera.frustum_offset = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if not sheet or Sim.shot_mode:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if selected >= 0:
			_select(-1)
		else:
			for i in sheet.figures.size():
				var rig := sheet.figures[i]
				var head := camera.unproject_position(rig.position + Vector3.UP * 1.89 * rig.scale.y + Vector3.LEFT * 0.31)
				var feet := camera.unproject_position(rig.position + Vector3.RIGHT * 0.31)
				if Rect2(head, feet - head).has_point(event.position):
					_select(i)
					break
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_N, KEY_P:
			var step := 1 if event.physical_keycode == KEY_N else -1
			_select(Sheet.LEAD if selected < 0 else posmod(selected + step, sheet.figures.size()))
		KEY_H, KEY_B:
			_select(-1)
		KEY_SPACE:
			walking = not walking
			if not walking:
				sheet.rest(selected)
			_caption()
		KEY_F3:
			caption.visible = not caption.visible


func _select(i: int) -> void:
	selected = i
	sheet.arrange(i)
	_caption()


func _caption() -> void:
	var label := "Klick auf Figur    ·    N / P   Auswahl"
	if selected >= 0:
		label = "%02d   %s     ·     N / P   Auswahl     ·     A / D   Drehen     ·     H   Alle" % [
			selected + 1, String(Sheet.CAST[selected].title).to_upper()]
	caption.text = label + "     ·     Leertaste   " + ("Anhalten" if walking else "Gehen") + "     ·     M   Szenen"


func _process(delta: float) -> void:
	if not sheet or Sim.shot_mode:
		return
	if selected >= 0:
		sheet.figures[selected].rotate_y(Input.get_axis("move_left", "move_right") * delta * 2.4)
	if walking:
		for i in sheet.figures.size():
			var rig := sheet.figures[i]
			if rig.visible:
				rig.pose_walk(fposmod(Sim.t * 0.92 + i * 0.13, 1.0), 0.85, 0.7)
