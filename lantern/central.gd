extends RefCounted
## CENTRAL in local metres. +Z points into the quarter. Only the original
## watch crown is scaled. The lift, railings, interiors and pads use metres.
const D = preload("res://lantern/plan.gd")
const Lift = preload("res://lantern/central_lift.gd")
const Police = preload("res://police/plan.gd")
const Searchlights = preload("res://police/actors/searchlights.gd")
const Rooms = preload("res://lantern/central_rooms.gd")
const Builder = preload("res://scripts/builder.gd")
const XZ := 0.375
const HEAD := Police.HALF_HEAD * XZ
const CORE := 11.0
const WING := 8.5
const PAD := 24.0
const DECKS := {3: [2], 4: [1, 3], 5: [0]}
const STONE := {
	"all": "#213038", "left": "#283a41", "right": "#26383e", "top": "#19262c", "bottom": "#10181d"
}
const IRON := {"all": "#10181d", "top": "#293b42"}
const EDGE := "#506971"
var b: Builder
var rooms := Rooms.new()


# Reuse CENTRAL's actual illuminated lettering, splayed soffit, aerials and dishes.
# Replace the sealed watch head and miniature parapet with a full-size gallery.
class Crown:
	extends "res://police/regions/top.gd"

	func build(builder) -> void:
		b = builder
		k = PKit.new(b)
		_setup_lights()
		_splay()
		_splay_hips()
		_head_edges()
		_name(0)
		_name(2)
		_roof()

	func _railing() -> void:
		pass

	func _trunks() -> void:
		pass  # Keep the walking circuit level around the radio block.


func build(house) -> void:
	b = house.new_builder(house, "Central")
	b.light = 0.0
	rooms.b = b
	_base()
	_tower()
	_watch(house)
	_shaft()
	b.commit()


# All floor slabs, including the radio roof, have the same continuous cab cut.
func _slab(w: float, d: float, low: float, high: float, shade = STONE) -> void:
	var half := Lift.SLOT.x / 2
	var back := Lift.DOOR - Lift.SLOT.y
	_floor(Vector3(-w, low, -d), Vector3(w, high, back), shade)
	_floor(Vector3(-w, low, Lift.DOOR), Vector3(w, high, d), shade)
	for s: float in [-1, 1]:
		_floor(Vector3(s * half, low, back), Vector3(s * w, high, Lift.DOOR), shade)


func _floor(a: Vector3, c: Vector3, shade) -> void:
	b.box(a, c, shade)
	# Back the large floor triangles with a continuous box for capsule sweeps.
	b.solid_between(a, c)


func _shaft() -> void:
	var spec := Lift.specification()
	spec.at.z = Lift.DOOR
	Lift.draw_slot(b, spec, "#233039")
	for i in Lift.LEVELS.size():
		var y: float = Lift.LEVELS[i]
		var h: float = [6, 8, 6, 6, 6, 6, 7, 4.2][i]
		for s: float in [-1, 1]:
			b.box(Vector3(s * Lift.SLOT.x / 2, y, -1.4), Vector3(s * 4, y + h, Lift.DOOR), STONE)
			b.box(Vector3(s * 3.92, y, 2), Vector3(s * 4, y + h, 2.04), EDGE)
		b.box(Vector3(-4, y, -1.5), Vector3(4, y + h, -1.4), IRON)
		b.box(Vector3(-1.8, y + 3.6, 1.94), Vector3(1.8, y + h, 2), IRON)
		rooms.lettering("LIFT", Vector3(2.85, y + 2.3, 2.02), 0.36)
		rooms.lettering("%02d" % i, Vector3(-2.87, y + 1.65, 2.02), 0.86)
		if i < Lift.LEVELS.size() - 1:
			# A dark backing across the front of the enclosed shaft between doors.
			b.box(Vector3(-1.8, y + h, 2), Vector3(1.8, Lift.LEVELS[i + 1], 2.1), IRON)
	b.box(Vector3(-4.2, spec.top, -1.5), Vector3(4.2, spec.top + 0.35, 2.2), STONE)


func _base() -> void:
	var lab: float = Lift.LEVELS[0]
	var stone := {"vgrad": [D.FLOOR, lab, "#10181d", "#263840"]}
	b.box(Vector3(-53, D.FLOOR, -16), Vector3(53, lab - 1, 16), stone)
	for x: float in [-52, -40, -26, -21, 21, 26, 40, 52]:
		for s: float in [-1, 1]:
			b.box(
				Vector3(x - 0.8, D.FLOOR, 16 * s),
				Vector3(x + 0.8, lab - 1, 16.8 * s),
				{"vgrad": [D.FLOOR, lab, "#10181d", "#344952"]}
			)
			b.box(
				Vector3(x - 0.55, lab - 76, 16.8 * s), Vector3(x + 0.55, lab - 8, 16.85 * s), IRON
			)
	_slab(53, 16, lab - 1, lab)
	for s: float in [-1, 1]:
		b.box(Vector3(s * 15, lab, -16), Vector3(s * 53, lab + 6, 16), STONE)
		b.box(Vector3(-15, lab, 15.6 * s), Vector3(15, lab + 6, 16 * s), STONE)
	_slab(53, 16, lab + 6, 0)
	rooms.laboratory(lab)
	# The entire front apron meets a wall except at the public door.
	_floor(Vector3(-26, -1.2, 16), Vector3(26, 0, 32), STONE)
	b.box(Vector3(-26, -0.29, 32), Vector3(26, -0.21, 32.06), EDGE)
	rooms.rail([Vector2(-26, 16), Vector2(-26, 32), Vector2(26, 32), Vector2(26, 16)], 0)
	b.box(Vector3(-53, 0, -16), Vector3(53, 8, -15.5), STONE)
	for s: float in [-1, 1]:
		b.box(Vector3(s * 52.5, 0, -16), Vector3(s * 53, 8, 16), STONE)
		b.box(Vector3(s * 3.5, 0, 15.5), Vector3(s * 53, 8, 16), STONE)
		for z: float in [-15.5, 3.0]:
			b.box(Vector3(s * 16, 0, z), Vector3(s * 16.65, 8, z + 12.5), STONE)
		b.box(Vector3(s * 16, 4.5, -3), Vector3(s * 16.65, 8, 3), IRON)
		for x: float in [7, 15, 29, 40, 51]:
			b.box(Vector3(s * (x - 0.6), 0, 16), Vector3(s * (x + 0.6), 9, 16.65), STONE)
		# The bureau opens onto both depot roofs. End the guards against
		# the two projecting wings at the front and back of the tower.
		rooms.rail(
			[
				Vector2(s * WING, -16),
				Vector2(s * 53, -16),
				Vector2(s * 53, 16),
				Vector2(s * WING, 16)
			],
			Lift.LEVELS[2]
		)
	b.box(Vector3(-3.5, 4.9, 15.5), Vector3(3.5, 8, 16), STONE)
	_slab(53, 16, 8, Lift.LEVELS[2])
	rooms.hall()


func _tower() -> void:
	# Continuous outer wings terminate in the four numbered bays. The open
	# storeys interrupt only the core and connect straight through to the pads.
	for face in 4:
		var level := 5 if face == 0 else (3 if face == 2 else 4)
		var y: float = Lift.LEVELS[level]
		_face_box(face, -WING, WING, CORE, 21, 8, y - 1, {"vgrad": [8, y, "#19262d", "#354951"]})
		for s: float in [-1, 1]:
			_face_box(
				face, s * 3, s * WING, 21, 21.6, 8, y - 1, {"vgrad": [8, y, "#24353c", "#40545c"]}
			)
			_face_box(face, s * 8.35, s * WING, 21.6, 21.63, 8, y - 1, EDGE)
			_face_box(face, s * 0.85, s * 1.55, 21, 21.06, 17, y - 5, IRON)
		rooms.strip(face, 21.08, y - 20, y - 7)
		_face_box(face, -WING, WING, CORE, PAD, y - 1, y, STONE)
		rooms.deck(face, y, CORE, WING, PAD)
	# The office belt directly above the hall.
	rooms.bureau(Lift.LEVELS[2])
	for i in range(2, 6):
		var y: float = Lift.LEVELS[i]
		var top: float = Lift.LEVELS[i + 1] if i < 5 else 238.0
		_slab(CORE, CORE, y + 6, top, {"vgrad": [y, top, "#1c2a30", "#32454e"]})
		for face in 4:
			# Walls along faces with no entry at this stop.
			var terrace := i == 2 and face in [1, 3]
			if terrace:
				# The two doorways occupy the 2.1 m between the side wing
				# and the inside face of the case-board wall (+Z).
				var side := 1.0 if face == 1 else -1.0
				b.box(
					Vector3(CORE * side, y, -CORE), Vector3((CORE - 0.4) * side, y + 6, WING), STONE
				)
				_face_box(face, -CORE, CORE, CORE - 0.4, CORE, y + 4.6, y + 6, IRON)
			elif face not in DECKS.get(i, []):
				_face_box(face, -CORE, CORE, CORE - 0.4, CORE, y, y + 6, STONE)
			else:
				for s: float in [-1, 1]:
					_face_box(face, s * 3.6, s * CORE, CORE - 0.55, CORE, y, y + 6, STONE)
				_face_box(face, -3.6, 3.6, CORE - 0.55, CORE, y + 4.6, y + 6, IRON)
			for s: float in [-1, 1]:
				var foot := y + 4.6 if terrace else y
				_face_box(face, 9.15 * s, 10.9 * s, CORE, CORE + 0.25, foot, top, STONE)
				_face_box(face, 10.8 * s, 10.9 * s, CORE + 0.25, CORE + 0.3, foot, top, EDGE)
		if i in DECKS:
			rooms.office(i, y)
	_slab(9.4, 9.4, 238, 290.1, STONE)
	for face in 4:
		_face_box(face, -2, 2, 9.4, 9.45, 238, 290.1, IRON)


func _face_box(
	f: int, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, shade
) -> void:
	var frame := Basis(Vector3.UP, f * PI / 2)
	b.box(frame * Vector3(x0, y0, z0), frame * Vector3(x1, y1, z1), shade)


func _watch(house) -> void:
	var crown := Node3D.new()
	crown.name = "Watch"
	house.add_child(crown)
	var roof: float = Lift.LEVELS[7]
	var watch: float = Lift.LEVELS[6]
	var sy := (roof - watch) / (Police.HEAD_H - Police.WATCH_SLOT_Y)
	crown.scale = Vector3(XZ, sy, XZ)
	crown.position.y = roof - Police.top_head_y1() * sy
	var shell = house.new_builder(crown, "Crown")
	Crown.new().build(shell)
	shell.commit()
	var lights := Searchlights.new()
	crown.add_child(lights)
	lights.setup(house, {})
	_slab(HEAD, HEAD, roof - Police.HEAD_H * sy, watch)
	_slab(HEAD, HEAD, watch + 7, roof, {"vgrad": [watch + 7, roof, "#283941", "#354953"]})
	for face in 4:
		var previous := -HEAD
		for x: float in [-18.9, -11, -4, 4, 11, 18.9]:
			var w := HEAD - 18.9 if absf(x) > 18 else 0.48
			_face_box(face, x - w, x + w, HEAD - 1.4, HEAD, watch, watch + 7, STONE)
			if x - w > previous + 0.01:
				rooms.rail(
					[Vector2(previous, HEAD), Vector2(x - w, HEAD)],
					watch,
					Basis(Vector3.UP, face * PI / 2)
				)
			previous = x + w
	rooms.rail(
		[
			Vector2(-HEAD, -HEAD),
			Vector2(HEAD, -HEAD),
			Vector2(HEAD, HEAD),
			Vector2(-HEAD, HEAD),
			Vector2(-HEAD, -HEAD)
		],
		roof
	)
	rooms.dispatch(watch)
