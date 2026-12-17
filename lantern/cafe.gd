extends RefCounted
## CAFE LUNE. The terrace supplies the floor. The front is at z = 0, facing +Z.
## The public aisle in front of the counter continues down both sides of the bar.

const Letters = preload("res://press/letters.gd")
const Paint = preload("res://tower/paint.gd")
const Person = preload("res://scripts/actors/person_rig.gd")
const Npc = preload("res://scripts/actors/npc_rig.gd")
const Shim = preload("res://foot/shim.gd")
const Street = preload("res://lantern/street.gd")

const WALL := {"all": "#19262d", "left": "#203039", "right": "#22353c",
	"top": "#0f171d", "vmul": [0.0, 5.0, 0.63, 1.12]}
const DEEP := Color("#0c1319")
const EDGE := Color("#475d63")
const AMBER := Color("#f2a04e")
const HOT := Color("#ffd08a")
const LAMPS := [-3.45, -1.15, 1.15, 3.45]
const STOOLS := [-3.35, -1.65, 1.65, 3.35]

var b
var sources: Array = []


func build(builder) -> void:
	b = builder
	var old_light: float = b.light
	b.light = 0.0
	# The back bar lights the room. A concealed strip washes the pavement under the canopy.
	sources = [
		Paint.segment(Vector3(-4.4, 1.7, -5.58), Vector3(4.4, 1.7, -5.58), 6.2, 1.25, AMBER),
		Paint.segment(Vector3(-4.6, 2.1, 0.3), Vector3(4.6, 2.1, 0.3), 7.0, 0.56, AMBER),
		Paint.segment(Vector3(-3.9, 0.85, -3.08), Vector3(3.9, 0.85, -3.08), 2.6, 0.75, AMBER),
	]
	sources[1].d0 = 2.1
	for x in LAMPS:
		sources.append(Paint.point(Vector3(x, 2.31, -3.4), 4.1, 1.05, AMBER))
		_pendant(x)
	for s in [-1.0, 1.0]:
		sources.append(Paint.segment(Vector3(s * 5.47, 0.7, 0.08), Vector3(s * 5.47, 3.1, 0.08), 2.2, 0.5, AMBER))
	_room()
	_marquee()
	_counter()
	_people()
	# Feather the glow at the side walls so it ends naturally beside the planters.
	var first: int = b.glowbuf.verts.size()
	Paint.spill(b, Vector3(-5.96, 0, -5.74), Vector3(11.92, 0, 0), Vector3(0, 0, 12.64),
		40, 42, Vector3.UP, sources, 0.012)
	for i in range(first, b.glowbuf.verts.size()):
		var point: Vector3 = b.glowbuf.verts[i]
		if point.z > 0.0:
			b.glowbuf.colors[i].a *= 1.0 - smoothstep(4.3, 5.95, absf(point.x))
	b.light = old_light


func _stone(p: Vector3, n: Vector3) -> Color:
	var base := DEEP.lerp(Color("#273940"), clampf(p.y / 5.0, 0.0, 1.0))
	return Paint.shade(base, 1.0, sources, p, n)


func _solid(a: Vector3, c: Vector3, shade) -> void:
	b.box(a, c, shade)
	b.solid_between(a, c)


func _room() -> void:
	_solid(Vector3(-6, 0, -6), Vector3(6, 4.35, -5.75), WALL)
	_solid(Vector3(-6, 4.35, -6), Vector3(6, 4.9, 0), WALL)
	Paint.spill(b, Vector3(-5.7, 4.35, -5.75), Vector3(11.4, 0, 0), Vector3(0, 0, 5.75),
		22, 12, Vector3.DOWN, sources, 0.01)
	for s in [-1.0, 1.0]:
		_solid(Vector3(s * 6.0, 0, -5.75), Vector3(s * 5.7, 4.35, 0), WALL)
		Paint.spill(b, Vector3(s * 5.7, 0, -5.75), Vector3(0, 0, 5.75), Vector3(0, 4.35, 0),
			18, 12, Vector3.LEFT * s, sources, 0.01)
		# Two lit piers frame the opening, with the pavement continuous from the street.
		_solid(Vector3(s * 5.7, 0, -0.85), Vector3(s * 5.02, 4.35, 0), _stone)
		_solid(Vector3(s * 5.82, 0, -0.94), Vector3(s * 4.95, 0.54, 0.04), _stone)
		b.box(Vector3(s * 5.41, 0.7, 0), Vector3(s * 5.53, 3.1, 0.03), HOT)
		b.glow(Vector3(s * 5.47, 1.9, 0.045), 0.61, AMBER, 0.21, 2.5, 1.0, 1.0, 3.0)
		# Amber rear panel with a single high transom.
		var x: float = 2.98 * s
		b.box(Vector3(x - 2.23, 0, -5.75), Vector3(x + 2.23, 3.75, -5.67), _stone)
		b.window(Vector3(x - 2.1, 1.0, -5.66), Vector3(x + 2.1, 1.0, -5.66),
			Vector3(x + 2.1, 3.6, -5.66), Vector3(x - 2.1, 3.6, -5.66),
			{"color": "#cf8b48", "cols": 4, "bar": 0.018, "bottom_boost": 0.31, "top_dim": 0.38})
		b.box(Vector3(x - 2.11, 2.98, -5.67), Vector3(x + 2.11, 3.025, -5.61), DEEP)
		_solid(Vector3(x - 2.24, 0, -5.67), Vector3(x + 2.24, 1.0, -5.27), _stone)
	_clock()


func _marquee() -> void:
	# Wrap the marquee around clipped corners. The name sits on the leading edge,
	# so it remains visible from the street even at a shallow viewing angle.
	var plan := [Vector2(-6, 0), Vector2(-6, -0.95), Vector2(-5.22, -1.65),
		Vector2(5.22, -1.65), Vector2(6, -0.95), Vector2(6, 0)]
	b.prism_y(plan, 3.65, 4.9, WALL)
	b.box(Vector3(-5.7, 3.65, -0.88), Vector3(5.7, 4.35, 0), _stone)
	b.box(Vector3(-4.6, 3.625, 0.58), Vector3(4.6, 3.65, 0.75), HOT)
	for y in [3.73, 4.79]:
		b.box(Vector3(-5.19, y, 1.65), Vector3(5.19, y + 0.035, 1.665), "#b17a44")
	Letters.emit(b, "CAFE LUNE", Vector3(0, 3.94, 1.66), Vector3.BACK, 0.68, HOT,
		{"track": 0.34, "stroke": 0.107, "depth": 0.025, "side": "#99572d"})
	b.glow(Vector3(0, 4.28, 1.69), 1.08, AMBER, 0.07, 2.0, 1.0, 4.8, 0.77)
	for s in [-1.0, 1.0]:
		for i in 3:
			var y := 4.28 + (i - 1) * 0.105
			b.box(Vector3(s * 3.28, y, 1.65), Vector3(s * (4.74 - 0.26 * i), y + 0.026, 1.67), AMBER)
	# One stepped silhouette with a fan of narrow amber leaves.
	for i in 3:
		var w := 2.45 - 0.66 * i
		b.box(Vector3(-w, 4.9, 0.21 - 0.10 * i), Vector3(w, 5.43 + 0.53 * i, 1.41 + 0.06 * i), WALL)
	for i in range(-4, 5):
		var x := i * 0.415
		var y := 6.31 - absf(i) * 0.29
		b.prism_z([Vector2(x * 0.2 - 0.015, 4.91), Vector2(x - 0.07, y),
			Vector2(x + 0.07, y), Vector2(x * 0.2 + 0.015, 4.91)], -1.56, -1.4,
			{"all": "#93562f", "front": AMBER, "vmul": [4.9, 6.3, 0.69, 1.12]})
	b.glow(Vector3(0, 5.32, 1.58), 1.25, AMBER, 0.11, 2.5, 1.0, 1.6, 1.0)


func _clock() -> void:
	var c := Vector3(0, 2.57, -5.65)
	for i in 2:
		var rim := PackedVector2Array()
		for j in 36:
			rim.append(Vector2(c.x, c.y) + Vector2.from_angle(j * TAU / 36) * (0.62 - 0.075 * i))
		b.prism_z(rim, 5.61 - 0.02 * i, 5.75, HOT if i == 1 else EDGE)
	c.z = -5.57
	for i in 12:
		var dir := Vector3(sin(i * TAU / 12), cos(i * TAU / 12), 0)
		b.beam(c + dir * 0.43, c + dir * 0.51, 0.024, 0.024, DEEP)
	for tip in [Vector3(-0.25, 0.15, 0), Vector3(0.2, 0.33, 0)]:
		b.beam(c, c + tip, 0.036, 0.036, DEEP)
	b.glow(c, 1.25, AMBER, 0.16, 2.0)


func _disc(x: float, z: float, y0: float, y1: float, radius: float, shade) -> void:
	var plan := PackedVector2Array()
	for i in 16:
		plan.append(Vector2(x, -z) + Vector2.from_angle(i * TAU / 16) * radius)
	b.prism_y(plan, y0, y1, shade)


func _pendant(x: float) -> void:
	var z := -3.4
	b.post(Vector3(x, 2.71, z), 1.64, 0.035, DEEP)
	_disc(x, z, 2.67, 2.75, 0.24, DEEP)
	_disc(x, z, 2.20, 2.67, 0.215, {"vgrad": [2.2, 2.67, HOT, "#d28740"]})
	_disc(x, z, 2.15, 2.20, 0.245, "#89522f")
	_disc(x, z, 2.04, 2.15, 0.13, HOT)
	b.glow(Vector3(x, 2.34, z + 0.25), 0.89, AMBER, 0.28, 2.35)


func _counter() -> void:
	_solid(Vector3(-4.17, 0, -3.82), Vector3(4.17, 0.90, -3.18), _stone)
	_solid(Vector3(-4.27, 0.9, -3.94), Vector3(4.27, 1.0, -3.0), _stone)
	b.box(Vector3(-4.14, 0.84, -3.18), Vector3(4.14, 0.886, -3.15), "#cb8043")
	b.box(Vector3(-4.27, 0.95, -3.0), Vector3(4.27, 0.985, -2.985), "#dd9652")
	Paint.spill(b, Vector3(-4.27, 1.0, -3.94), Vector3(8.54, 0, 0), Vector3(0, 0, 0.94),
		24, 3, Vector3.UP, sources, 0.006)
	for x in STOOLS:
		_disc(x, -2.46, 0, 0.055, 0.24, DEEP)
		_disc(x, -2.46, 0.055, 0.59, 0.055, _stone)
		_disc(x, -2.46, 0.56, 0.59, 0.235, "#9d6742")
		_disc(x, -2.46, 0.59, 0.68, 0.25, DEEP)
		b.solid_box(Vector3(x, 0.34, -2.46), Vector3(0.48, 0.68, 0.48))
	# Cup and saucer at the occupied seat.
	_disc(STOOLS[1] + 0.22, -3.17, 1.0, 1.018, 0.10, "#bf9465")
	_disc(STOOLS[1] + 0.22, -3.17, 1.018, 1.12, 0.056, "#f1bc80")


func _people() -> void:
	if b.mats.is_empty() or OS.get_cmdline_user_args().has("--no-figures"):
		return
	var room := Shim.new()
	room.name = "NightShift"
	# Keep the stronger rim local to the two backlit silhouettes.
	room.mats = b.mats.duplicate()
	room.mats.erase("person")
	var rim := Person.person_material(room)
	rim.set_shader_parameter("key_dir", Vector3(-0.42, 0.36, -0.92))
	rim.set_shader_parameter("key_edge", 0.24)
	rim.set_shader_parameter("lit_add", Vector3(0.25, 0.13, 0.045))
	b.root.add_child(room)
	for seated in [true, false]:
		var rig := Npc.new()
		rig.name = "Customer" if seated else "Barista"
		room.add_child(rig)
		var look := {"detail": 2, "coat": "#1c2429", "skin": "#463b34", "elbow": 50.0}
		if seated:
			look.merge({"seat_h": 0.68, "lean": 12.0, "arm_fwd": 25.0, "head_yaw": -21.0})
			rig.setup(room, look)
			rig.position = Vector3(STOOLS[1], 0, -2.46)
			rig.rotation.y = PI - 0.18
			rig.pose_sit(0.0)
		else:
			rig.setup_outfit(room, look, Npc.OXFORD, Npc.INK)
			# Leave 0.79 m clear between the attendant and the rear worktop.
			rig.position = Vector3(1.13, 0, -4.25)
			rig.rotation.y = -0.72
			Street.footprint(room, rig)
		b.solid_box(rig.position + Vector3.UP * 0.78, Vector3(0.5, 1.56, 0.46))
