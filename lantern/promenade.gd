extends RefCounted
## Two small forecourts and a circuit with a level crossing and a stepped return.
## Rects are X/Z. Both stair openings and both ends of each bridge are cut from
## the court boundary below. The visible railing and its blocker share one edge.
const D = preload("res://lantern/plan.gd")
const Frontage = preload("res://lantern/frontage.gd")
const Skyline = preload("res://lantern/skyline.gd")
const Builder = preload("res://scripts/builder.gd")
const Street = preload("res://lantern/street.gd")
const Cafe = preload("res://lantern/cafe.gd")
const Shim = preload("res://openworld/lots/kreuzung/world_shim.gd")
const Store = preload("res://station/plan.gd")
const Press = preload("res://press/plan.gd")
const Paint = preload("res://tower/paint.gd")
const STONE := {"all": "#19262c", "top": "#19252b", "bottom": "#0d151a", "left": "#1e2b30"}
const IRON := {"all": "#0a1319", "top": "#415157"}
const RIM := "#45565b"
const BRASS := "#806141"
const HEIGHT := 3.6
const LEVEL := Rect2(-9, -19, 5, 19)
const BALCONY := Rect2(14, -12, 11, 5)
const STAIRS := Vector2(14, 18)
const SOUTH := Rect2(-21, 0, 41, D.STORE)
const NORTH := Rect2(-20, D.PRESS, 40, LEVEL.position.y - D.PRESS)
const NEWS_HW := Press.DOORSTEP_W * D.PRESS_SCALE * 0.5
const NEWS_BACK := D.PRESS - Press.DOORSTEP_OUT * D.PRESS_SCALE
const ARCADE_HW := Frontage.ARCADE_HALF * D.STORE_SCALE
const ARCADE_BACK := D.STORE + (Store.ARCH_FRONT + 0.1 - Store.INNER_BACK) * D.STORE_SCALE
var b: Builder
var street := Street.new()
var posts := {}
var decks: Array[AABB] = []
var stair_runs: Array[Rect2] = []


func build(parent) -> void:
	parent.registry["lantern_decks"] = decks
	parent.registry["lantern_stairs"] = stair_runs
	var node := Shim.new()
	node.name = "Walk"
	node.mats = parent.mats
	parent.root.add_child(node)
	b = node.new_builder(node, "walk")
	b.light = 0.0
	_deck(SOUTH, 0, 1.55)
	_deck(NORTH, 0, 1.55)
	_deck(LEVEL, 0, 0.72)
	_deck(BALCONY, HEIGHT, 0.68)
	# Meridian's existing arcade continues off the south edge under the arches.
	# Its two short exposed returns end at the outer cheek walls.
	for side in [-1, 1]:
		var edge := float(side) * ARCADE_HW
		var inner := SOUTH.position.x if side < 0 else SOUTH.end.x
		_line(edge, D.STORE, inner, D.STORE)
		_line(edge, D.STORE, edge, ARCADE_BACK)
		_line(side * NEWS_HW, NEWS_BACK, side * NEWS_HW, D.PRESS)
		_line(side * NEWS_HW, D.PRESS, side * NORTH.end.x, D.PRESS)
		var x := NORTH.position.x if side < 0 else NORTH.end.x
		var door := D.CASINO if side < 0 else D.VALMONT
		_deck(Rect2(minf(x, door), D.AXIS - D.GATE, absf(x - door), D.GATE * 2), 0, 0.90)
		_line(x, D.PRESS, x, D.AXIS - D.GATE)
		_line(x, D.AXIS + D.GATE, x, NORTH.end.y)
		for s in [-1, 1]:
			var z := D.AXIS + float(s) * D.GATE
			_line(x, z, door, z)
		_arch(Vector3(x, 0, D.AXIS), Vector3(door, 0, D.AXIS), D.GATE)
		_threshold(door, -float(side))
	# No rail behind the cafe wall. It runs from z=2 to 14 on the west boundary.
	_line(SOUTH.position.x, 0, SOUTH.position.x, D.CAFE.z - 6)
	_line(SOUTH.position.x, D.CAFE.z + 6, SOUTH.position.x, D.STORE)
	_line(SOUTH.end.x, 0, SOUTH.end.x, D.STORE)
	for court in [SOUTH, NORTH]:
		var z: float = court.position.y if court == SOUTH else court.end.y
		_line(court.position.x, z, LEVEL.position.x, z)
		_line(LEVEL.end.x, z, STAIRS.x, z)
		_line(STAIRS.y, z, court.end.x, z)
	for x in [LEVEL.position.x, LEVEL.end.x]:
		_line(x, LEVEL.position.y, x, LEVEL.end.y)
	_arch(Vector3(LEVEL.get_center().x, 0, LEVEL.position.y), Vector3(LEVEL.get_center().x, 0, 0), LEVEL.size.x * 0.5)
	_stair(0, BALCONY.end.y)
	_stair(NORTH.end.y, BALCONY.position.y)
	for z in [BALCONY.position.y, BALCONY.end.y]:
		_line(STAIRS.y, z, BALCONY.end.x, z, HEIGHT)
	for x in [BALCONY.position.x, BALCONY.end.x]:
		_line(x, BALCONY.position.y, x, BALCONY.end.y, HEIGHT)
	_supports()
	_furnish()
	b.commit()
	var cafe := Node3D.new()
	cafe.name = "CafeLune"
	node.add_child(cafe)
	cafe.position = D.CAFE
	cafe.rotation.y = PI / 2
	var front := node.new_builder(cafe, "cafe")
	Cafe.new().build(front)
	front.commit()
	# The capsule uses smooth ramps and solid barriers. Flight sees the real steps,
	# overhangs, furnishings, supports and café roof from every approach.
	Skyline.solid(node, Skyline.FLIGHT)


func _deck(r: Rect2, y: float, thickness: float) -> void:
	var a := Vector3(r.position.x, y - thickness, r.position.y)
	var c := Vector3(r.end.x, y, r.end.y)
	decks.append(AABB(a, c - a))
	b.box(a, c, STONE)
	b.solid_between(a, c)
	b.box(a - Vector3(0.035, -thickness + 0.18, 0.035), c + Vector3(0.035, -0.12, 0.035), RIM)
	b.box(a + Vector3(0.13, -0.18, 0.13), c - Vector3(0.13, thickness, 0.13), "#10191f")
	# Shallow inlaid border and stagger-free paving at pedestrian scale.
	for side in [0.44, 0.53]:
		for x in [r.position.x + side, r.end.x - side]:
			b.box(Vector3(x, y, a.z + side), Vector3(x + 0.025, y + 0.004, c.z - side), "#495151")
		for z in [r.position.y + side, r.end.y - side]:
			b.box(Vector3(a.x + side, y, z), Vector3(c.x - side, y + 0.004, z + 0.025), "#495151")
	for x in range(ceili((a.x + 0.6) / 2), ceili((c.x - 0.6) / 2)):
		b.box(Vector3(x * 2.0, y, a.z + 0.55), Vector3(x * 2.0 + 0.022, y + 0.003, c.z - 0.55), "#0e191e")
	for z in range(ceili((a.z + 0.6) / 2), ceili((c.z - 0.6) / 2)):
		b.box(Vector3(a.x + 0.55, y, z * 2.0), Vector3(c.x - 0.55, y + 0.003, z * 2.0 + 0.022), "#0e191e")


func _line(x: float, z: float, xx: float, zz: float, y := 0.0) -> void:
	_rail(Vector3(x, y, z), Vector3(xx, y, zz))


func _rail(a: Vector3, c: Vector3) -> void:
	b.beam(a + Vector3.UP * 1.1, c + Vector3.UP * 1.1, 0.07, 0.05, IRON)
	for h: float in [0.08, 0.55]:
		b.beam(a + Vector3.UP * h, c + Vector3.UP * h, 0.042, 0.03, IRON)
	# A corner or a change of slope needs just one shared end post.
	var count := maxi(1, roundi(a.distance_to(c) / 1.8))
	for i in count + 1:
		var p := a.lerp(c, float(i) / count)
		var key := (p * 1000).round()
		if not posts.has(key):
			posts[key] = true
			b.post(p, 1.1, 0.06, IRON)
	b.beam(a + Vector3.UP * 1.132, c + Vector3.UP * 1.132, 0.075, 0.014, BRASS)
	var along := (c - a).normalized()
	var across := Vector3.UP.cross(along).normalized()
	var basis := Basis(across, along.cross(across), along)
	b.solid_box((a + c) * 0.5 + Vector3.UP * 0.55, Vector3(0.115, 1.18, a.distance_to(c) + 0.1), basis)


func _stair(z0: float, z1: float) -> void:
	var a := Vector3((STAIRS.x + STAIRS.y) / 2, 0, z0)
	var c := Vector3(a.x, HEIGHT, z1)
	var half := (STAIRS.y - STAIRS.x) * 0.5
	stair_runs.append(Rect2(STAIRS.x, minf(z0, z1), half * 2, absf(z1 - z0)))
	b.solid_ramp(a, c, half * 2, 0.6)
	b.beam(a - Vector3.UP * 0.34, c - Vector3.UP * 0.34, half * 2, 0.57, STONE)
	for i in 20:
		var step := a.lerp(c, float(i) / 20)
		var next := a.lerp(c, float(i + 1) / 20)
		b.box(step - Vector3(half, 0.17, 0), next + Vector3.RIGHT * half, STONE)
		b.box(Vector3(step.x - half, next.y - 0.035, step.z - 0.015),
			Vector3(step.x + half, next.y, step.z + 0.015), "#b48856" if i % 4 == 0 else RIM)
	for offset in [Vector3.RIGHT * half, Vector3.LEFT * half]:
		_rail(a + offset, c + offset)


func _arch(a: Vector3, c: Vector3, half: float) -> void:
	# Two shallow ribs joining the abutments under the deck.
	var side := (c - a).normalized().cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var off := side * (half - 0.55) * s
		var prev := a + off - Vector3.UP * 5.2
		for i in range(1, 21):
			var t := i / 20.0
			var p := a.lerp(c, t) + off - Vector3.UP * (0.95 + 4.25 * pow(2 * t - 1, 2))
			b.beam(prev, p, 0.78, 0.7, STONE)
			if i in [3, 5, 15, 17]:
				b.post(p, -p.y - 0.68, 0.46, STONE)
			prev = p
		for end: Vector3 in [a, c]:
			var foot := end + off
			b.post(foot - Vector3.UP * 5.65, 5, 0.96, STONE)


func _supports() -> void:
	for court in [NORTH, SOUTH]:
		for x in [-17.2, 17.2]:
			var z: float = court.get_center().y
			b.box(Vector3(x - 1.45, D.FLOOR, z - 1.8), Vector3(x + 1.45, -1.6, z + 1.8),
				{"vgrad": [D.FLOOR, 0.0, "#0b1116", "#22343b"]})
			for i in 4:
				var span := 2.0 + i * 0.82
				b.box(Vector3(x - span, -10.0 + i * 2.1, z - span), Vector3(x + span, -1.55, z + span), STONE)
	for x in [14.5, 23.8]:
		b.box(Vector3(x - 0.62, D.FLOOR, -10.5), Vector3(x + 0.62, HEIGHT - 0.65, -8.5), STONE)
		b.box(Vector3(x - 1.05, 0.55, -10.84), Vector3(x + 1.05, HEIGHT - 0.65, -8.16), "#25373e")


func _threshold(x: float, toward_court: float) -> void:
	# A little of each tall doorway's light continues out onto the bridge.
	var door := Vector3(x, 0, D.AXIS)
	var along := Vector3.RIGHT * toward_court
	var lamp := door - along * 0.8 + Vector3.UP * 1.8
	var spill := Paint.segment(lamp + Vector3.FORWARD * 1.95, lamp + Vector3.BACK * 1.95,
		7.5, 0.62, Color("#f3a761"))
	spill.d0 = 2.2
	Paint.spill(b, door + Vector3.FORWARD * D.GATE, along * 7.0, Vector3.BACK * D.GATE * 2,
		20, 20, Vector3.UP, [spill], 0.013)


func _furnish() -> void:
	var junction := Vector3(-2.8, 0, -20.2)
	street.lamp(b, junction)
	street.directions(b, junction)
	for p in [Vector3(-10.2, 0, 1.2), Vector3(-2.8, 0, 1.2), Vector3(-10.2, 0, -20.2),
			Vector3(12.8, 0, -20.2), Vector3(12.8, 0, 1.2),
			Vector3(-18.8, 0, -29.8), Vector3(18.8, 0, -29.8), Vector3(23.8, HEIGHT, -10.8)]:
		street.lamp(b, p)
	for p in [Vector3(-13.6, 0, 2.1), Vector3(-13.6, 0, 14.6), Vector3(-12.2, 0, -29.4),
			Vector3(13.5, 0, -29.4), Vector3(18.5, 0, 12.5), Vector3(19.8, HEIGHT, -10.9)]:
		street.planter(b, p)
	street.bench(b, Vector3(-17, 0, -20), PI)
	street.bench(b, Vector3(22, HEIGHT, -8), PI)
	street.bench(b, Vector3(-9.5, 0, 15.8), PI)
	street.kiosk(b, Vector3(9.8, 0, -28.9), 0)
	# Small groups beside the walking routes. Indices match the studio cast.
	street.person(b, Vector3(9.1, 0, -27.1), PI, 2)
	street.person(b, Vector3(8.15, 0, -26.65), 2.1, 25)
	street.person(b, Vector3(7.6, 0, -27.6), 0.54, 21)
	street.person(b, Vector3(-8.1, 0, -13.1), PI / 2, 0)
	street.person(b, Vector3(-11.36, 0, 4.46), -1.7, 9)
	street.person(b, Vector3(-13.11, 0, 4.21), 1.48, 7)
	street.person(b, Vector3(-11.65, 0, 2.85), -0.25, 24)
	street.person(b, Vector3(-12.61, 0, 5.66), 2.8, 22)
	street.person(b, Vector3(-5.3, 0, -32.4), -0.65, 6)
	street.person(b, Vector3(-4.4, 0, -32.0), 2.5, 1)
	street.person(b, Vector3(21.3, HEIGHT, -10.8), 3.0, 10)
	_reception(D.CASINO, -1.0, 27, 11)
	_reception(D.VALMONT, 1.0, 30, 16)
	street.pedestrians(b)


func _reception(door: float, side: float, tux: int, gown: int) -> void:
	# Couples and conversation groups inside the two recessed entrances.
	# Local X points into the venue. Leave the centre and two bridge lanes open.
	var depth := 1.58 if side > 0 else 1.0
	for group in [
		[[tux, 2.30, -1.41], [gown, 1.78, -3.08], [gown + 1, 0.79, -2.02]],
		[[tux + 1, 1.99, 2.66], [gown + 2, 2.35, 1.38]],
		[[tux + 2, 0.14, 1.72], [gown + 3, 0.17, 2.83], [gown + 4, -0.85, 2.84]],
	]:
		var positions: Array[Vector3] = []
		var centre := Vector3.ZERO
		for guest in group:
			var p := Vector3(door + side * guest[1] * depth, 0, D.AXIS + side * guest[2])
			positions.append(p)
			centre += p
		centre /= positions.size()
		for i in group.size():
			var delta := centre - positions[i]
			street.person(b, positions[i], atan2(delta.x, delta.z), group[i][0])
