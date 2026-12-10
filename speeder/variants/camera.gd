extends Node
## Only the workshop selector is new. Flight and free inspection use existing rigs.
const Session = preload("res://speeder/variants/session.gd")
const Sim = preload("res://scripts/sim.gd")
const Flight = preload("res://speeder/camera.gd")
const Inspection = preload("res://speeder/inspection_camera.gd")
const Hud = preload("res://speeder/hud.gd")
var controller: Node
var selector: CanvasLayer
var _reloading := false


func setup(look, cfg, opts: Dictionary) -> void:
	var local_opts := Session.options(opts)
	controller = Flight.new() if Session.flight else Inspection.new()
	add_child(controller)
	var camera_opts := local_opts.duplicate()
	if not Session.flight:
		camera_opts["no-hud"] = "1"
	controller.setup(look, cfg, camera_opts)
	_make_selector()
	selector.visible = not opts.has("no-hud") and (not Sim.shot_mode or opts.has("hud"))


func _input(event: InputEvent) -> void:
	if Sim.shot_mode or get_tree().paused or _reloading:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var handled := true
	match event.physical_keycode:
		KEY_J, KEY_K:
			if Session.flight:
				return
			Session.selected = posmod(Session.selected + (1 if event.physical_keycode == KEY_K else -1), Session.IDS.size())
			_reload()
		KEY_ENTER:
			if Session.flight:
				return
			Session.flight = true
			_reload()
		KEY_BACKSPACE:
			if not Session.flight:
				return
			Session.flight = false
			_reload()
		KEY_F3:
			selector.visible = not selector.visible
			handled = not Session.flight
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _reload() -> void:
	_reloading = true
	# Deferred: the input dispatch still references the current camera and actor.
	get_tree().reload_current_scene.call_deferred()


func _make_selector() -> void:
	selector = CanvasLayer.new()
	selector.layer = 106
	add_child(selector)
	var helper := Hud.new()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selector.add_child(root)
	var panel := helper._panel(root)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -425
	panel.offset_right = -22
	panel.offset_top = 22
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	panel.add_child(info)
	helper._label(info, "KAROSSERIE-STUDIEN / %02d" % (Session.selected + 1), 12, Hud.MUTED)
	helper._label(info, Session.TITLES[Session.selected], 22, Hud.INK)
	if Session.flight:
		helper._label(info, "Rücktaste · Zurück in die Werkstatt", 14, Hud.AMBER)
		# Leave the cockpit's top-right flight controls unobscured.
		panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		panel.offset_top = -126
		panel.offset_bottom = -22
	else:
		helper._label(info, Session.NOTES[Session.selected], 13, Hud.MUTED)
		helper._label(info, "J / K · Typ wechseln     Enter · Probeflug", 15, Hud.AMBER)
		var help_panel := helper._panel(root)
		help_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		help_panel.offset_left = 22
		help_panel.offset_right = 700
		help_panel.offset_top = -86
		help_panel.offset_bottom = -22
		helper._label(help_panel, "WASD bewegen · Q / E Höhe · Maus umsehen · Shift schneller\nH Ausgangsansicht · V freie Neigung · Tab Maus lösen · M Szenen", 14, Hud.INK)
	helper.free()
