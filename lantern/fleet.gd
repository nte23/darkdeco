extends "res://openworld/speeder/vehicle.gd"
## Same landing solver, collision masks, car swap, input, engine and cameras as the city.
const District = preload("res://lantern/plan.gd")
const Street = preload("res://lantern/street.gd")


class Bays extends Node:
	const HOME_ID := "lune"
	var original_pad := pad("Speedster", District.SPEEDSTER, HOVER_HEIGHT)
	var atlas_pad: Dictionary

	func pad(id: String, at: Vector3, height: float) -> Dictionary:
		return {"id": id, "label": "MERIDIAN · Café Lune", "heading": 0.0, "ground": true,
			"position": at + Vector3.UP * height, "deck_y": at.y, "depart": Vector3.UP * 5.0}

	func home() -> Dictionary:
		return atlas_pad

	func exit_points(place: Dictionary, _yaw: float) -> Array[Vector3]:
		var at := Vector3(place.position.x, place.deck_y, place.position.z)
		var side := 3.16 if place.id == HOME_ID else 2.45
		var exits: Array[Vector3] = [at + Vector3(-side, 0, 1.17), at + Vector3(side, 0, 1.17)]
		if place.id == HOME_ID:
			exits.push_front(at + Vector3(-side, 0, 4.1))
		return exits


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-speeder") or opts.has("pose") or opts.has("inspect") or opts.has("free"):
		set_physics_process(false)
		return
	registry = Bays.new()
	add_child(registry)
	var settings := opts.duplicate()
	if not opts.has("upright-flight"):
		settings["classic-flight"] = true
	super.setup(world, settings)
	pilot.walker.walk_speed = 1.95
	pilot.walker.run_speed = 4.2
	Street.footprint(world, pilot.walker)


func _build_model(world, geometry: Node3D) -> void:
	_build_atlas(world, geometry)
	registry.atlas_pad = registry.pad(registry.HOME_ID, District.ATLAS, landing.hover_height())


func _floor_level() -> float:
	return District.FLOOR


func _walker_mask_at(_point: Vector3) -> int:
	# Hand-built stairs have smooth walk ramps. All other architectural meshes
	# (including distant towers) already supply walk and flight triangles.
	return Collisions.PILOT_MASK


func reset_at_dock() -> void:
	super.reset_at_dock()
	if is_walking():
		aim_yaw = 0.94
		pilot.walker.yaw = aim_yaw - PI
		pilot.walker.reset_motion()


func walk_camera_scale() -> float:
	# Frame the lit marquee and the Atlas together, then draw in for the walk.
	return lerpf(1.54, 1.12, smoothstep(5.5, 13.0, focus_position().distance_to(District.ATLAS)))


func _at_central(point: Vector3) -> bool:
	var local := Basis(Vector3.UP, District.FRONT).inverse() * (point - District.CENTRAL)
	return absf(local.x) <= 53 and local.z >= -24 and local.z <= 32 and local.y >= -12.1


func status_text() -> String:
	if is_walking() and _at_central(pilot.walker.global_position):
		return "ZU FUSS · CENTRAL"
	return super.status_text()


func prompt_text() -> String:
	if is_walking() and _at_central(pilot.walker.global_position) and _boarding_target() < 0:
		return "CENTRAL · Aufzug in der Mitte      %s · Höhe %.0f m" % [model_name, berth.deck_y]
	return super.prompt_text()
