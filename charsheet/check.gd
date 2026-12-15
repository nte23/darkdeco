extends SceneTree
## macOS: Godot --path . --position -2500,-2500 --script res://charsheet/check.gd -- --desktop --hud
## Optional: --studio-shots=DIR. Use the real main scene, input dispatch, fade and reload.
const Sim = preload("res://scripts/sim.gd")
const Sheet = preload("res://charsheet/actors/sheet.gd")
const Fleet = preload("res://speeder/variants/session.gd")
const Plan = preload("res://lineup/plan.gd")
var failures := 0
var folder := ""


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("[desktop] FAIL ", label)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	Sim.shot_mode = false
	for down in [true, false]:
		event.pressed = down
		root.push_input(event, true)
	Sim.shot_mode = true


func shot(label: String) -> void:
	if folder.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, "save " + label)


func change(code: Key, expected: String) -> bool:
	key(code)
	if not current_scene._switching:
		check(false, "switch not requested for " + expected)
		return false
	check(current_scene._fade.get_child_count() == 1, "loading title for " + expected)
	await scene_changed
	await process_frame
	check(Sim.scene == expected, "expected " + expected + ", got " + Sim.scene)
	return Sim.scene == expected


func studio() -> void:
	var camera := root.get_camera_3d()
	var layer = current_scene.rig
	var cast := get_first_node_in_group("studio_cast") as Sheet
	if not cast:
		check(false, "studio actors loaded")
		return
	check(cast.figures.size() == 9, "detective and eight NPCs")
	var last := -INF
	for rig in cast.figures:
		var p := rig.global_position
		for point in [p, p + 1.89 * rig.scale.y * Vector3.UP, p + 0.30 * Vector3.RIGHT, p + 0.30 * Vector3.LEFT]:
			check(camera.is_position_in_frustum(point), "full figure " + str(rig.name))
		var x := camera.unproject_position(p).x
		check(x > last, "cast in screen order")
		last = x
	await shot("characters")
	key(KEY_N)
	check(layer.selected == Sheet.LEAD, "N selects detective")
	for i in cast.figures.size():
		var selected: int = layer.selected
		var rig := cast.figures[selected]
		check(rig.visible and rig.position == Sheet.FRONT, "bring forward " + str(selected))
		check(cast.figures.filter(func(f): return f.visible).size() == 1, "one figure in focus")
		await shot("look-%02d" % selected)
		key(KEY_N)
	check(layer.selected == Sheet.LEAD, "wrap around")
	key(KEY_P)
	check(layer.selected == Sheet.LEAD - 1, "previous figure")
	key(KEY_H)
	check(layer.selected == -1, "H shows full cast")
	var click := InputEventMouseButton.new()
	click.position = camera.unproject_position(cast.figures[1].position + Vector3.UP)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Sim.shot_mode = false
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)
	Sim.shot_mode = true
	check(layer.selected == 1, "select by click")
	var focus := cast.figures[1]
	var before := focus.rotation.y
	Input.action_press("move_right")
	Sim.shot_mode = false
	await process_frame
	await process_frame
	Sim.shot_mode = true
	Input.action_release("move_right")
	check(not is_equal_approx(focus.rotation.y, before), "turn the selected figure")
	key(KEY_SPACE)
	check(layer.walking, "walk cycle")
	key(KEY_H)
	var foot: Vector3 = focus.ankles[0].global_position
	var coat: ArrayMesh = cast.figures[Sheet.LEAD].skirt_mesh
	var rest_verts: PackedVector3Array = coat.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	Sim.shot_mode = false
	await process_frame
	await process_frame
	Sim.shot_mode = true
	check(not foot.is_equal_approx(focus.ankles[0].global_position), "foot moves during stride")
	check(rest_verts != coat.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "coat follows stride")
	await shot("walking")
	key(KEY_SPACE)
	check(not layer.walking, "stand still")


func run() -> void:
	Sim.shot_mode = true
	Sim.frozen = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	folder = main.opts.get("studio-shots", "")
	if not folder.is_empty():
		DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	check(main.scene_keys == ["lantern", "pier", "charsheet", "lineup"], "desktop shortcuts")
	check(Sim.scene == "lantern", "start in Lantern Quarter")
	key(KEY_M)
	check(main.menu.is_open and main.menu._rows.size() == 4, "four menu rows")
	await shot("menu")
	key(KEY_M)
	for digit in [KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]:
		key(digit)
	check(not main._switching, "no other shortcuts")
	if await change(KEY_2, "pier"):
		check(current_scene.find_children("Rotors", "", true, false).size() == Fleet.IDS.size(), "all cars")
		await shot("pier")
	if await change(KEY_3, "charsheet"):
		await studio()
	if await change(KEY_4, "lineup"):
		key(KEY_H)
		check(not current_scene.rig._loading and current_scene.rig.entries.map(func(e): return e.name) == Plan.STUDIES, "four studies only")
		await shot("buildings")
		key(KEY_M)
		if await change(KEY_3, "charsheet"):
			check(current_scene.rig.selected == -1, "menu returns to full cast")
	await change(KEY_1, "lantern")
	print("[desktop] failures: ", failures)
	quit(0 if failures == 0 else 1)
