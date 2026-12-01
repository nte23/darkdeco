extends "res://cornertest_b/camera_transfer/tools/capture.gd"
## Runtime review of framing, inspection controls, solid shell coverage and views.
const D = preload("res://casino_exterior/design.gd")
var failures: Array[String] = []
var checks: Array[String] = []
var hole_pixels := 0
var tested_pixels := 0


func _start() -> void:
	await super._start()
	await _settle()
	var main := current_scene
	var rig: Node = main.rig
	var camera: Camera3D = main.look.camera
	var out := String(args.get("review-out", "res://screenshots/casino_exterior/review"))
	DirAccess.make_dir_recursive_absolute(out)
	_check(main.Sim.scene == "casino_exterior", "new exterior scene loads")
	_check(main.SCENE_KEYS[7] == "casino_exterior", "key 8 opens casino exterior")
	_check(main.SCENE_KEYS[6] == "openworld" and main.SCENE_KEYS[4] == "casino", "city and casino interior keys preserved")
	_check(main.world.built == ["stage", "building"], "only ground and one building")
	_check(main.cfg.ACTORS.is_empty() and main.cfg.PORTALS.is_empty(), "isolated exterior; no actors or routes")
	var initial: Vector3 = camera.position
	var radius: float = rig.distance
	rig.orbit(Vector2(160, 45))
	_check(not camera.position.is_equal_approx(initial), "left drag orbits")
	_check(is_equal_approx(camera.position.distance_to(rig.target), radius), "orbit preserves distance")
	var eye: Vector3 = camera.position
	rig.look_around(Vector2(90, -20))
	_check(camera.position.is_equal_approx(eye), "right drag looks without moving")
	rig.pan(Vector2(50, -30))
	_check(not camera.position.is_equal_approx(eye), "middle drag pans")
	rig.zoom(2)
	_check(float(rig.distance) < radius, "wheel zooms")
	rig.move_local(Vector3.DOWN, 100000)
	_check(camera.position.y >= D.GROUND_Y + 0.24, "camera stays above ground")
	rig.reset_view()
	_check(camera.position.is_equal_approx(initial), "reset restores whole tower")
	var bounds := _mesh_bounds(main.world.get_node("building"))
	_check(absf(bounds.position.y - D.GROUND_Y) < 0.1, "foundation reaches city ground")
	_check(absf(bounds.end.y - D.TOP_Y) < 0.1, "crown reaches 750 m; complete height 1200 m")
	_check(bounds.size.x < 120.0 and bounds.size.z < 120.0, "exterior fits one 120 m lot")
	var frame := Rect2(Vector2(18, 18), Vector2(requested_size) - Vector2(36, 36))
	for i in 8:
		_check(frame.has_point(camera.unproject_position(bounds.get_endpoint(i))), "overview frames bounds corner %d" % i)
	for view in ["overview", "front", "back", "left", "right", "top", "entrance", "crown", "service", "foundation"]:
		rig.set_debug_view(view)
		await _settle()
		_check(root.get_texture().get_image().save_png(out.path_join(view + ".png")) == OK, "capture " + view)
	# The empty sky is intentional. Compare alternate backgrounds only inside
	# the projected, inset wall polygons; a leak anywhere within them is a hole.
	# This catches missing faces without counting the space around this one tower.
	var env: Environment = main.look.env
	var background := env.background_color
	for i in 16:
		rig.reset_view()
		rig.yaw = TAU * float(i % 8) / 8.0
		rig.elevation = 0.0 if i < 8 else deg_to_rad(20.0)
		rig._apply()
		env.background_color = Color("#ff00ff")
		await _settle()
		var magenta := root.get_texture().get_image()
		env.background_color = Color("#00ff00")
		await _settle()
		var green := root.get_texture().get_image()
		var count := _wall_holes(camera, magenta, green)
		hole_pixels += count
		if count > 0:
			magenta.save_png(out.path_join("gap_%02d_magenta.png" % i))
			green.save_png(out.path_join("gap_%02d_green.png" % i))
		_check(count == 0, "closed shell view %02d" % i)
	env.background_color = background
	rig.reset_view()
	var report := {"checks": checks, "failures": failures, "bounds": str(bounds),
		"hole_pixels": hole_pixels, "tested_wall_pixels": tested_pixels,
		"engine": Engine.get_version_info()}
	var file := FileAccess.open(out.path_join("report.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	print("[casino_review] checks=%d failures=%s hole_pixels=%d tested=%d bounds=%s" %
		[checks.size(), str(failures), hole_pixels, tested_pixels, str(bounds)])
	# Generate stable script UIDs using Godot, including this review tool.
	for path in ["scene.gd", "design.gd", "look_params.gd", "camera.gd", "regions/building.gd", "regions/stage.gd", "tools/review.gd"]:
		var uid_path: String = "res://casino_exterior/" + path + ".uid"
		if not FileAccess.file_exists(uid_path):
			var uid := FileAccess.open(uid_path, FileAccess.WRITE)
			uid.store_string(ResourceUID.id_to_text(ResourceUID.create_id()) + "\n")
	quit(0 if failures.is_empty() else 2)


func _wall_holes(camera: Camera3D, a: Image, b: Image) -> int:
	var holes := 0
	for tier in D.TIERS:
		for face in 4:
			var n: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][face]
			var tangent := Vector3.UP.cross(n)
			var plane: float = tier[1] * 0.5 if face < 2 else tier[0] * 0.5
			var half: float = (tier[0] if face < 2 else tier[1]) * 0.5 - tier[4] - 0.5
			var center: Vector3 = n * plane + Vector3.UP * ((tier[2] + tier[3]) * 0.5)
			if n.dot(camera.position - center) <= 0.0: continue
			var polygon := PackedVector2Array()
			for corner in [Vector2(-half, tier[2] + 0.5), Vector2(half, tier[2] + 0.5),
				Vector2(half, tier[3] - 0.5), Vector2(-half, tier[3] - 0.5)]:
				polygon.append(camera.unproject_position(n * plane + tangent * corner.x + Vector3.UP * corner.y))
			var inset := Geometry2D.offset_polygon(polygon, -2.0)
			if inset.is_empty(): continue
			polygon = inset[0]
			var rect := Rect2(polygon[0], Vector2.ZERO)
			for point in polygon: rect = rect.expand(point)
			for y in range(maxi(0, ceili(rect.position.y)), mini(a.get_height(), floori(rect.end.y))):
				for x in range(maxi(0, ceili(rect.position.x)), mini(a.get_width(), floori(rect.end.x))):
					if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), polygon): continue
					tested_pixels += 1
					var c1 := a.get_pixel(x, y)
					var c2 := b.get_pixel(x, y)
					if maxf(absf(c1.r - c2.r), maxf(absf(c1.g - c2.g), absf(c1.b - c2.b))) > 2.0 / 255.0:
						holes += 1
	return holes


func _mesh_bounds(node: Node) -> AABB:
	var result := AABB()
	var first := true
	for child in node.get_children():
		if child is MeshInstance3D:
			var box: AABB = child.global_transform * child.get_aabb()
			result = box if first else result.merge(box)
			first = false
	return result


func _check(ok: bool, label: String) -> void:
	checks.append(label)
	if not ok:
		failures.append(label)
		push_error("[casino_review] " + label)
