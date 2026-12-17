extends SceneTree
## macOS: Godot --path . --position -2500,-2500 --script res://charsheet/check.gd -- --desktop --hud
## Optional: --studio-shots=DIR. Use the real main scene, input dispatch, fade and reload.
const Sim = preload("res://scripts/sim.gd")
const Sheet = preload("res://charsheet/actors/sheet.gd")
const Npc = preload("res://scripts/actors/npc_rig.gd")
const Evening = preload("res://scripts/actors/evening_rig.gd")
const Daywear = preload("res://scripts/actors/daywear.gd")
const BlackTie = preload("res://scripts/actors/black_tie.gd")
const Walker = preload("res://scripts/actors/npc_walker.gd")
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


func check_upright(rig: Npc) -> void:
	var head := rig.to_local(rig.neck.to_global(Vector3(0, 0.12, 0.055)))
	var shoulders := rig.to_local((rig.shoulders[0].global_position + rig.shoulders[1].global_position) * 0.5)
	check(absf(head.z - shoulders.z) < 0.025, "head over shoulders " + str(rig.name))


func check_player() -> void:
	var player = get_first_node_in_group("player")
	if not player or not (player.rig is Npc):
		check(false, "detective walking rig in " + Sim.scene)
		return
	var rig := player.rig as Npc
	check(rig.neck.has_node("DetectiveFace"), "detective portrait in " + Sim.scene)
	check_upright(rig)
	for phase in 32:
		rig.pose_walk(phase / 32.0, 1.0, 1.0)
		check_upright(rig)
	rig.pose_walk(0.25, 0.0, 0.0)
	check(rig.footwear == Npc.OXFORD, "detective shoes in " + Sim.scene)


func check_promenade() -> void:
	var guests := {}
	var walking_daywear := 0
	for figure in current_scene.find_children("Guest*", "Node3D", true, false):
		if figure is Npc and figure.cfg.has("title"):
			check_upright(figure)
			check(not figure.neck.has_node("DetectiveFace"), "no face on street guest")
			var title: String = figure.cfg.title
			check(not guests.has(title), "one street guest per outfit " + title)
			guests[title] = true
			if figure.get_parent() is Walker and figure is Evening:
				check(figure is Daywear, "no ball gowns on pedestrian routes")
				walking_daywear += 1
			if (figure is Evening and not figure is Daywear) or figure is BlackTie:
				check(absf(figure.global_position.x) > 35.0, "party guests near venue doors")
	check(walking_daywear == 2, "two women on pedestrian routes")
	for i in Sheet.CAST.size():
		if i != Sheet.LEAD:
			check(guests.has(Sheet.CAST[i].title), "street guest " + Sheet.CAST[i].title)


func check_stance(rig: Npc) -> void:
	check_upright(rig)
	var shoe := rig.ankles[0].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var verts: PackedVector3Array = shoe.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for step in 16:
		rig.pose_walk(step / 16.0, 0.85, 0.7)
		var lowest := INF
		for ankle in rig.ankles:
			var foot: Transform3D = ankle.global_transform * shoe.transform
			for v in verts:
				lowest = minf(lowest, (foot * v).y)
		check(absf(lowest - rig.global_position.y) < 0.001, "ground contact %s step %d" % [rig.footwear, step])


func check_group(cast: Sheet, seen: Dictionary) -> void:
	var camera := root.get_camera_3d()
	var layer = current_scene.rig
	var group: Array = [Sheet.LEAD] + cast.lineup()[0] + cast.lineup()[1]
	var visible := cast.figures.filter(func(f): return f.visible)
	check(visible.size() == group.size(), "only current group on display")
	for row in cast.lineup():
		var last := -INF
		for i in row:
			var x := camera.unproject_position(cast.figures[i].global_position).x
			check(x > last, "cast in screen order")
			last = x
	await shot("party" if cast.party else "characters")
	for i in group:
		var rig := cast.figures[i]
		var p := rig.global_position
		check(rig.visible, "visible guest " + str(i))
		for point in [p, p + 1.94 * rig.scale.y * Vector3.UP, p + 0.33 * Vector3.RIGHT, p + 0.33 * Vector3.LEFT]:
			check(camera.is_position_in_frustum(point), "full figure " + str(rig.name))
		var click := InputEventMouseButton.new()
		click.position = camera.unproject_position(p + Vector3.UP)
		click.button_index = MOUSE_BUTTON_LEFT
		Sim.shot_mode = false
		for down in [true, false]:
			click.pressed = down
			root.push_input(click, true)
		Sim.shot_mode = true
		check(layer.selected == i, "select by click " + str(i))
		key(KEY_H)
	key(KEY_N)
	check(layer.selected == Sheet.LEAD, "N selects detective")
	for i in group.size():
		var selected: int = layer.selected
		if selected < 0:
			check(false, "selection lost")
			return
		var rig := cast.figures[selected]
		check(selected in group and (selected == Sheet.LEAD or not seen.has(selected)), "unique guest in group")
		seen[selected] = true
		check(rig.visible and rig.position == Sheet.FRONT, "bring forward " + str(selected))
		check(cast.figures.filter(func(f): return f.visible).size() == 1, "one figure in focus")
		await shot("look-%02d" % selected)
		key(KEY_N)
	check(layer.selected == Sheet.LEAD, "wrap around")
	key(KEY_H)


func check_portrait(cast: Sheet) -> void:
	var hero := cast.figures[Sheet.LEAD] as Npc
	var layer = current_scene.rig
	var camera := root.get_camera_3d()
	var hat := hero.hat_node.visible
	key(KEY_F)
	check(layer.portrait and layer.selected == Sheet.LEAD, "F focuses the detective")
	for y in [0.0, 0.30]:
		check(camera.is_position_in_frustum(hero.neck.to_global(Vector3.UP * y)), "frame chin and crown")
	await shot("portrait")
	key(KEY_T)
	check(hero.hat_node.visible != hat and hero.hair_full_node.visible == hat, "hat off and hair visible")
	await shot("bare")
	key(KEY_F)
	check(not layer.portrait and hero.hat_node.visible == hat, "restore hat and height")
	key(KEY_P)
	key(KEY_S)
	key(KEY_F)
	check(layer.portrait and not layer.shoes and layer.selected == Sheet.LEAD, "portrait from guest shoes")
	key(KEY_T)
	key(KEY_TAB)
	check(not layer.portrait and layer.selected == -1 and hero.hat_node.visible == hat, "group resets portrait")
	key(KEY_TAB)


func studio() -> void:
	var camera := root.get_camera_3d()
	var layer = current_scene.rig
	var cast := get_first_node_in_group("studio_cast") as Sheet
	if not cast:
		check(false, "studio actors loaded")
		return
	check(cast.figures.size() == 33, "detective and thirty-two guests")
	var coats := 0
	var dinner := 0
	var styles := {}
	var gowns := 0
	var fur := 0
	for i in cast.figures.size():
		var npc := cast.figures[i] as Npc
		check_stance(npc)
		check(npc.neck.has_node("DetectiveFace") == (i == Sheet.LEAD), "portrait only on detective %d" % i)
		if i == Sheet.LEAD:
			check(npc.footwear == Npc.OXFORD, "detective in Oxfords")
		elif npc is Daywear:
			coats += 1
		elif npc is BlackTie:
			dinner += 1
		elif npc is Evening:
			gowns += 1
		else:
			styles[npc.footwear] = true
			if npc.cfg.has("fur"):
				fur += 1
	check(coats == 6 and dinner == 6, "six street looks and six dinner jackets")
	check(gowns == 10 and fur == 2, "ten gowns and two fur collars")
	check(styles.size() == 5 and not styles.has(""), "five men's shoe designs")
	cast.rest(-1)
	await check_portrait(cast)
	var seen := {}
	for party in [false, true]:
		check(cast.party == party, "Tab selects the right group")
		await check_group(cast, seen)
		key(KEY_TAB)
	check(not cast.party and seen.size() == cast.figures.size(), "both groups cover all outfits")
	key(KEY_N)
	key(KEY_P)
	check(layer.selected == Sheet.LEAD - 1, "previous figure")
	var height := camera.position.y
	key(KEY_S)
	check(layer.shoes and camera.position.y < 0.3, "shoe close-up")
	var angle := cast.figures[layer.selected].rotation.y
	await shot("loafers")
	key(KEY_P)
	check(is_equal_approx(cast.figures[layer.selected].rotation.y, angle), "same angle for next pair")
	await shot("boots")
	key(KEY_S)
	check(not layer.shoes and is_equal_approx(camera.position.y, height), "return to full height")
	key(KEY_S)
	key(KEY_H)
	check(layer.selected == -1 and not layer.shoes and is_equal_approx(camera.position.y, height), "H shows full cast")
	key(KEY_N)
	var focus := cast.figures[Sheet.LEAD]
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
	if Sim.scene == "charsheet":
		await studio()
		print("[studio] failures: ", failures)
		quit(0 if failures == 0 else 1)
		return
	check(main.scene_keys == ["lantern", "pier", "charsheet", "lineup"], "desktop shortcuts")
	check(Sim.scene == "lantern", "start in Lantern Quarter")
	check_player()
	check_promenade()
	key(KEY_M)
	check(main.menu.is_open and main.menu._rows.size() == 4, "four menu rows")
	await shot("menu")
	key(KEY_M)
	for digit in [KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]:
		key(digit)
	check(not main._switching, "no other shortcuts")
	if await change(KEY_2, "pier"):
		check_player()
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
