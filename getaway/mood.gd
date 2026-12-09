extends RefCounted
## MOOD (owner: shots; a director module: setup(d), update(c), release(d), restart(d)).
## What a shot needs besides its camera, each a pure function of (shot, t) so a still, a sheet
## tile and a live frame agree:
##   1. the table view's dark surround (S01): the casino's own table-stage mood rebuilt
##      (casino/camera_rail.gd _make_mood / _update_mood): a dark wash on the dais and the floor
##      around it (hall-local, floor-paint layer 1 << 19), and a soft dark screen frame around
##      the lit table island (canvas layer 90, under the post filter). On only in S01.
##   2. a per-shot grade through d.look.post_mat (GRADE): a few post values per shot, eased in
##      and out over the shot's own first and last EASE seconds of screen time where the shot
##      asks for it; every frame writes the values it touches (the shot's or the set's own), so
##      a shot that ends leaves the filter neutral.
##   3. ONE title, THE GETAWAY (decision 5: no bars, no caption boxes): small deco capitals from
##      press/letters.gd shapes(), in the sky of the wide painting S18, faded by t.
## Not in the director's module list yet: render with --gw-mods=...,res://getaway/mood.gd.

const Rail = preload("res://casino/camera_rail.gd")
const K = preload("res://casino/regions/kit.gd")
const Cam = preload("res://getaway/cam.gd")
const Letters = preload("res://press/letters.gd")

## shot -> {post key: value}; "ease": seconds to ease in / out (0: hard, on the cut)
const GRADE := {
	"S16": {"gain": Vector3(0.9, 0.9, 0.9), "ease": 0.0},                    # the one hot frame: the impact
	"S18": {"gain": Vector3(0.92, 0.92, 0.92), "vignette": 0.35, "ease": 0.25},   # the held painting, the title
}
const KEYS := ["gain", "vignette", "lift", "contrast", "saturation"]

const TITLE := "THE GETAWAY"
const TITLE_SHOT := "S18"
const TITLE_IN := [0.25, 0.55]      ## shot seconds: fades in
const TITLE_OUT := 0.35             ## fades out over the shot's last seconds
const TITLE_CAP := 34.0             ## cap height, px of the 1672 x 941 frame
const TITLE_CENTRE := Vector2(560.0, 118.0)   ## frame px of the title's centre (the sky above the crown)
const TITLE_COL := Color("#f2a04e")

var d
var wash: MeshInstance3D
var wash_mat: ShaderMaterial
var layer: CanvasLayer
var frame_rect: ColorRect
var frame_mat: ShaderMaterial
var title: Control
var _title_polys: Array = []
var _title_a := 0.0
var _released := false


func setup(p_d) -> void:
	d = p_d
	_make_wash()
	layer = CanvasLayer.new()
	layer.name = "GetawayMood"
	layer.layer = 90          # under the post filter (scripts/look.gd: layer 100), so it is graded with the picture
	d.add_child(layer)
	frame_rect = ColorRect.new()
	frame_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = Rail.SH_MOOD_FRAME
	frame_mat = ShaderMaterial.new()
	frame_mat.shader = sh
	frame_mat.set_shader_parameter("tint", Vector3(Rail.MOOD_FRAME.r, Rail.MOOD_FRAME.g, Rail.MOOD_FRAME.b))
	frame_mat.set_shader_parameter("inside", Rail.MOOD_INSIDE)
	frame_mat.set_shader_parameter("outside", Rail.MOOD_OUTSIDE)
	frame_rect.material = frame_mat
	frame_rect.visible = false
	layer.add_child(frame_rect)
	title = Control.new()
	title.name = "Title"
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.visible = false
	title.draw.connect(_draw_title)
	layer.add_child(title)
	_title_polys = _make_title()


## the wash on the dais and the floor around it (camera_rail.gd _make_mood, part 1), hall-local
func _make_wash() -> void:
	var parent: Node3D = d.stage.fx_hall if d.stage != null and d.stage.get("fx_hall") != null else null
	if parent == null:
		return
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var c := Vector3(Rail.TABLE.x, 0.0, Rail.TABLE.z)
	var lift := 0.02
	var a_w := Rail.MOOD_WASH_A
	var rings: Array = [
		[0.9, 1.7, K.DAIS_TOP, 0.7, 0.88],
		[1.7, 2.6, K.DAIS_TOP, 0.88, a_w],
		[2.6, float(K.DAIS_R[K.DAIS_R.size() - 1]), K.DAIS_TOP, a_w, a_w],
	]
	for i in range(K.DAIS_R.size() - 1, 0, -1):
		rings.append([float(K.DAIS_R[i]), float(K.DAIS_R[i - 1]), K.DAIS_STEP * i, a_w, a_w])
	rings.append([float(K.DAIS_R[0]), 9.0, 0.01, a_w, 0.75])
	rings.append([9.0, 22.0, 0.01, 0.75, 0.0])
	var seg := 96
	for r in rings:
		for i in seg:
			var a0: float = TAU * float(i) / seg
			var a1: float = TAU * float(i + 1) / seg
			var d0 := Vector3(cos(a0), 0.0, sin(a0))
			var d1 := Vector3(cos(a1), 0.0, sin(a1))
			var up := Vector3(0.0, float(r[2]) + lift, 0.0)
			var p00: Vector3 = c + d0 * float(r[0]) + up
			var p01: Vector3 = c + d1 * float(r[0]) + up
			var p10: Vector3 = c + d0 * float(r[1]) + up
			var p11: Vector3 = c + d1 * float(r[1]) + up
			var ci := Color(1.0, 1.0, 1.0, float(r[3]))
			var co := Color(1.0, 1.0, 1.0, float(r[4]))
			for v in [[p00, ci], [p10, co], [p11, co], [p00, ci], [p11, co], [p01, ci]]:
				verts.append(v[0])
				cols.append(v[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sh := Shader.new()
	sh.code = Rail.SH_MOOD_WASH
	wash_mat = ShaderMaterial.new()
	wash_mat.shader = sh
	wash_mat.render_priority = 5
	wash_mat.set_shader_parameter("tint", Rail.MOOD_WASH)
	wash = MeshInstance3D.new()
	wash.name = "GetawayTableWash"
	wash.mesh = mesh
	wash.material_override = wash_mat
	wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.layers = 1 << 19
	wash.visible = false
	parent.add_child(wash)


func _make_title() -> Array:
	var polys: Array = Letters.shapes(TITLE, TITLE_CAP, {"track": 0.55, "stroke": 0.12})
	var w := Letters.width(TITLE, TITLE_CAP, {"track": 0.55, "stroke": 0.12})
	var out: Array = []
	for poly: PackedVector2Array in polys:
		var q := PackedVector2Array()
		for v in poly:
			q.append(TITLE_CENTRE + Vector2(v.x - w * 0.5, TITLE_CAP * 0.5 - v.y))   # y up -> screen down
		out.append(q)
	return out


func _draw_title() -> void:
	# the canvas is the viewport; the frame math is in 1672 x 941 px: scale to the real size
	var sz := title.get_viewport_rect().size
	var k := Vector2(sz.x / Cam.W, sz.y / Cam.H)
	var col := Color(TITLE_COL.r, TITLE_COL.g, TITLE_COL.b, _title_a)
	for poly: PackedVector2Array in _title_polys:
		var q := PackedVector2Array()
		for v in poly:
			q.append(v * k)
		title.draw_colored_polygon(q, col)


func update(c) -> void:
	if _released or c.free_flight:
		_all_off()
		return
	var shot := String(c.shot)
	# 1. the table's dark surround
	var m := 1.0 if shot == "S01" and c.set_id == "hall" else 0.0
	if wash != null:
		wash.visible = m > 0.0
		wash_mat.set_shader_parameter("strength", m)
	frame_rect.visible = m > 0.0
	if m > 0.0:
		frame_mat.set_shader_parameter("strength", m)
		_frame_on_table(c)
	# 2. the grade
	_grade(c)
	# 3. the title
	var a := 0.0
	if shot == TITLE_SHOT:
		var t_end: float = float(d.shot_at(c.t)[4]) - float(d.shot_at(c.t)[1])
		a = smoothstep(TITLE_IN[0], TITLE_IN[1], c.st) * (1.0 - smoothstep(t_end - TITLE_OUT, t_end, c.st))
	if absf(a - _title_a) > 1e-4 or title.visible != (a > 0.0):
		_title_a = a
		title.visible = a > 0.0
		title.queue_redraw()


## keep the frame's lit island on the table (camera_rail.gd _update_mood, part 2)
func _frame_on_table(c) -> void:
	var p: Dictionary = Cam.to_world(c.cam, c.hall_xf, c.win_xf, c.car)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		for h in [0.0, 0.6]:
			var q: Vector2 = Cam.project(p, c.hall_xf * (Rail.TABLE + Vector3(cos(a) * Rail.MOOD_KEEP, h, sin(a) * Rail.MOOD_KEEP * 0.82)))
			if q.is_finite():
				lo = lo.min(q)
				hi = hi.max(q)
	if lo.x < hi.x:
		var size := Vector2(Cam.W, Cam.H)
		frame_mat.set_shader_parameter("center", (lo + hi) * 0.5 / size)
		frame_mat.set_shader_parameter("radius", (hi - lo) * 0.5 / size)


func _grade(c) -> void:
	var mat: ShaderMaterial = d.look.post_mat if d.look != null else null
	if mat == null:
		return
	var base: Dictionary = d.look.post if d.look.get("post") != null else {}
	var g: Dictionary = GRADE.get(String(c.shot), {})
	var w := 0.0
	if not g.is_empty():
		var e := float(g.get("ease", 0.0))
		var sh: Array = d.shot_at(c.t)
		var dur: float = float(sh[4]) - float(sh[1])
		w = 1.0 if e <= 0.0 else smoothstep(0.0, e, c.st) * (1.0 - smoothstep(dur - e, dur, c.st))
	for k in KEYS:
		if not base.has(k):
			continue
		var v = base[k]
		if w > 0.0 and g.has(k):
			if v is Vector3:
				v = (v as Vector3).lerp(g[k], w)
			else:
				v = lerpf(float(v), float(g[k]), w)
		mat.set_shader_parameter(k, v)


func _all_off() -> void:
	if wash != null:
		wash.visible = false
	if frame_rect != null:
		frame_rect.visible = false
	if title != null and title.visible:
		title.visible = false
	_title_a = 0.0


func release(_d) -> void:
	_released = true
	_all_off()
	if d.look != null and d.look.post_mat != null and d.look.get("post") != null:
		for k in KEYS:
			if d.look.post.has(k):
				d.look.post_mat.set_shader_parameter(k, d.look.post[k])


func restart(_d) -> void:
	_released = false
