extends CanvasLayer
## Readable flight information; context actions stay separate from the key reference.

const Dynamics = preload("res://speeder/flight_dynamics.gd")
const INK := Color("#c5d0cf")
const MUTED := Color("#8da6ad")
const AMBER := Color("#f6c27a")
const FLIGHT_KEYS := "W/S vor/zurück · Q/E drehen · Maus lenken · A/D %s\nLeertaste/↑ hoch · Shift/↓ runter · ←/→ Einzelrolle ab %.0f km/h\nCtrl bremsen"
const CLASSIC_KEYS := "W/S vor / zurück · A/D rollen · Maus lenken\n←/→ seitlich · Q/E sinken / steigen\nLeertaste bremsen"
const VIEW_KEYS := " · F anlegen · Mausrad Limit · Rechtsklick Umsicht\nV %s · L Licht · R Start · Tab Maus lösen · F3 Hilfe · M Menü"
var _status: Label
var _telemetry: Label
var _prompt: Label
var _keys: Label
var _marker: Label
var _status_panel: PanelContainer
var _keys_panel: PanelContainer
var _prompt_panel: PanelContainer


func _init() -> void:
	name = "FlightHud"
	layer = 105
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_status_panel = _panel(root)
	_status_panel.position = Vector2(22, 22)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 5)
	_status_panel.add_child(info)
	_label(info, "SPEEDER / PROBEFLUG", 12, MUTED)
	_status = _label(info, "ANGELEGT", 21, INK)
	_telemetry = _label(info, "", 15, MUTED)
	var keys_panel := _panel(root)
	_keys_panel = keys_panel
	keys_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	keys_panel.position = Vector2(22, -130)
	_keys = _label(keys_panel, "", 14, INK)
	_keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_keys.custom_minimum_size.x = 530.0
	var prompt_panel := _panel(root)
	_prompt_panel = prompt_panel
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -370
	prompt_panel.offset_right = 370
	prompt_panel.offset_top = -210
	prompt_panel.offset_bottom = -166
	_prompt = _label(prompt_panel, "", 18, AMBER)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker = _label(root, "", 15, AMBER)
	_marker.size = Vector2(360, 30)
	_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker.add_theme_color_override("font_shadow_color", Color("#10181d"))
	_marker.add_theme_constant_override("shadow_outline_size", 4)


func refresh(status: String, prompt: String, speed: float, height: float, walking: bool, captured: bool, limit_kmh: float, cockpit := false, looking := false, upright := false) -> void:
	_status.text = status
	_telemetry.text = "ZU FUSS" if walking else "%.0f km/h   ·   Limit %.0f km/h   ·   Höhe %.1f m" % [speed * 3.6, limit_kmh, height]
	_prompt.text = ("UMSICHT · Rechtsklick loslassen, um wieder zu lenken" if looking else prompt) if captured else "TAB · Steuerung fortsetzen"
	_prompt_panel.visible = not _prompt.text.is_empty()
	# Keep the instruments clear in the driver's view and leave room for the
	# workshop selector at the lower right, including the taller Atlas panel.
	var width := get_viewport().get_visible_rect().size.x
	_keys.custom_minimum_size.x = minf(530.0, width - 74.0)
	var prompt_width := minf(740.0, width - 44.0)
	var prompt_x := width * 0.5
	if cockpit:
		_keys_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_keys_panel.offset_left = -_keys.custom_minimum_size.x - 54.0
		_keys_panel.offset_right = -22.0
		_keys_panel.offset_top = 22.0
		_keys_panel.offset_bottom = 130.0
		_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_prompt_panel.offset_top = 144.0
		_prompt_panel.offset_bottom = 188.0
	else:
		_keys_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_keys_panel.offset_left = 22.0
		_keys_panel.offset_right = _keys.custom_minimum_size.x + 54.0
		_keys_panel.offset_top = -130.0
		_keys_panel.offset_bottom = -22.0
		_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		# Use the space between the key guide and the workshop selector,
		# keeping the rear turbines visible at the normal play resolution.
		var left := _keys_panel.offset_right + 16.0
		var right := width - 441.0
		if right - left >= _prompt_panel.get_combined_minimum_size().x:
			prompt_width = minf(prompt_width, right - left)
			prompt_x = (left + right) * 0.5
			_prompt_panel.offset_top = -98.0
			_prompt_panel.offset_bottom = -54.0
		else:
			_prompt_panel.offset_top = -210.0
			_prompt_panel.offset_bottom = -166.0
	_prompt_panel.offset_left = prompt_x - 0.5 * (width + prompt_width)
	_prompt_panel.offset_right = _prompt_panel.offset_left + prompt_width
	if walking:
		_keys.text = "WASD gehen · Shift laufen · Maus umsehen · F einsteigen\nR zurück zum Start · Tab / rechte Maustaste Maus lösen\nV Ego- / Außenansicht · F3 Hinweise · M Szenen"
	else:
		var view := "Außenansicht" if cockpit else "Cockpit"
		var guide := CLASSIC_KEYS
		if upright:
			var lateral := "rollen" if Dynamics.roll_speed_reached(speed) else "seitlich, ab %.0f km/h rollen" % Dynamics.FREE_FLIGHT_KMH
			guide = FLIGHT_KEYS % [lateral, Dynamics.FREE_FLIGHT_KMH]
		_keys.text = guide + VIEW_KEYS % view


func waypoint(screen: Vector2, text: String, show: bool) -> void:
	_marker.visible = show
	if not show:
		return
	_marker.text = text
	var half_width := _marker.size.x * 0.5
	var x := clampf(screen.x, half_width + 20.0, get_viewport().get_visible_rect().size.x - half_width - 20.0)
	var box := Rect2(Vector2(x - half_width, screen.y - 15), _marker.size)
	# Off-screen berths are clamped near the edges by the chase camera.
	# Move their labels clear of the controls and docking prompt.
	for panel in [_status_panel, _keys_panel, _prompt_panel]:
		if not panel.visible:
			continue
		var bounds: Rect2 = panel.get_rect().grow(4.0)
		if bounds.intersects(box):
			box.position.y = bounds.end.y if panel.anchor_top == 0.0 else bounds.position.y - box.size.y
	_marker.position = box.position


func _panel(parent: Control) -> PanelContainer:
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
	parent.add_child(p)
	return p


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "Arial", "DejaVu Sans", "sans-serif"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.text = text
	parent.add_child(label)
	return label
