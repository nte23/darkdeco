extends Control
## A north-up plan. All positions, including the pin, use the same metre grid
## as the inlaid letters. The map pauses flight while the player picks a site.
const Grid = preload("res://lantern/grid.gd")
const District = preload("res://lantern/plan.gd")
const Sim = preload("res://scripts/sim.gd")
enum View { PLAY, FREE, PARKED }
const NAMES := {
	"station": "Meridian", "press": "The Courier", "tower": "Casino", "valmont": "Valmont",
	"hotel": "Hotel Vesper", "opera": "Orpheon", "lysandre": "Lysandre",
	"seraphine": "Séraphine", "exchange": "Börse", "auction": "Auktionshaus",
	"police": "Central · Polizei",
}
const DIRECTIONS := ["Norden", "Nordosten", "Osten", "Südosten", "Süden", "Südwesten", "Westen", "Nordwesten"]
const PAPER := Color("#0d191f")
const INK := Color("#d6e5e3")
const MUTED := Color("#92afb4")
const RULE := Color("#44636c")
const GOLD := Color("#f6c27a")
const JADE := Color("#83d6cf")
const PAGE := Vector2(1230, 835)
const ORIGIN := Vector2(106, 80)
const PITCH := 27.0
const WIDTH := PITCH * Grid.COUNT
const NONE := Vector2i(-1, -1)

var at := Vector2.ZERO
var facing := Vector2.UP
var pin := NONE
var hovered := NONE
var opened := false
var _view := View.PLAY
var _camera_speed := 0.0
var _captured := true
var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _font := SystemFont.new()
var _buildings: Array[Rect2] = []
var _decks: Array[Rect2] = []
var _outer: Array[Rect2] = []


func setup(world) -> void:
	name = "QuarterPlan"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font.font_names = PackedStringArray(["Avenir Next", "Arial", "DejaVu Sans"])
	_font.font_weight = 600
	var frame := Rect2(ORIGIN, Vector2.ONE * WIDTH)
	for block: Rect2 in world.registry.get("lantern_outer", []):
		var cut := Rect2(_map(block.position), block.size * PITCH / Grid.STEP).intersection(frame)
		if cut.has_area():
			_outer.append(cut)
	for deck: AABB in world.registry.get("lantern_decks", []):
		_decks.append(_project(deck))
	_decks.append_array(world.registry.get("lantern_stairs", []))
	# Project the actual envelopes so future moves are visible immediately.
	for district in NAMES:
		var house: Node3D = world.get_node_or_null("skyline/" + district)
		var bounds := Rect2()
		if house != null:
			for m: MeshInstance3D in house.find_children("surfaces", "MeshInstance3D", true, false):
				var r := _project(m.global_transform * m.get_aabb())
				bounds = bounds.merge(r) if bounds.has_area() else r
		_buildings.append(bounds)


func _project(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func track(position_3d: Vector3, view: Vector3) -> void:
	var direction := Vector2(view.x, view.z)
	var point := Vector2(position_3d.x, position_3d.z)
	if direction.length_squared() < 0.0001:
		direction = facing
	direction = direction.normalized()
	if point != at or direction != facing:
		at = point
		facing = direction
		queue_redraw()


func camera_hint(view: View, speed: float, captured: bool) -> void:
	if view != _view or speed != _camera_speed or captured != _captured:
		_view = view
		_camera_speed = speed
		_captured = captured
		queue_redraw()


func _scale_factor() -> float:
	return minf(1.0, minf((size.x - 26) / PAGE.x, (size.y - 26) / PAGE.y))


func _pointed(p: Vector2) -> Vector2i:
	var local := (p - size * 0.5) / _scale_factor() + PAGE * 0.5
	var c := Vector2i(((local - ORIGIN) / PITCH).floor())
	return c if Rect2i(0, 0, Grid.COUNT, Grid.COUNT).has_point(c) else NONE


func _toggle() -> void:
	opened = not opened
	if opened:
		_mouse_mode = Input.mouse_mode
		hovered = NONE
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if opened else _mouse_mode
	get_tree().paused = opened
	queue_redraw()


func close_plan() -> void:
	if opened:
		_toggle()


func _exit_tree() -> void:
	if opened:
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or (get_tree().paused and not opened):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_G or (opened and event.physical_keycode == KEY_ESCAPE):
			_toggle()
			get_viewport().set_input_as_handled()
			return
	if not opened:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		hovered = _pointed(event.position)
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT and hovered != NONE:
				pin = hovered
			if event.button_index == MOUSE_BUTTON_RIGHT:
				pin = NONE
		queue_redraw()
	get_viewport().set_input_as_handled()


func _text(s: String, p: Vector2, height: int, color: Color, centered := false) -> void:
	if centered:
		p.x -= _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x * 0.5
	draw_string(_font, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _arrow(p: Vector2, radius: float) -> void:
	var side := facing.orthogonal()
	var tip := p + facing * radius
	var back := p - facing * radius * 0.55
	var a := back + side * radius * 0.50
	var b := back - side * radius * 0.50
	draw_colored_polygon(PackedVector2Array([a, tip, b, p]), JADE)
	draw_polyline(PackedVector2Array([a, tip, b, p, a]), PAPER, 1.5, true)


func _draw() -> void:
	if opened:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.03, 0.04, 0.82))
		var k := _scale_factor()
		draw_set_transform((size - PAGE * k) * 0.5, 0, Vector2.ONE * k)
		_plan()
		return
	var p := size - Vector2(331, 130)
	draw_rect(Rect2(p, Vector2(309, 108)), Color(0.025, 0.04, 0.05, 0.90))
	draw_line(p, p + Vector2(0, 108), RULE, 2)
	var pivot := p + Vector2(57, 54)
	draw_arc(pivot, 29, 0, TAU, 48, RULE, 1.5, true)
	for i in 4:
		var d := Vector2.UP.rotated(i * PI / 2)
		_text(["N", "O", "S", "W"][i], pivot + d * 39 + Vector2(0, 5), 14, GOLD if i == 0 else INK, true)
	_arrow(pivot, 23)
	var sector := posmod(roundi(Vector2.UP.angle_to(facing) / (PI / 4)), 8)
	var cell := Grid.cell(at)
	var label := "Außerhalb" if Grid.code(cell) == "–" else Grid.code(cell)
	_text(label + "  ·  " + DIRECTIONS[sector], p + Vector2(117, 34), 15 if label == "Außerhalb" else 19, INK)
	var detail := "Raster  ·  25 m"
	if pin != NONE:
		var delta := Grid.centre(pin) - at
		detail = "Ziel %s  ·  %d m" % [Grid.code(pin), roundi(delta.length())]
		if delta.length() > 1:
			draw_circle(pivot + delta.normalized() * 29, 4, GOLD, true, -1, true)
	_text(detail, p + Vector2(117, 60), 16, GOLD)
	_text("G   Plan    ·    K   Freecam" if _view == View.PLAY else "G   Stadtplan", p + Vector2(117, 86), 15, MUTED)
	if _view != View.PLAY:
		_draw_camera_keys()


func _draw_camera_keys() -> void:
	var flying := _view == View.FREE
	var panel := Rect2(22, 22, 396 if flying else 350, 130 if flying else 76)
	draw_rect(panel, Color(0.025, 0.04, 0.05, 0.90))
	draw_line(panel.position, panel.position + Vector2.DOWN * panel.size.y, RULE, 2)
	var keys := "P   Kamera lösen     ·     K   Spieleransicht"
	if flying:
		_text("Freie Kamera   ·   %.1f m/s" % _camera_speed, Vector2(39, 51), 19, GOLD)
		_text("WASD   Bewegen    ·    Maus   Umsehen", Vector2(39, 79), 15, INK)
		_text("Q / E   Ab / Auf    ·    Shift   Schnell    ·    Rad   Tempo", Vector2(39, 105), 15, INK)
		keys = "P   Kamera parken     ·     K   Zurück zum Spiel"
	else:
		_text("Kamera geparkt", Vector2(39, 51), 19, GOLD)
	if not _captured:
		keys = "Tab   Steuerung fortsetzen     ·     K   Zurück"
	_text(keys, Vector2(39, panel.end.y - 17), 15, JADE)


func _map(p: Vector2) -> Vector2:
	return ORIGIN + (p + Vector2.ONE * Grid.EDGE) * PITCH / Grid.STEP


func _box(c: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(c) * PITCH, Vector2.ONE * PITCH)


func _plan() -> void:
	draw_rect(Rect2(Vector2.ZERO, PAGE), PAPER)
	draw_rect(Rect2(Vector2.ZERO, PAGE).grow(-8), RULE, false, 1.0)
	var area := Rect2(ORIGIN, Vector2.ONE * WIDTH)
	var mid := area.get_center()
	_text("NORDEN", Vector2(mid.x, 36), 17, GOLD, true)
	_text("SÜDEN", Vector2(mid.x, PAGE.y - 25), 17, GOLD, true)
	_text("WESTEN", Vector2(42, mid.y + 5), 13, GOLD, true)
	_text("OSTEN", Vector2(844, mid.y + 5), 13, GOLD, true)
	draw_rect(area, Color("#15282f"))
	for r in _outer:
		draw_rect(r, Color("#233c45"))
	for i in _buildings.size():
		var r := _buildings[i]
		if r.has_area():
			var outline := Rect2(_map(r.position), r.size * PITCH / Grid.STEP).intersection(area)
			if not outline.has_area():
				continue
			draw_rect(outline, Color("#35525b"))
			draw_rect(outline, MUTED, false, 1.0)
	for r in _decks:
		draw_rect(Rect2(_map(r.position), r.size * PITCH / Grid.STEP), Color("#81928a"))
	for i in Grid.COUNT + 1:
		var col := RULE if i % 5 == 0 else Color("#2c464f")
		var x := ORIGIN.x + i * PITCH
		var y := ORIGIN.y + i * PITCH
		draw_line(Vector2(x, ORIGIN.y), Vector2(x, area.end.y), col, 1)
		draw_line(Vector2(ORIGIN.x, y), Vector2(area.end.x, y), col, 1)
		if i == Grid.COUNT:
			break
		for h in [ORIGIN.y - 10, area.end.y + 22]:
			_text(String.chr(65 + i), Vector2(x + PITCH / 2, h), 15, INK, true)
		for w in [ORIGIN.x - 19, area.end.x + 19]:
			_text(str(i + 1), Vector2(w, y + PITCH / 2 + 5), 15, INK, true)
	var focus := hovered if hovered != NONE else pin
	if focus != NONE:
		var box := _box(focus)
		draw_rect(Rect2(box.position.x, area.position.y, PITCH, WIDTH), Color(GOLD, 0.07))
		draw_rect(Rect2(area.position.x, box.position.y, WIDTH, PITCH), Color(GOLD, 0.07))
		draw_rect(box, Color(GOLD, 0.25))
		draw_rect(box, GOLD, false, 2)
	if pin != NONE:
		draw_rect(_box(pin).grow(-3), GOLD, false, 2)
	_key()
	if area.has_point(_map(at)):
		_arrow(_map(at), 13)


func _key() -> void:
	draw_line(Vector2(883, 38), Vector2(883, PAGE.y - 38), RULE)
	var x := 917.0
	_text("LANTERN QUARTER", Vector2(x, 65), 25, GOLD)
	_text("Stadtplan   /   25 × 25 m je Feld", Vector2(x, 96), 17, MUTED)
	draw_line(Vector2(x, 119), Vector2(1192, 119), RULE)
	var here := Grid.code(Grid.cell(at))
	_text("Standort", Vector2(x, 158), 17, JADE)
	_text(here if here != "–" else "Außerhalb", Vector2(x + 154, 158), 20, JADE)
	_text("Auswahl", Vector2(x, 192), 17, INK)
	_text(Grid.code(hovered), Vector2(x + 154, 192), 20, INK)
	_text("Markierung", Vector2(x, 226), 17, GOLD)
	_text(Grid.code(pin), Vector2(x + 154, 226), 20, GOLD)
	draw_line(Vector2(x, 252), Vector2(1192, 252), RULE)
	_text("GEBÄUDE", Vector2(x, 285), 15, MUTED)
	_text("FELD", Vector2(x + 221, 285), 15, MUTED)
	var i := 0
	for name in NAMES:
		var bounds := _buildings[i]
		i += 1
		if not bounds.has_area():
			continue
		var point := bounds.get_center()
		if name == "police":
			# The tower is just outside the chart. Mark its public landing instead.
			point = Vector2(District.APRON.x, District.APRON.z)
		var tone := GOLD if hovered != NONE and _box(hovered).has_point(_map(point)) else INK
		var y := 288.0 + i * 35
		_text("%02d" % i, Vector2(x, y), 15, MUTED)
		_text(NAMES[name], Vector2(x + 37, y), 18, tone)
		_text(Grid.code(Grid.cell(point)), Vector2(x + 224, y), 18, tone)
		draw_circle(_map(point), 13, PAPER, true, -1, true)
		_text(str(i), _map(point) + Vector2(0, 5), 15, tone, true)
	draw_line(Vector2(x, 688), Vector2(1192, 688), RULE)
	_text("Klick   ·   Feld markieren", Vector2(x, 707), 17, INK)
	_text("Rechtsklick   ·   Ziel löschen", Vector2(x, 739), 17, INK)
	_text("G  /  Esc   ·   Zurück zum Spiel", Vector2(x, 788), 17, GOLD)
