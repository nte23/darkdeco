extends SceneTree
## Exercise the camera, the room and the optional full collection without
## capturing the mouse or stealing control of the player's running game.
const Sim = preload("res://scripts/sim.gd")
const Plan = preload("res://lineup/plan.gd")
const City = preload("res://openworld/plan.gd")
const Store = preload("res://station/plan.gd")
var failures := 0
var out_dir := ""


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("[lineup] FAIL ", label)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	Sim.shot_mode = false
	for pressed: bool in [true, false]:
		event.pressed = pressed
		root.push_input(event, true)
	Sim.shot_mode = true


func screenshot(label: String) -> void:
	if out_dir.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out_dir.path_join(label + ".png")) == OK, "save " + label)


func run() -> void:
	Sim.scene = "lineup"
	Sim.shot_mode = true
	Sim.frozen = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	var rig = main.rig
	out_dir = main.opts.get("lineup-shots", "")
	if not out_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.size = Vector2i(1672, 941)
	for frame in 5:
		await process_frame
	var n := Plan.STUDIES.size()
	check(rig.entries.size() == n and rig.at == -1, "open on the new work")
	check(rig._studies and rig._has_set(), "all four buildings in order")
	await screenshot("studies")
	rig.hud.visible = true
	key(KEY_F3)
	check(not rig.hud.visible and not rig._caption.is_visible_in_tree(), "clean frame")
	await screenshot("skyline")
	key(KEY_F3)
	check(rig.hud.visible and rig._caption.is_visible_in_tree(), "restore captions")
	key(KEY_P)
	check(rig.at == n - 1, "step back from overview")
	key(KEY_B)
	var meridian := Store.top_y0() + float(Store.LIGHT_COL[1]) + float(Store.TOWER_CAP[1])
	for tier in Store.TOWER_STEPS:
		meridian += float(tier[1])
	for i in n:
		key(KEY_N)
		if i >= rig.entries.size():
			break
		var e: Dictionary = rig.entries[i]
		var id := String(e.name)
		check(rig.at == i and rig.in_front() == i, "step to " + id)
		check(e.y1 > City.layer_y(3) and (e.y1 < meridian if i < 3 else e.y1 > meridian), "height " + id)
		if i > 0:
			check(e.x0 >= rig.entries[i - 1].x1 + Plan.GAP - 0.01, "clearance " + id)
		await screenshot(id)
		for code: Key in [KEY_Z, KEY_X]:
			key(code)
			check(rig.in_front() == i, "detail stays on " + id)
			await screenshot(id + ("-door" if code == KEY_Z else "-roof"))
	key(KEY_N)
	check(rig.at == 0, "wrap within the four studies")
	if main.opts.has("check-all"):
		key(KEY_H)
		while rig._loading:
			await process_frame
		check(rig.entries.size() == Plan.entries().size() and rig.at == -1, "whole collection")
		await screenshot("collection")
		key(KEY_P)
		check(rig.at == rig.entries.size() - 1, "last original building")
		key(KEY_B)
		key(KEY_P)
		check(rig.at == n - 1, "return to study room")
	print("[lineup] failures: ", failures)
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
