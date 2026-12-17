extends RefCounted
## Terrace furniture at pedestrian scale. Positions are floor points in the builder's
## X/Y/Z frame. Benches and stalls face +Z at yaw zero.

const Letters = preload("res://press/letters.gd")
const Paint = preload("res://tower/paint.gd")
const District = preload("res://lantern/plan.gd")
const NpcWalker = preload("res://scripts/actors/npc_walker.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Npc = preload("res://scripts/actors/npc_rig.gd")
const Wardrobe = preload("res://scripts/actors/wardrobe.gd")
const Evening = preload("res://scripts/actors/evening_rig.gd")
const Shim = preload("res://foot/shim.gd")

const IRON := {"all": "#101a20", "left": "#18262b", "right": "#1b2b30", "top": "#273940"}
const STONE := {"all": "#213036", "left": "#19262c", "right": "#293b42", "top": "#32484f"}
const RIM := "#46606a"
const AMBER := Color("#f2a04e")
const STREET_LOOK := {"street": true, "detail": 3, "skin": "#807165", "hand": "#211e1b"}


## A painted contact shadow attached at the shoes, including on moving rigs.
static func footprint(world, figure: Node3D) -> void:
	var b = world.new_builder(figure, "footprint")
	var core := Color("#060e12", 0.72)
	var edge := Color("#060e12", 0.0)
	var c := Vector3(0, 0.019, 0)
	for i in 16:
		var a := i * TAU / 16
		var d := (i + 1) * TAU / 16
		var p := c + Vector3(cos(a) * 0.44, 0, sin(a) * 0.37)
		var q := c + Vector3(cos(d) * 0.44, 0, sin(d) * 0.37)
		b.overlay_poly(PackedVector3Array([c, p, q]), [core, edge, edge])
	b.commit()


## Build both caps in the object's frame, including the tilt of the papers.
func _box(b, frame: Transform3D, centre: Vector3, size: Vector3, shade) -> void:
	var c := frame * centre
	var w := frame.basis.x * (size.x * 0.5)
	var h := frame.basis.y * (size.y * 0.5)
	var d := frame.basis.z * (size.z * 0.5)
	var a := c + d
	var z := c - d
	b.loft(PackedVector3Array([a - w - h, a + w - h, a + w + h, a - w + h]),
		PackedVector3Array([z - w - h, z + w - h, z + w + h, z - w + h]), shade)


func lamp(b, p: Vector3) -> void:
	# Stepped cap and vertical bronze fins around a single tall amber lantern.
	b.post(p, 0.12, 0.44, IRON)
	b.post(p + Vector3.UP * 0.12, 0.46, 0.26, STONE)
	b.post(p + Vector3.UP * 0.58, 0.05, 0.29, RIM)
	b.post(p + Vector3.UP * 0.63, 1.57, 0.115,
		{"vgrad": [p.y + 1.3, p.y + 2.2, "#132126", "#815335"]})
	b.post(p + Vector3.UP * 2.2, 0.10, 0.31, {"all": "#452d20", "top": "#b67740"})
	b.post(p + Vector3.UP * 2.30, 0.66, 0.28,
		{"vgrad": [p.y + 2.30, p.y + 2.96, "#ffd89e", "#d18c48"]})
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.post(p + Vector3(sx * 0.14, 2.30, sz * 0.14), 0.66, 0.032, "#432f25")
	b.post(p + Vector3.UP * 2.96, 0.08, 0.44, {"all": "#192125", "bottom": "#b17440"})
	b.post(p + Vector3.UP * 3.04, 0.11, 0.23, IRON)
	var centre := p + Vector3.UP * 2.61
	b.glow(centre, 0.93, AMBER, 0.26, 2.6, 1.0, 0.81, 1.28)
	for direction in [Vector3.LEFT, Vector3.RIGHT]:
		b.glow(centre + direction * 0.16, 0.7, AMBER, 0.12, 2.2)
	# A short streak in the paving, kept inside the 1 m margin at exposed edges.
	var wash := Paint.segment(p + Vector3(-0.25, 0.38, 0), p + Vector3(0.25, 0.38, 0),
		0.80, 0.40, AMBER)
	wash.d0 = 0.50
	Paint.spill(b, p - Vector3(0.96, 0, 0.72), Vector3.RIGHT * 1.92, Vector3.BACK * 1.44,
		10, 8, Vector3.UP, [wash], 0.013)
	b.solid_box(p + Vector3.UP * 0.29, Vector3(0.44, 0.58, 0.44))
	b.solid_box(p + Vector3.UP * 1.39, Vector3(0.115, 1.62, 0.115))
	b.solid_box(p + Vector3.UP * 2.675, Vector3(0.32, 0.95, 0.32))


func directions(b, lamp_base: Vector3) -> void:
	# Eye-level wayfinding on the far bridge lamp. Both arrows point along X.
	var p := lamp_base + Vector3(0, 1.99, 0.11)
	b.box(p - Vector3(1.63, 0.17, 0.06), p + Vector3(1.63, 0.17, 0.06), "#93683d")
	b.box(p - Vector3(1.6, 0.144, 0.066), p + Vector3(1.6, 0.144, 0.066), "#101b22")
	b.solid_box(p, Vector3(3.26, 0.34, 0.132))
	for side: float in [-1, 1]:
		var base := p + Vector3(0.7 * side, -0.105, 0.07)
		Letters.emit(b, "CASINO" if side < 0 else "VALMONT", base, Vector3.BACK, 0.21, "#ffd190")
		var tip := p + Vector3(side * 1.52, 0, 0.075)
		for dy: float in [-0.082, 0.082]:
			b.beam(tip, tip + Vector3(-side * 0.125, dy, 0), 0.023, 0.023, "#ffd190")


func bench(b, p: Vector3, yaw: float) -> void:
	var frame := Transform3D(Basis(Vector3.UP, yaw), p)
	for side in [-1, 1]:
		_box(b, frame, Vector3(side * 1.05, 0.29, 0), Vector3(0.20, 0.58, 0.7), IRON)
		_box(b, frame, Vector3(side * 1.05, 0.59, 0), Vector3(0.20, 0.02, 0.7), RIM)
	_box(b, frame, Vector3(0, 0.40, 0.04), Vector3(1.9, 0.13, 0.57), STONE)
	_box(b, frame, Vector3(0, 0.65, -0.29), Vector3(1.9, 0.46, 0.12), IRON)
	_box(b, frame, Vector3(0, 0.89, -0.29), Vector3(1.9, 0.02, 0.12), RIM)
	b.solid_box(frame * Vector3(0, 0.24, 0), Vector3(2.30, 0.48, 0.70), frame.basis)
	b.solid_box(frame * Vector3(0, 0.69, -0.29), Vector3(1.90, 0.42, 0.12), frame.basis)


func planter(b, p: Vector3) -> void:
	b.post(p, 0.10, 1.10, IRON)
	b.post(p + Vector3.UP * 0.10, 0.51, 0.98, STONE)
	b.post(p + Vector3.UP * 0.61, 0.06, 1.10, RIM)
	b.post(p + Vector3.UP * 0.67, 0.025, 0.97, "#0b1518")
	b.post(p + Vector3.UP * 0.69, 1.98, 0.10, IRON)
	# Three overlapping, solid, clipped crowns keep the tree legible against haze.
	for side in [-1, 1]:
		var tip := p + Vector3(0.46 * side, 2.14 + 0.12 * side, 0.12 * side)
		b.beam(p + Vector3.UP * 1.44, tip, 0.063, 0.068, IRON)
		_crown(b, tip, 0.44, 0.62, "#172d2d")
	_crown(b, p + Vector3(0.0, 2.60, -0.13), 0.61, 0.80, "#1c3435")
	b.solid_box(p + Vector3.UP * 0.345, Vector3(1.10, 0.69, 1.10))
	b.solid_box(p + Vector3.UP * 1.68, Vector3(0.10, 1.98, 0.10))


func _crown(b, c: Vector3, radius: float, height: float, colour: String) -> void:
	var previous := PackedVector3Array()
	var shade := {"vgrad": [c.y - height, c.y + height, "#0a1519", colour]}
	for section in [Vector2(-1, 0.35), Vector2(-0.35, 1), Vector2(0.45, 0.91), Vector2(1, 0.27)]:
		var ring := PackedVector3Array()
		for j in 8:
			var a := j * TAU / 8.0
			ring.append(c + Vector3(cos(a) * section.y * radius, section.x * height,
				sin(a) * section.y * radius))
		if previous.is_empty():
			b.poly(ring, shade, Vector3.DOWN)
		else:
			b.loft(previous, ring, shade, false)
		previous = ring
	b.poly(previous, shade, Vector3.UP)


func _people(b) -> Shim:
	if OS.get_cmdline_user_args().has("--no-figures") or b.mats.is_empty():
		return null
	# Give the street its own rim material so the detective's key stays untouched.
	var people := b.root.get_node_or_null("StreetPeople") as Shim
	if people == null:
		people = Shim.new()
		people.name = "StreetPeople"
		people.mats = b.mats.duplicate()
		people.mats.erase("person")
		b.root.add_child(people)
		var rim := PersonRig.person_material(people)
		rim.set_shader_parameter("key_dir", Vector3(-0.45, 0.62, -0.64))
		rim.set_shader_parameter("key_edge", 0.58)
		rim.set_shader_parameter("lit_add", Vector3(0.19, 0.10, 0.045))
	return people


func _figure(people: Shim, index: int) -> Npc:
	# Use the studio's outfit numbers for the guests. The kiosk has its own attendant.
	var rig: Npc
	if index < 0:
		rig = Npc.new()
		rig.setup_outfit(people, {"detail": 1, "coat": "#141b20", "hat": "#10171b",
			"skin": "#241d1c", "hand": "#211e1b", "trousers": "#11181b"}, Npc.CHELSEA, Npc.WALNUT)
	elif index < Wardrobe.SUITS.size():
		rig = Wardrobe.new()
		rig.setup_suit(people, STREET_LOOK, index)
	else:
		rig = Evening.new()
		rig.setup_guest(people, STREET_LOOK, index - Wardrobe.SUITS.size())
	rig.name = "Attendant" if index < 0 else "Guest%02d" % (index + 1)
	footprint(people, rig)
	return rig


func person(b, p: Vector3, yaw: float, index: int) -> void:
	var people := _people(b)
	if people == null:
		return
	var rig := _figure(people, index)
	rig.position = p
	rig.rotation.y = yaw
	people.add_child(rig)


func pedestrians(b) -> void:
	var people := _people(b)
	if people == null:
		return
	# Separate lanes down the bridge and across the newspaper court.
	_walk(people, Vector3(-5.35, 0, 4), Vector3(-5.35, 0, -23.8), 12, 1.32, 8)
	_walk(people, Vector3(-7.20, 0, -23.8), Vector3(-7.20, 0, 4), 6, 0.94, 13)
	_walk(people, Vector3(District.CASINO + 1, 0, District.AXIS - 1.5),
		Vector3(-2, 0, District.AXIS - 1.5), 6, 1.12, 5)
	_walk(people, Vector3(District.VALMONT - 1, 0, District.AXIS + 1.45),
		Vector3(12, 0, District.AXIS + 1.45), 12, 1.47, 3)
	_walk(people, Vector3(12, 0, District.AXIS - 1.35),
		Vector3(District.VALMONT - 1, 0, District.AXIS - 1.35), 9, 0.98, 11)


func _walk(people: Shim, a: Vector3, c: Vector3, offset: float, speed: float, index: int) -> void:
	var pedestrian := NpcWalker.new()
	people.add_child(pedestrian)
	var rig := _figure(people, index)
	var stride := rig.scale.y * float(rig.cfg.get("stride", 1.0))
	pedestrian.setup_walker(rig, PackedVector3Array([a, c]), offset, 1.0,
		{"speed": speed, "pause_start": 3.5, "pause_end": 2.2, "stride": stride})


func kiosk(b, p: Vector3, yaw: float) -> void:
	var frame := Transform3D(Basis(Vector3.UP, yaw), p)
	var right := frame.basis.x
	var front := frame.basis.z
	# Recessed, open stall with an attendant silhouetted against the backlight.
	_box(b, frame, Vector3(0, 1.22, -1.03), Vector3(3.64, 2.44, 0.18), IRON)
	_box(b, frame, Vector3(0, 1.51, -0.91), Vector3(3.42, 1.72, 0.06),
		{"vgrad": [p.y + 0.65, p.y + 2.37, "#ffc579", "#89522f"]})
	for side in [-1, 1]:
		_box(b, frame, Vector3(side * 0.80, 1.51, -0.86), Vector3(0.048, 1.72, 0.05), "#4d3327")
		_box(b, frame, Vector3(side * 1.72, 1.22, -0.01), Vector3(0.20, 2.44, 1.86), STONE)
		_box(b, frame, Vector3(side * 1.61, 1.65, 0), Vector3(0.03, 1.54, 1.85),
			{"vgrad": [p.y + 0.9, p.y + 2.42, "#533624", "#ca884e"]})
		_box(b, frame, Vector3(side * 1.72, 1.64, 0.94), Vector3(0.046, 1.48, 0.04), "#c27b3e")
	person(b, frame * Vector3(0.58, 0, -0.18), yaw - 0.24, -1)
	_box(b, frame, Vector3(0, 0.45, 0.58), Vector3(3.58, 0.9, 0.84), IRON)
	_box(b, frame, Vector3(0, 0.93, 0.65), Vector3(3.78, 0.10, 1.0),
		{"all": "#402f27", "top": "#b47b4b", "bottom": "#132128"})
	_box(b, frame, Vector3(0, 0.79, 1.01), Vector3(3.5, 0.024, 0.026), "#835935")
	# A row of folded broadsheets with a masthead and picture in silhouette.
	for i in 3:
		var paper := frame.translated_local(Vector3(-1.22 + 0.50 * i, 1.20, 0.73))
		paper = paper.rotated_local(Vector3.RIGHT, -0.36)
		_box(b, paper, Vector3.ZERO, Vector3(0.435, 0.52, 0.06), "#d4a671")
		_box(b, paper, Vector3(0, 0.17, 0.034), Vector3(0.36, 0.065, 0.012), "#584234")
		_box(b, paper, Vector3(-0.074, -0.018, 0.034), Vector3(0.21, 0.205, 0.012), "#8f6546")
	_box(b, frame, Vector3(0, 1.015, 0.93), Vector3(3.20, 0.1, 0.05), "#523729")
	_box(b, frame, Vector3(0, 2.44, 0), Vector3(4, 0.16, 2.4),
		{"all": "#25333b", "bottom": "#925b34", "top": "#10181d"})
	_box(b, frame, Vector3(0, 2.35, 0.86), Vector3(3.18, 0.04, 0.18), "#ffd595")
	_box(b, frame, Vector3(0, 2.85, 0), Vector3(3.76, 0.66, 2.02), IRON)
	_box(b, frame, Vector3(0, 3.21, 0), Vector3(3.93, 0.06, 2.18), STONE)
	_box(b, frame, Vector3(0, 3.295, 0), Vector3(2.64, 0.11, 1.66), IRON)
	Letters.emit(b, "COURIER", frame * Vector3(0, 2.625, 1.024), front, 0.45,
		Color("#ffc981"), {"track": 0.27, "depth": 0.024, "side": Color("#945b37")})
	var source := Paint.segment(p + front * 1.04 + Vector3.UP * 1.55 - right * 1.2,
		p + front * 1.04 + Vector3.UP * 1.55 + right * 1.2, 2.22, 1.18, AMBER)
	source.d0 = 1.26
	Paint.spill(b, frame * Vector3(-2.8, 0, 0.88), right * 5.6, front * 2.52,
		18, 10, Vector3.UP, [source], 0.012)
	b.solid_box(frame * Vector3(0, 1.18, -0.06), Vector3(3.64, 2.36, 2.12), frame.basis)
	b.solid_box(frame * Vector3(0, 2.44, 0), Vector3(4, 0.16, 2.4), frame.basis)
	b.solid_box(frame * Vector3(0, 2.88, 0), Vector3(3.76, 0.72, 2.02), frame.basis)
	b.solid_box(frame * Vector3(0, 3.295, 0), Vector3(2.64, 0.11, 1.66), frame.basis)
