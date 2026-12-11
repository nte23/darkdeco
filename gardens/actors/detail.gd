extends Node3D
## THE GARDENS' detail actor: the THIN ENTRY (gardens/DESIGN.md section 3.4). It always parses and
## loads nothing by itself, so a half-finished detail or kit file can never break a render of the
## scene. Game argument --gardens-detail:
##   missing     off (the default until milestone 5): no node, nothing loaded, no log lines
##   =0          off as well, but prints the first frame's time and, 60 frames later, the frame's render info:
##               the baseline of every difference measurement
##   =1          background: loads gardens/detail/actor.gd, which builds the detail after the
##               start in worker threads
##   =sync       the same actor builds and attaches every requested piece before the first frame
##               (still frames)
## Other actors (figures) listen to piece_attached or read spots() (piece id -> figure spots).

signal piece_attached(id: String, pass_: String, node: Node3D, figure_spots: Array)

const IMPL := "res://gardens/detail/actor.gd"
const BASELINE_FRAMES := 60

var impl = null                    ## the real actor (gardens/detail/actor.gd) when on


func setup(world, opts: Dictionary) -> void:
	var mode := String(opts.get("gardens-detail", ""))
	if mode == "":
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--gardens-detail="):
				mode = a.substr("--gardens-detail=".length())
	if mode == "":
		# off by default until milestone 5: no node, no script loaded, no baseline lines
		set_process(false)
		return
	if mode == "0":
		_baseline()
	if mode != "1" and mode != "sync":
		set_process(false)
		return
	if not ResourceLoader.exists(IMPL):
		push_error("[gardens] detail: %s is missing" % IMPL)
		return
	var scr = load(IMPL)
	# a script that failed to compile (or whose preloads did) has no constants: never instantiate it
	if not (scr is GDScript) or not scr.can_instantiate() or not scr.get_script_constant_map().has("RANGES"):
		push_error("[gardens] detail: %s does not compile" % IMPL)
		return
	impl = scr.new()
	add_child(impl)
	impl.setup(world, opts, mode)


## Figure spots of every attached piece (piece id -> [{"p", "yaw", "kind"}]); {} when off.
func spots() -> Dictionary:
	return impl.spots if impl != null else {}


## --gardens-detail=0: the first frame's time and the render info BASELINE_FRAMES frames later.
func _baseline() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var n := [0]
	var each := func() -> void:
		n[0] += 1
		if n[0] == 1:
			print("[gardens] detail off: first frame at %d ms since engine start" % Time.get_ticks_msec())
		elif n[0] == BASELINE_FRAMES:
			var vp := tree.root
			print("[gardens] detail off: frame info: %d primitives, %d draw calls, %d objects; video mem %.0f MB" % [
				vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	tree.process_frame.connect(each)
