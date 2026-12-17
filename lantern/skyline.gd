extends RefCounted
## Rebuild the original exteriors directly from scene 7's building sources.
## Leave out the superseded links, full-size crowd, lifts and navigation.
const D = preload("res://lantern/plan.gd")
const Plan = preload("res://openworld/plan.gd")
const Frontage = preload("res://lantern/frontage.gd")
const Haze = preload("res://openworld/gen/haze.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Outer = preload("res://openworld/gen/backdrop_outer.gd")
const Far = preload("res://openworld/gen/backdrop_far.gd")
const Paint = preload("res://openworld/gen/paint.gd")
const Args = preload("res://openworld/regions/city.gd")
const Shim = preload("res://openworld/lots/kreuzung/world_shim.gd")
const Store = preload("res://station/plan.gd")
const Press = preload("res://press/plan.gd")
const Tower = preload("res://tower/plan.gd")
const Exchange = preload("res://exchange/plan.gd")
const Valmont = preload("res://valmont/plan.gd")
const FLIGHT := 8
const WALK := 1
const EFFECTS := {"press": "ticker", "valmont": "searchlights", "exchange": "board"}


class Arcade extends "res://station/regions/store.gd":
	var upper

	func _pier_front() -> void:
		# The upper piers have a different rhythm to the five shop arches.
		var arcade = b
		upper = Frontage.detail(arcade, "UpperWindows")
		b = upper
		super._pier_front()
		b = arcade

	func _outside() -> void:
		pass # The original side streets are replaced by the two gallery returns.


class Newsroom extends "res://press/regions/front.gd":
	var band: Node3D

	func _ticker() -> void:
		# Keep the dots evenly spaced. Housing and live type use the same
		# scale around the narrower upper storey.
		var front = b
		b = Frontage.detail(front, "Ticker")
		band = b.root
		super._ticker()
		b.commit()
		b = front

	func _rail() -> void:
		pass # The entire doorstep now joins the newspaper court.

	func _kiosk() -> void:
		pass # The newspaper court has its own full-size kiosk.

	func _shadows() -> void:
		pass # The original crowd is absent.

	func _floor_k(s: float, o: float) -> float:
		# Mirror the half lit only by the doors and canopy, without the kiosk glow.
		return super._floor_k(-absf(s), o)


class ClockTower extends "res://press/regions/top.gd":
	var signs

	func _sign(f: int, y0: float) -> void:
		var clock = b
		if signs == null:
			signs = Frontage.detail(clock, "RoofSigns")
		b = signs
		super._sign(f, y0)
		b = clock

	# The newspaper house is slimmer than the original. Preserve the round
	# faces of its four clocks, including their hands, frame and light.
	func _dial(f: int, e: float, yk: float) -> void:
		var buffers := [b.surf, b.win, b.over, b.glowbuf]
		var start := buffers.map(func(buf): return buf.verts.size())
		super._dial(f, e, yk)
		var size: Vector3 = b.root.get_parent().scale
		for i in buffers.size():
			var points: PackedVector3Array = buffers[i].verts
			for j in range(start[i], points.size()):
				points[j].y = yk + (points[j].y - yk) * size.x / size.y
			buffers[i].verts = points


# The hotel and opera no longer share a promenade. Close its two former openings.
class OperaFront extends "res://opera/regions/front.gd":
	const Opera = preload("res://opera/plan.gd")

	func _rails() -> void:
		var runs := rail_runs()
		# Join the two front sections into a single run between the outer corners.
		runs[1][0] = runs[0][0]
		for r in runs.slice(1):
			_rail(r[0], r[1], r[2], r[3], Opera.door_y())

	func _shadows() -> void:
		pass # No entry crowd here either.


class HotelFront extends "res://hotel/regions/front.gd":
	const Hotel = preload("res://hotel/plan.gd")

	func _rails(l4: float) -> void:
		super._rails(l4)
		var posts := Hotel.l4_rail_posts()
		var a: Vector2 = posts[0]
		var c: Vector2 = posts[1]
		var path := PackedVector3Array([Vector3(a.x, l4, -a.y), Vector3(c.x, l4, -c.y)])
		b.railing(path, Callable(self, "rail_col"), {"height": Hotel.RAIL_H - BAR_T * 0.5,
			"spacing": POST_GAP, "post_w": POST_W, "rail_h": BAR_T, "rail_w": BAR_W})


class ClubGate extends "res://club/regions/gate.gd":
	func _figure_shadows() -> void:
		pass # The original club's doorman and guests stay in the full city.

	func _lore() -> void:
		pass # Keep the drive-in court clear for the player's full-size car.

	func _apron_rails() -> void:
		# Keep the apron rail, its newel lamps and kerb at pedestrian height.
		var buffers := [b.surf, b.win, b.over, b.glowbuf]
		var start := buffers.map(func(buf): return buf.verts.size())
		super._apron_rails()
		var street := Plan.gate_y()
		for i in buffers.size():
			var points: PackedVector3Array = buffers[i].verts
			for j in range(start[i], points.size()):
				points[j].y = street + (points[j].y - street) / D.CLUB_SCALE
			buffers[i].verts = points


## The triangles are baked in world coordinates. No scaled physics bodies.
static func solid(node: Node3D, layers: int, mesh_name := "surfaces") -> void:
	for mi: MeshInstance3D in node.find_children(mesh_name, "MeshInstance3D", true, false):
		var body := StaticBody3D.new()
		body.top_level = true
		body.collision_layer = layers
		body.collision_mask = 0
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(mi.global_transform * mi.mesh.get_faces())
		shape.backface_collision = true
		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		node.add_child(body)
		body.global_transform = Transform3D.IDENTITY


func build(b) -> void:
	Plan.init_once()
	Haze.apply(b.root, Args.parse_args())
	b.box(Vector3(-15000, D.FLOOR - 2, -15000), Vector3(15000, D.FLOOR, 15000), "#10181d")
	b.solid_box(Vector3(0, D.FLOOR - 1, 0), Vector3(30000, 2, 30000)).collision_layer = WALK | FLIGHT
	# The four thresholds remain fixed. Shorter flanks make room for views
	# diagonally across the court and out between the towers.
	_house(b, "station", 0, D.STORE, PI, D.STORE_SCALE, 0.75, ["plaza", "liftway"])
	_house(b, "press", 0, D.PRESS, 0, D.PRESS_SCALE, 0.79)
	_house(b, "tower", D.CASINO, D.AXIS, 0, D.DOOR_SCALE, 0.98)
	_house(b, "valmont", D.VALMONT, D.AXIS, -PI / 2, D.DOOR_SCALE, 0.86)
	# Stagger the second row behind the main buildings, leaving the diagonals open.
	_house(b, "lysandre", -38, 118, PI, 0.66, 0.86)
	_house(b, "club", 33, 143, PI, D.CLUB_SCALE, D.CLUB_SCALE)
	_house(b, "hotel", -34, -155, 0, 0.59, 0.68)
	_house(b, "opera", 35, -146, 0, 0.60, 0.76, ["promenade"])
	_house(b, "exchange", -174, -54, PI / 2, 0.61, 0.77)
	_house(b, "auction", 188, -61, -PI / 2, 0.57, 0.71)
	_surroundings(b)


func _house(b, district: String, x: float, z: float, yaw: float, width: float, rise: float,
		omit := []) -> void:
	var cfg = load("res://%s/scene.gd" % district)
	var house := Shim.new()
	house.name = district
	b.root.add_child(house)
	house.mats = b.mats
	house.position = Vector3(x, -Plan.layer_y(3) * rise, z)
	house.rotation.y = yaw
	house.scale = Vector3(width, rise, width)
	var street := Plan.layer_y(3)
	var foot := Plan.ground_y()
	# Shorten the uninhabited shafts below the street. Preserve the upper
	# silhouette independently from lot width and keep every base on the ground.
	var depth := D.FLOOR / (foot - street) / rise
	# Collect all window spans before moving any of the adjoining stone.
	var profile := Frontage.new(district)
	var profiles := {district: profile}
	var parts := {}
	var ticker: Node3D
	var roof_signs
	var upper
	for part in cfg.REGIONS:
		if part in ["env", "foot_shared", "nav", "nav_l2"] or part in omit:
			continue
		var node := Node3D.new()
		node.name = part
		house.add_child(node)
		var builder = house.new_builder(node, part)
		var region
		match district + "/" + part:
			"station/store": region = Arcade.new()
			"press/front": region = Newsroom.new()
			"press/top": region = ClockTower.new()
			"opera/front": region = OperaFront.new()
			"hotel/front": region = HotelFront.new()
			"club/gate": region = ClubGate.new()
			_: region = load(cfg.REGION_DIR + part + ".gd").new()
		region.build(builder)
		# Discard original walk boxes before bending the lower levels. The final
		# surfaces below include these landings, their walls and balustrades.
		if district == "lysandre":
			for child in node.get_children():
				if child is StaticBody3D:
					child.free()
		if region is Arcade:
			upper = region.upper
		if region is Newsroom:
			ticker = region.band
		if region is ClockTower:
			roof_signs = region.signs
		# These horizontal setbacks meet on closed slabs. Their window bays
		# can be spaced independently of the vertical walls below them.
		var key := district + "_" + str(part)
		if key in ["press_hall", "press_top", "tower_crown"]:
			profiles[key] = Frontage.new(key)
		else:
			key = district
		profiles[key].reserve_glass(builder.win.verts)
		parts[part] = [builder, profiles[key]]
	for shape in profiles.values():
		shape.finish()

	match district:
		"station":
			assert(is_equal_approx(profile.x.at(profile.x.limit), Frontage.ARCADE_HALF))
			house.position.z += profile.z.at(Store.ARCH_FRONT + 0.1) * width
			var bays := Frontage.new("station")
			bays.x = Frontage.Axis.new(Store.TOWER_X, profile.x.at(Store.TOWER_X), Store.PAV_X)
			bays.reserve_glass(upper.win.verts)
			bays.x.finish()
			bays.z = profile.z
			bays.apply(upper, street, depth)
			upper.commit()
		"press":
			house.position.z -= profile.z.at(Press.HALF_BODY_A + Press.DOORSTEP_OUT) * width
			var factor: float = profile.x.at(Press.HALF_BODY_B) / Press.HALF_BODY_B
			ticker.scale = Vector3(factor, 1, factor)
			# Both roof trusses rest on the slab that carries the ticker.
			roof_signs.root.scale = Vector3.ONE * factor
			roof_signs.root.position.y = Press.top_y0() * (1.0 - factor)
			roof_signs.commit()
		"tower":
			house.position.x -= profile.x.at(Tower.ENTRY_FRONT + 6.0) * width
		"valmont":
			house.position.x += profile.z.at(Valmont.STEP_OUT - Valmont.FP_PODIUM[2]) * width

	for part in parts:
		var builder = parts[part][0]
		parts[part][1].apply(builder, street, depth)
		builder.commit()
		if district == "station" and part in ["station", "terrace"]:
			solid(builder.root, WALK, "custom_0")
	solid(house, WALK | FLIGHT)
	if EFFECTS.has(district):
		var effect = load(cfg.ACTOR_DIR + EFFECTS[district] + ".gd").new()
		house.add_child(effect)
		effect.setup(house, Args.parse_args())
		match district:
			"press":
				effect.scale = ticker.scale
			"valmont":
				for lamp in effect.get_children():
					lamp.position = Vector3(profile.x.at(lamp.position.x), lamp.position.y,
						profile.z.at(lamp.position.z))
			"exchange":
				var board: float = Exchange.RECESS_BACK
				effect.position.z += profile.z.at(board) - board


func _surroundings(b) -> void:
	# Keep the six outer rings and distant skyline of scene 7 around the new blocks.
	# The distant roofs step down so the landmarks stand clear of the horizon.
	for distant in [false, true]:
		var city := Shim.new()
		city.name = "Horizon" if distant else "OuterCity"
		city.mats = b.mats
		b.root.add_child(city)
		var sky = city.new_builder(city, "skyline")
		var ctx := {"decor": sky}
		DK.begin()
		Paint.begin()
		city.scale = Vector3(0.46, 0.16, 0.46) if distant else Vector3(0.39, 0.29, 0.39)
		if distant:
			Far.emit(ctx)
		else:
			# Retain the generated tower outlines for the plan, in X/Z metres.
			var logging: bool = DK.log_on
			DK.log_on = true
			Outer.emit(ctx)
			DK.log_on = logging
			var outlines: Array[Rect2] = []
			for tower in DK.tower_log:
				var f: Array = tower[0]
				outlines.append(Rect2(f[0] * city.scale.x, -f[3] * city.scale.z,
					(f[1] - f[0]) * city.scale.x, (f[3] - f[2]) * city.scale.z))
			b.registry["lantern_outer"] = outlines
		DK.flush(sky)
		city.position.y = D.FLOOR - Plan.ground_y() * city.scale.y
		sky.commit()
		solid(city, WALK | FLIGHT)
