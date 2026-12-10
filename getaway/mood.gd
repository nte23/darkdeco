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
##   4. the dive S19..S25 (t 32.0-43.3, city set, scripted phase): the thinned fog of the shots
##      that look down (S20, S22, S24; the city's own fog in every other frame, put back on
##      leaving, at release and restart) and the near-black proscenium polygons of each shot
##      (_dive_polys, a second Control on layer 90). The haze veils and lip lamps: getaway/ext/.
## Not in the director's module list yet: render with --gw-mods=...,res://getaway/mood.gd.

## setup needs no city (stage.fx_hall, d.look and a canvas layer only): set up before the city is
## built, so S01's surround is in the opening's painting (DESIGN.md section 5, EARLY)
const EARLY := true

const Rail = preload("res://casino/camera_rail.gd")
const K = preload("res://casino/regions/kit.gd")
const Cam = preload("res://getaway/cam.gd")
const Letters = preload("res://press/letters.gd")
const Haze = preload("res://openworld/gen/haze.gd")

## shot -> {post key: value}; "ease": seconds to ease in / out (0: hard, on the cut)
const GRADE := {
	"S16": {"gain": Vector3(0.9, 0.9, 0.9), "ease": 0.0},                    # the one hot frame: the impact
	"S18": {"gain": Vector3(0.92, 0.92, 0.92), "vignette": 0.35, "ease": 0.25},   # the held painting, the title
	"S16B": {"gain": Vector3(0.88, 0.88, 0.88), "vignette": 0.3, "ease": 0.0},  # the close in the shards: the lit window behind held down
	"S13": {"gain": Vector3(0.9, 0.9, 0.9), "contrast": 1.08, "vignette": 0.3, "ease": 0.0},   # the far zone's grey haze pressed down
	# the dive (the lab's final cut, LOOK): hard on the cut
	"S19": {"contrast": 1.06, "vignette": 0.32, "gain": Vector3(1.0, 1.0, 1.0), "ease": 0.0},     # BRINK
	"S20": {"contrast": 1.10, "vignette": 0.40, "gain": Vector3(0.96, 0.96, 0.96), "ease": 0.0},  # DROP
	"S21": {"contrast": 1.12, "vignette": 0.42, "gain": Vector3(0.95, 0.95, 0.95), "ease": 0.0},  # NOSE1
	"S22": {"contrast": 1.12, "vignette": 0.42, "gain": Vector3(0.84, 0.84, 0.84), "ease": 0.0},  # FALL1
	"S23": {"contrast": 1.06, "vignette": 0.35, "gain": Vector3(1.0, 1.0, 1.0), "ease": 0.0},     # LEDGE
	"S24": {"contrast": 1.12, "vignette": 0.42, "gain": Vector3(0.84, 0.84, 0.84), "ease": 0.0},  # FALL2
	"S25": {"contrast": 1.12, "vignette": 0.42, "gain": Vector3(0.95, 0.95, 0.95), "ease": 0.0},  # NOSE2
}

## the dive's haze (t DIVE_T0..DIVE_T1 on the city set, scripted phase only): in the shots that
## look down the fall the city's own fog is thinned (getaway/ext/ext.gd's flat veils step the depth
## instead); in every other frame of the stretch, and the moment it ends, the city's own fog
## (Haze._set_fog(Haze._out_t)) is put back
const DIVE_T0 := 32.0
const DIVE_T1 := 43.55   ## camout: S25 now runs 42.62-43.55
const DOWN_SHOTS := ["S20", "S22", "S24"]
const DOWN_FOG_DENSITY := 0.0010
const DOWN_FOG_BELOW := Vector4(0.0020, 30.0, 260.0, 0.0)
const DOWN_FOG_MAX := 0.55
## the near-black proscenium of the dive's shots, frame px of 1672 x 941 (never in the prompt
## band u 466-1206, v 740-800)
const DIVE_INK := Color("#0d141a")
const KEYS := ["gain", "vignette", "lift", "contrast", "saturation"]

## camin: soft haze veils in screen space, per shot (a fixed camera only): [centre px, radius px,
## colour, alpha at the centre]; S18: VALMONT's lit door (far behind the casino) sinks into the
## haze so the casino's window stays the one warm point
const VEILS := {
	"S18": [Vector2(1018.0, 752.0), Vector2(105.0, 175.0), Color("#3c5764"), 0.62],
}
const SH_VEIL := """
shader_type canvas_item;
uniform vec2 center = vec2(0.5, 0.5);
uniform vec2 radius = vec2(0.1, 0.1);
uniform vec4 col = vec4(0.235, 0.341, 0.392, 0.6);
void fragment() {
	float d = length((UV - center) / radius);
	COLOR = vec4(col.rgb, col.a * (1.0 - smoothstep(0.55, 1.0, d)));
}
"""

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
var veil_rect: ColorRect       ## camin: the per-shot haze veil (VEILS)
var veil_mat: ShaderMaterial
var title: Control
var _title_polys: Array = []
var _title_a := 0.0
var _released := false
var dive_frame: Control        ## the dive's proscenium (second Control on layer 90)
var _dive_shot := ""           ## the shot whose polygons dive_frame draws (redraw on a change only)
var _fog_touched := false      ## the dive's haze wrote the fog globals: put the city's back once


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
	veil_rect = ColorRect.new()
	veil_rect.name = "Veil"
	veil_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shv := Shader.new()
	shv.code = SH_VEIL
	veil_mat = ShaderMaterial.new()
	veil_mat.shader = shv
	veil_rect.material = veil_mat
	veil_rect.visible = false
	layer.add_child(veil_rect)
	title = Control.new()
	title.name = "Title"
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.visible = false
	title.draw.connect(_draw_title)
	layer.add_child(title)
	_title_polys = _make_title()
	dive_frame = Control.new()
	dive_frame.name = "DiveFrame"
	dive_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	dive_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dive_frame.visible = false
	dive_frame.draw.connect(_draw_dive_frame)
	layer.add_child(dive_frame)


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
	# 1b. the per-shot haze veil (camin)
	var vl: Array = VEILS.get(shot, [])
	var von: bool = not vl.is_empty() and String(c.set_id) != "studio"
	if veil_rect != null:
		veil_rect.visible = von
		if von:
			var size := Vector2(Cam.W, Cam.H)
			var vc: Color = vl[2]
			veil_mat.set_shader_parameter("center", (vl[0] as Vector2) / size)
			veil_mat.set_shader_parameter("radius", (vl[1] as Vector2) / size)
			veil_mat.set_shader_parameter("col", Vector4(vc.r, vc.g, vc.b, float(vl[3])))
	# 2. the grade
	_grade(c)
	# 4. the dive's haze and proscenium
	_dive(c)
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
	if veil_rect != null:
		veil_rect.visible = false
	if title != null and title.visible:
		title.visible = false
	_title_a = 0.0
	if dive_frame != null:
		dive_frame.visible = false
	_dive_shot = ""
	_dive_fog_back()


## 4. the dive (S19..S25, t DIVE_T0..DIVE_T1 on the city set, scripted phase): the thinned fog of
## the shots that look down and the proscenium polygons (the lab's _haze and _frame_polys)
func _dive(c) -> void:
	var shot := String(c.shot)
	var on: bool = not c.free_flight and String(c.set_id) == "city" and c.t >= DIVE_T0 and c.t < DIVE_T1
	if on:
		if shot in DOWN_SHOTS:
			RenderingServer.global_shader_parameter_set("fog_density", DOWN_FOG_DENSITY)
			RenderingServer.global_shader_parameter_set("fog_below", DOWN_FOG_BELOW)
			RenderingServer.global_shader_parameter_set("fog_max", DOWN_FOG_MAX)
		else:
			Haze._set_fog(Haze._out_t)
		_fog_touched = true
	else:
		_dive_fog_back()
	var polys: Array = _dive_polys(shot) if on else []
	if dive_frame != null:
		dive_frame.visible = not polys.is_empty()
		var want: String = shot if not polys.is_empty() else ""
		if want != _dive_shot:
			_dive_shot = want
			dive_frame.queue_redraw()


## the city's own fog back, once, after the dive touched it
func _dive_fog_back() -> void:
	if _fog_touched:
		_fog_touched = false
		Haze._set_fog(Haze._out_t)


## the near-black proscenium of each dive shot, frame px
static func _dive_polys(shot: String) -> Array:
	match shot:
		"S20":   # DROP: a corner wedge bottom left
			return [PackedVector2Array([Vector2(0, 941), Vector2(0, 640), Vector2(300, 941)])]
		"S22", "S24":   # FALL1 / FALL2: the wall's edge left; a near canyon tower's corner right
			return [PackedVector2Array([Vector2(0, 0), Vector2(150, 0), Vector2(90, 941), Vector2(0, 941)]),
				PackedVector2Array([Vector2(1672, 0), Vector2(1530, 0), Vector2(1600, 941), Vector2(1672, 941)])]
		"S23":   # LEDGE: a band down the left
			return [PackedVector2Array([Vector2(0, 0), Vector2(140, 0), Vector2(70, 941), Vector2(0, 941)])]
		"S21", "S25":   # NOSE1 / NOSE2: a band down the right
			return [PackedVector2Array([Vector2(1672, 0), Vector2(1550, 0), Vector2(1600, 941), Vector2(1672, 941)])]
	return []


func _draw_dive_frame() -> void:
	var sz := dive_frame.get_viewport_rect().size
	var k := Vector2(sz.x / Cam.W, sz.y / Cam.H)
	for poly: PackedVector2Array in _dive_polys(_dive_shot):
		var q := PackedVector2Array()
		for v in poly:
			q.append(v * k)
		dive_frame.draw_colored_polygon(q, DIVE_INK)


func release(_d) -> void:
	_released = true
	_all_off()
	_dive_fog_back()
	if d.look != null and d.look.post_mat != null and d.look.get("post") != null:
		for k in KEYS:
			if d.look.post.has(k):
				d.look.post_mat.set_shader_parameter(k, d.look.post[k])


func restart(_d) -> void:
	_released = false
	_dive_fog_back()
	if dive_frame != null:
		dive_frame.visible = false
	_dive_shot = ""
