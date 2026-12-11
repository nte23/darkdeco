extends Node
## THE GARDENS' shots actor: many camera poses from ONE run of the game (gardens/tools/views.py and
## gardens/tools/site_frames.py use it). It does NOTHING unless the game gets
## --gardens-shots=FILE, where FILE is a JSON list of
##   {"name": "front", "pose": "x,y,z,yaw[,pitch]" (or a list of numbers), "free": false, "out": "C:/.../front.png"}
## with the pose exactly as the game argument --pose takes it (yaw degrees to the right of north,
## pitch degrees down; in the style lens the pitch becomes the lens shift) and "free" as --free.
##
## When active it waits START_FRAMES frames (the scene's camera rig is set up after the actors),
## makes its own Camera3D with the scene camera's lens (near, far, keep aspect, offsets, cull mask,
## attributes and environment copied once) and makes it current. For each pose it sets the
## transform and the lens exactly as the scene's rig does for --pose (openworld/fly_cam.gd setup()
## and set_style(); the open world hosts it through speeder/inspection_camera.gd, which also clamps
## the free lens' pitch to PITCH_MAX), waits SETTLE_FRAMES frames (visibility ranges, culling and
## the outskirts fog, gen/outskirts.gd, follow the current camera), saves the viewport image and
## prints "[gardens] shot NAME saved PATH". After the last pose it prints "[gardens] shots: N saved"
## and gives the view back to the scene's camera: scripts/main.gd's own --shot (the start pose)
## is then saved and ends the run as usual. The caller must pass --shot-frames (render.py --frames)
## of at least frames_needed(N) so the run does not end first.
## Works in the stand-alone scene (scripts/actors/actors.gd) and when the open world hosts the
## Gardens (openworld/lots/buildings/building.gd builds the scene's ACTORS under the building node).

const Builder = preload("res://scripts/builder.gd")
## the rig whose lens constants (FREE_FOV, PITCH_MAX, LENS_MAX) are copied; loaded only when active,
## after the scene's rig has loaded it (a preload here would compile it inside the open world's
## building time, before the rig exists)
const FLY_CAM := "res://openworld/fly_cam.gd"
const GPlan = preload("res://gardens/plan.gd")

const START_FRAMES := 3      ## frames before the first pose (the rig sets up the scene camera)
const SETTLE_FRAMES := 6     ## frames per pose before the image is taken


## Process frames a run of n poses needs before the last image is saved (views.py adds a margin).
static func frames_needed(n: int) -> int:
	return START_FRAMES + n * (SETTLE_FRAMES + 1)


func setup(_world, opts: Dictionary) -> void:
	var path := String(opts.get("gardens-shots", ""))
	if path == "":
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--gardens-shots="):
				path = a.substr("--gardens-shots=".length())
	set_process(false)
	if path == "":
		return
	_run.call_deferred(path)


func _run(path: String) -> void:
	var list = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (list is Array):
		push_error("[gardens] shots: %s is missing or not a JSON list" % path)
		return
	var tree := get_tree()
	for i in START_FRAMES:
		await tree.process_frame
	if not is_inside_tree():
		return
	var src := get_viewport().get_camera_3d()
	if src == null:
		push_error("[gardens] shots: the scene has no current camera")
		return
	var cam := Camera3D.new()
	cam.name = "ShotsCamera"
	cam.top_level = true
	cam.near = src.near
	cam.far = src.far
	cam.keep_aspect = src.keep_aspect
	cam.cull_mask = src.cull_mask
	cam.h_offset = src.h_offset
	cam.v_offset = src.v_offset
	cam.environment = src.environment
	cam.attributes = src.attributes
	cam.compositor = src.compositor
	add_child(cam)
	cam.make_current()
	var hosted := GPlan.hosted()
	var k: Dictionary = (load(FLY_CAM) as Script).get_script_constant_map()
	print("[gardens] shots: %d poses from %s (%s, camera near %.3f far %.0f)" % [
		list.size(), path, "hosted by the open world" if hosted else "stand-alone", cam.near, cam.far])
	var saved := 0
	for s in list:
		if not (s is Dictionary) or not s.has("pose") or not s.has("out"):
			push_error("[gardens] shots: an entry without pose or out: %s" % str(s))
			continue
		var c: Array = []
		if s["pose"] is Array:
			c = (s["pose"] as Array).map(func(v): return float(v))
		else:
			c = Array(String(s["pose"]).split(",")).map(func(v): return float(v))
		if c.size() < 4:
			push_error("[gardens] shots: pose %s needs x,y,z,yaw[,pitch]" % str(s["pose"]))
			continue
		_pose(cam, c, bool(s.get("free", false)), hosted, k)
		for i in SETTLE_FRAMES:
			await tree.process_frame
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var img := get_viewport().get_texture().get_image()
		var out := String(s["out"])
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var err := img.save_png(out)
		if err == OK:
			saved += 1
			print("[gardens] shot %s saved %s %dx%d" % [String(s.get("name", out.get_file())), out, img.get_width(), img.get_height()])
		else:
			push_error("[gardens] shot %s NOT saved %s (%s)" % [String(s.get("name", "")), out, error_string(err)])
	print("[gardens] shots: %d saved" % saved)
	if is_instance_valid(src) and src.is_inside_tree():
		src.make_current()
	cam.queue_free()


## The lens and transform of the scene's rig for --pose=c[0..4] (--free when free): the style lens
## is openworld/fly_cam.gd set_style(true) plus lens_shift = _pitch_to_shift(pitch); the free lens
## is set_style(false) with the pitch as a real rotation.
func _pose(cam: Camera3D, c: Array, free: bool, hosted: bool, k: Dictionary) -> void:
	var yaw := -deg_to_rad(float(c[3]))
	var p := -deg_to_rad(float(c[4])) if c.size() > 4 else 0.0
	var pitch := 0.0
	if free:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = float(k["FREE_FOV"])
		cam.frustum_offset = Vector2.ZERO
		pitch = clampf(p, -float(k["PITCH_MAX"]), float(k["PITCH_MAX"])) if hosted else p
	else:
		cam.projection = Camera3D.PROJECTION_FRUSTUM
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		var s: float = cam.near / Builder.F
		cam.size = Builder.H * s
		var base_off := Vector2((Builder.W * 0.5 - Builder.U0) * s, (Builder.V0 - Builder.H * 0.5) * s)
		var shift := clampf(tan(p) * cam.near / maxf(cam.size, 1e-6), -float(k["LENS_MAX"]), float(k["LENS_MAX"]))
		cam.frustum_offset = base_off + Vector2(0.0, shift * cam.size)
	cam.global_position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	cam.rotation = Vector3(pitch, yaw, 0.0)
