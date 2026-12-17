extends Node
## Level studio lens. Reframe the face and shoes without tilting the camera.
const Sim = preload("res://scripts/sim.gd")
const Sheet = preload("res://charsheet/actors/sheet.gd")
const DIST := 7.65
var camera: Camera3D
var sheet: Sheet
var selected := -1
var walking := false
var shoes := false
var portrait := false
var hat_before_portrait := true
var caption: Label


func setup(look, _cfg, opts: Dictionary) -> void:
	camera = look.camera
	camera.position.z = DIST
	get_viewport().size_changed.connect(_fit)
	sheet = get_tree().get_first_node_in_group("studio_cast")
	_fit()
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
	caption.add_theme_color_override("font_shadow_color", Color("#090f13"))
	caption.add_theme_constant_override("shadow_outline_size", 2)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -61
	caption.offset_bottom = -18
	caption.visible = not opts.has("no-hud") and (not Sim.shot_mode or opts.has("hud"))
	_caption()


func _fit() -> void:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.y / maxf(1, size.x)
	if caption:
		_caption()
	camera.position.y = 0.245 if shoes else 0.84
	if portrait:
		camera.position.y = 1.69
		camera.size = camera.near * maxf(0.49, 0.66 * aspect) / (DIST - Sheet.FRONT.z)
	elif shoes:
		camera.size = camera.near * maxf(0.72, 1.16 * aspect) / (DIST - Sheet.FRONT.z)
	else:
		camera.size = camera.near * maxf(3.45, 6.48 * aspect) / DIST
	camera.frustum_offset = Vector2.ZERO
	if selected < 0 and sheet != null:
		var frame := maxf(4.95, 8.68 * aspect)
		camera.size = camera.near * frame / DIST
		camera.frustum_offset.y = camera.near * (1.84 - camera.position.y) / DIST


func _unhandled_input(event: InputEvent) -> void:
	if not sheet or Sim.shot_mode:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if selected >= 0:
			_select(-1)
		else:
			for i in sheet.figures.size():
				var rig := sheet.figures[i]
				if not rig.visible:
					continue
				var head := camera.unproject_position(rig.position + Vector3.UP * 1.89 * rig.scale.y + Vector3.LEFT * 0.31)
				var feet := camera.unproject_position(rig.position + Vector3.RIGHT * 0.31)
				if Rect2(head, feet - head).has_point(event.position):
					_select(i)
					break
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_TAB:
			sheet.party = not sheet.party
			_select(-1)
			get_viewport().set_input_as_handled()
		KEY_N, KEY_P:
			var step := 1 if event.physical_keycode == KEY_N else -1
			_select(sheet.step_from(selected, step))
		KEY_H, KEY_B:
			_select(-1)
		KEY_F:
			if portrait:
				_leave_portrait()
			else:
				shoes = false
				if selected != Sheet.LEAD:
					_select(Sheet.LEAD)
					sheet.figures[Sheet.LEAD].rotation_degrees.y = -22.0
				hat_before_portrait = sheet.figures[Sheet.LEAD].hat_node.visible
				portrait = true
			_fit()
		KEY_T:
			if portrait:
				var hero := sheet.figures[Sheet.LEAD]
				hero.set_hat(not hero.hat_node.visible)
				_caption()
		KEY_S:
			if selected >= 0:
				_leave_portrait()
				shoes = not shoes
				var rig := sheet.figures[selected]
				if shoes and is_zero_approx(rig.rotation.y):
					rig.rotation_degrees.y = 56.0
				_fit()
		KEY_SPACE:
			walking = not walking
			if not walking:
				sheet.rest(selected)
			_caption()
		KEY_F3:
			caption.visible = not caption.visible


func _leave_portrait() -> void:
	if portrait:
		sheet.figures[Sheet.LEAD].set_hat(hat_before_portrait)
		portrait = false


func _select(i: int) -> void:
	_leave_portrait()
	var angle := sheet.figures[selected].rotation.y if shoes else 0.0
	selected = i
	sheet.arrange(i)
	if selected < 0:
		shoes = false
	elif shoes:
		sheet.figures[selected].rotation.y = angle
	_fit()


func _caption() -> void:
	var group := "ABENDGESELLSCHAFT" if sheet.party else "STRASSE"
	var other := "Straße" if sheet.party else "Abendgesellschaft"
	var label := "%s     ·     Tab   %s     ·     Klick oder N / P   Auswahl     ·     F   Gesicht des Detektivs" % [group, other]
	if portrait:
		var hat := "abnehmen" if sheet.figures[Sheet.LEAD].hat_node.visible else "aufsetzen"
		label = "DETEKTIV     ·     A / D   Drehen     ·     T   Hut %s     ·     F   Ganze Figur     ·     H   Gruppe" % hat
	elif selected >= 0:
		var outfit: Dictionary = Sheet.CAST[selected]
		var title: String = sheet.figures[selected].footwear if shoes else outfit.title
		label = "%02d   %s     ·     N / P   Auswahl     ·     A / D   Drehen     ·     S   %s     ·     H   Gruppe     ·     Tab   Wechsel" % [
			selected + 1, title.to_upper(), "Ganze Figur" if shoes else "Schuhe"]
		if selected == Sheet.LEAD:
			label += "     ·     F   Gesicht"
	label += "     ·     Leertaste   " + ("Anhalten" if walking else "Gehen") + "     ·     M   Szenen"
	var available := get_viewport().get_visible_rect().size.x - 24
	var font := caption.get_theme_font("font")
	if font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > available:
		label = label.replace("     ·     ", "  ·  ")
		var split := "  ·  N / P" if selected >= 0 else "  ·  Klick"
		if portrait:
			split = "  ·  F   Ganze Figur"
		label = label.replace(split, "\n" + split.trim_prefix("  ·  "))
	caption.text = label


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
