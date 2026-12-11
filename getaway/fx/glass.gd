extends RefCounted
## THE GLASS (glass owner; getaway/DESIGN.md sections 2 GLASS, 4, 7): the window's panes and
## bars, intact in the hall before the impact, then the slow-motion break: cracks running out
## from the point of impact and jumping the bars, the panes the car goes through bursting, their
## neighbours cracking and dropping pieces, the bars snapping and bending out, shards and grains
## flying out with the car and falling past the terrace, a veil of dust, one hot flare.
##
## Pure: everything is a function of (c.s, c.t, c.q). Per frame this sets three or four shader
## uniforms; the motion is closed form in getaway/fx/glass_shard.gdshader (one mesh per side).
## The mesh is rebuilt only if the impact moves (a quick-time result that changes the path).
##
## Sides: the hall (under stage.fx_hall at the hall's window frame; shown always) and the tower
## (under stage.fx_world at stage.win_city; shown only from the impact on, as a card 0.2 m out of
## the tower's own merged window, which it hides).
## The impact is asked of the path at run time (getaway/path.gd car(s, q)): the story time the
## car's nose crosses the glass plane near T_GLASS, the car's section there, its speed.

const Plan = preload("res://getaway/window_plan.gd")
const GMesh = preload("res://getaway/fx/glass_mesh.gd")
const SH_SHARD = preload("res://getaway/fx/glass_shard.gdshader")
const SH_FLARE = preload("res://getaway/fx/glass_flare.gdshader")
const SH_DUST = preload("res://getaway/fx/glass_dust.gdshader")

const WIN_HALL_LOCAL := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -165.0))
const NOSE_DEFAULT := 3.35    ## the path's hull half length HZ (its EVENTS.glass uses it)
## the car's hull section (path notes: x -1.30..1.30, y pivot -0.93 .. +0.67)
const HULL_HX := 1.30
const HULL_HY := 0.80
const HULL_DY := -0.13
const FLARE_SECONDS := 0.34    ## screen seconds
const AABB_CULL := AABB(Vector3(-60, -80, -120), Vector3(120, 140, 140))

var d                       ## the director
var imp: Dictionary = {}
var s_imp := 0.0
var t_imp := 0.0
var q_key := ""
var sides: Dictionary = {}  ## side -> {root, mi, mat, flare, flare_mat, dust, dust_mat}


var u_force := -1000.0
var debug := false


func setup(p_d) -> void:
	d = p_d
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gw-glass-u="):
			u_force = float(a.substr(13))
		elif a == "--gw-glass-debug":
			debug = true
	_compute(d.q)
	if d.stage.hall != null and d.stage.fx_hall != null:
		_make_side("hall", d.stage.fx_hall, d.stage.hall_xf.affine_inverse() * d.stage.win_hall)
	for k in sides:
		_tube(sides[k]["mat"])
	print("[getaway] glass: impact s %.4f (t %.3f) at window (%.2f, %.2f), car %.1f m/s, %s" % [
		s_imp, t_imp, Vector2(imp["p"]).x, Vector2(imp["p"]).y, float(imp["v"]), _stats()])


## the city side (the tower's card), once the city set exists (the director calls it after
## setup in a one-step build, after the city build in real play's opening: fx is EARLY)
func city_ready(p_d) -> void:
	if d == null:
		d = p_d
	if sides.has("city") or d.stage.city == null:
		return
	_make_side("city", d.stage.fx_world, d.stage.win_city)
	_tube(sides["city"]["mat"])
	print("[getaway] glass: city side %s" % sides["city"]["stats"])


## a clear tube for a camera flying through the cloud (the P1 one-shot): the timeline may give
## GLASS_TUBE := [Vector3 a, Vector3 b, radius] in window space; pieces are pushed out of it
func _tube(m: ShaderMaterial) -> void:
	var tb = d.timeline.get("GLASS_TUBE", null)
	if tb is Array and (tb as Array).size() >= 3:
		var ta: Vector3 = tb[0]
		var tdir: Vector3 = (Vector3(tb[1]) - ta).normalized()
		_set_all(m, "tube_a", ta)
		_set_all(m, "tube_d", tdir)
		_set_all(m, "tube_r", float(tb[2]))


func _stats() -> String:
	var out := []
	for k in sides:
		out.append("%s %s" % [k, sides[k]["stats"]])
	return ", ".join(out)


func update(c) -> void:
	var key := _qkey(c.q)
	if key != q_key:
		var old: Vector2 = imp["p"]
		var olds := s_imp
		_compute(c.q)
		if old.distance_to(imp["p"]) > 0.01 or absf(olds - s_imp) > 1e-4:
			_rebuild()
	var u: float = c.s - s_imp
	var ft: float = c.t - t_imp
	if u_force > -100.0:
		# --gw-glass-u=X (glass owner's studies): the break at X story s after the impact,
		# the flare as if the slow motion ran at rate 0.08
		u = u_force
		ft = u_force / 0.08
	if c.still and debug:
		print("[glass] t %.4f s %.4f u %.4f ft %.4f" % [c.t, c.s, u, ft])
	var flare := 0.0
	if ft > 0.0:
		flare = smoothstep(0.0, 0.025, ft) * (1.0 - smoothstep(0.06, FLARE_SECONDS, ft))
	for k in sides:
		var sd: Dictionary = sides[k]
		var shown := true
		if k == "city":
			shown = c.set_id == "city" and u >= 0.0
		(sd["root"] as Node3D).visible = shown
		if not shown:
			continue
		_set_all(sd["mat"], "u_time", u)
		(sd["dust_mat"] as ShaderMaterial).set_shader_parameter("u_time", u)
		(sd["dust"] as Node3D).visible = u > 0.0
		(sd["flare_mat"] as ShaderMaterial).set_shader_parameter("amount", flare)
		(sd["flare"] as Node3D).visible = flare > 0.001


## a shader parameter on a material and every next pass of it (the hall's glass has two)
static func _set_all(m: Material, key: String, value) -> void:
	while m != null:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter(key, value)
		m = m.next_pass


func release(_d) -> void:
	pass


func restart(_d) -> void:
	pass


# ---------------------------------------------------------------------------------------------
# the impact, asked of the path

func _qkey(q: Dictionary) -> String:
	var ks: Array = q.keys()
	ks.sort()
	var out := ""
	for k in ks:
		out += "%s:%s," % [k, String((q[k] as Dictionary).get("state", ""))]
	return out


## the car's nose in window space at story time s: [nose: Vector3, pivot: Vector3] or []
func _nose(s: float, q: Dictionary, nose_len: float) -> Array:
	var cr: Dictionary = d.path_scr.car(s, q)
	if cr.is_empty():
		return []
	var xf: Transform3D = cr.get("xf", Transform3D.IDENTITY)
	var w: Transform3D
	if String(cr.get("space", "world")) == "hall":
		w = WIN_HALL_LOCAL.affine_inverse() * xf
	else:
		w = d.stage.win_city.affine_inverse() * xf
	return [w.origin - w.basis.z * nose_len, w.origin]


func _compute(q: Dictionary) -> void:
	q_key = _qkey(q)
	var tg: float = float(d.timeline.get("T_GLASS", 26.5))
	var s_g: float = d.clock.s_of(tg)
	imp = {"p": Vector2(0.0, 5.1), "c": Vector2(0.0, 5.1), "hx": HULL_HX, "hy": HULL_HY, "v": 30.0, "h": Vector3(0, 0, -1)}
	s_imp = s_g
	var lag := PackedFloat32Array()
	if d.path_scr != null:
		var nose_len := NOSE_DEFAULT
		var cm: Dictionary = (d.path_scr as GDScript).get_script_constant_map()
		if cm.has("NOSE"):
			nose_len = float(cm["NOSE"])
		elif cm.has("HZ"):
			nose_len = float(cm["HZ"])
		# bracket the crossing (nose z from > 0 inside to <= 0 outside) near s_g
		var lo := NAN
		var hi := NAN
		var prev = null
		var sp := s_g - 1.5
		while sp <= s_g + 1.5:
			var n := _nose(sp, q, nose_len)
			if not n.is_empty():
				var z: float = (n[0] as Vector3).z
				if prev != null and float(prev[1]) > 0.0 and z <= 0.0:
					lo = float(prev[0])
					hi = sp
					break
				prev = [sp, z]
			sp += 0.01
		if not is_nan(lo):
			for i in 30:
				var m := 0.5 * (lo + hi)
				var n := _nose(m, q, nose_len)
				if n.is_empty() or (n[0] as Vector3).z > 0.0:
					lo = m
				else:
					hi = m
			s_imp = hi
			var before := _nose(s_imp - 0.004, q, nose_len)
			var nose: Vector3 = before[0]
			var piv: Vector3 = before[1]
			var p := Vector2(nose.x, nose.y)
			p.x = clampf(p.x, -Plan.HALF_W + 0.3, Plan.HALF_W - 0.3)
			p.y = clampf(p.y, 0.3, Plan.APEX_Y - 0.5)
			imp["p"] = p
			imp["c"] = Vector2(piv.x, piv.y + HULL_DY)
			imp["h"] = (nose - piv).normalized()
			var a := _nose(s_imp - 0.02, q, nose_len)
			imp["v"] = clampf(((a[0] as Vector3).z - nose.z) / 0.016, 5.0, 90.0)
		else:
			print("[getaway] glass: the path's nose never crosses the glass near T_GLASS; impact at s %.3f by default" % s_g)
		# the lag table: when the nose is i * LAG_STEP past the glass
		var tab := PackedFloat32Array()
		var ds := 0.002
		var u := 0.0
		var want := 0.0
		while tab.size() < 120 and u < 2.0:
			var n := _nose(s_imp + u, q, nose_len)
			var past: float = -(n[0] as Vector3).z if not n.is_empty() else u * float(imp["v"])
			while past >= want and tab.size() < 120:
				tab.append(u)
				want += GMesh.LAG_STEP
			u += ds
		lag = tab
	if lag.size() < 2:
		lag = PackedFloat32Array([0.0, GMesh.LAG_STEP / float(imp["v"])])
	imp["lag"] = lag
	t_imp = d.clock.t_of(s_imp)


# ---------------------------------------------------------------------------------------------
# the nodes

func _make_side(side: String, parent: Node3D, xf: Transform3D) -> void:
	var root := Node3D.new()
	root.name = "glass_" + side
	root.transform = xf
	parent.add_child(root)
	var hall := side == "hall"
	var mat := ShaderMaterial.new()
	mat.shader = SH_SHARD
	mat.set_shader_parameter("fog_k", 0.0 if hall else 1.0)
	if hall:
		# TRANSLUCENT (window owner, 2026-12-10): the night of getaway/hall/night_city.gd shows
		# through the glass. Two passes of the same mesh and the same motion, both in the
		# transparent pass AFTER the night (render priority 1 and 2):
		#   1 (depth written): what is opaque: bars, the hole's edge pieces in flight, every shard
		#     and plate in flight, grains in flight;
		#   2 (no depth): the glass still in place, a thin cool tint (COLOR.a: glass_mesh.gd
		#     _inplace, heavier at the head), drawn over anything that flies behind it.
		# The crack web is one step LIGHTER than what is seen through (an absolute colour now,
		# the tint is too dark to lighten); a crazed pane turns milkier (crazed_col / crazed_a).
		mat = _hall_pass(1)
		mat.next_pass = _hall_pass(2)
	else:
		# outside: the window card dims after the impact (darker at the head) so the hole and
		# the flare stay the hottest thing; crazed glass goes dark and cool, the hole stays clean
		mat.set_shader_parameter("crack_col", _lin_ok(Color("#3a2414")))
		mat.set_shader_parameter("crack_w", 1.2)
		mat.set_shader_parameter("crack_dim", 0.62)
		mat.set_shader_parameter("crazed_col", _lin_ok(Color("#3c4a50")))
		mat.set_shader_parameter("crazed_mix", 0.35)
		mat.set_shader_parameter("dim_lo", 0.78)
		mat.set_shader_parameter("dim_hi", 0.55)
		mat.set_shader_parameter("dim_t", 0.12)
		mat.set_shader_parameter("edge_col", _lin_ok(Color("#1a1009")))
		mat.set_shader_parameter("fog_fly", 0.4)
		mat.set_shader_parameter("tone_hi", _lin_ok(Color("#1f2e38")))
		mat.set_shader_parameter("tone_lo", _lin_ok(Color("#2c404b")))
		mat.set_shader_parameter("light_dir", Vector3(0.0, 0.25, 0.97))
	var mi := MeshInstance3D.new()
	mi.name = "panes"
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB_CULL
	root.add_child(mi)
	# the flare: two camera-facing discs at the point of impact
	var fmat := ShaderMaterial.new()
	fmat.shader = SH_FLARE
	if hall:
		fmat.render_priority = 3      # after the translucent glass
	var flare := MeshInstance3D.new()
	flare.name = "flare"
	flare.material_override = fmat
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.custom_aabb = AABB_CULL
	flare.visible = false
	root.add_child(flare)
	# the dust veil
	var dmat := ShaderMaterial.new()
	dmat.shader = SH_DUST
	dmat.set_shader_parameter("fog_k", 0.0 if hall else 1.0)
	if hall:
		dmat.render_priority = 3
	dmat.set_shader_parameter("dust_col", _lin_ok(Color("#4a3e35") if hall else Color("#2e3c44")))
	var dust := MeshInstance3D.new()
	dust.name = "dust"
	dust.material_override = dmat
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.custom_aabb = AABB_CULL
	dust.visible = false
	root.add_child(dust)
	sides[side] = {"root": root, "mi": mi, "mat": mat, "flare": flare, "flare_mat": fmat, "dust": dust, "dust_mat": dmat, "stats": {}}
	_fill(side)


## one of the hall's two passes (see _make_side): the shard shader's code with ALPHA written
## (pass 1: only the opaque pieces, depth written; pass 2: only the glass in place, no depth)
static var _hall_sh: Dictionary = {}

static func _hall_pass(n: int) -> ShaderMaterial:
	if not _hall_sh.has(n):
		var code: String = SH_SHARD.code
		code = code.replace("render_mode blend_mix, depth_draw_opaque,", "render_mode blend_mix, %s," % ("depth_draw_always" if n == 1 else "depth_draw_never"))
		if n == 1:
			code = code.replace("// @HALL_ALPHA", "if (v_alpha < 0.995) { discard; }\n\tALPHA = 1.0;")
		else:
			code = code.replace("// @HALL_ALPHA", "if (v_alpha >= 0.995) { discard; }\n\tALPHA = a_out;")
		var sh := Shader.new()
		sh.code = code
		_hall_sh[n] = sh
	var m := ShaderMaterial.new()
	m.shader = _hall_sh[n]
	m.render_priority = n
	m.set_shader_parameter("fog_k", 0.0)
	m.set_shader_parameter("see_through", 1.0)
	m.set_shader_parameter("crack_col", _lin_ok(Color("#56717c")))
	m.set_shader_parameter("crack_rel", 0.0)
	m.set_shader_parameter("crack_w", 1.0)
	m.set_shader_parameter("crack_dim", 1.0)
	m.set_shader_parameter("crazed_col", _lin_ok(Color("#2e434e")))
	m.set_shader_parameter("crazed_mix", 0.35)      # round 3 (inside): 0.45 / 0.4 read milky at the break
	m.set_shader_parameter("crazed_a", 0.34)
	m.set_shader_parameter("edge_col", _lin_ok(Color("#0c1317")))
	m.set_shader_parameter("light_dir", Vector3(0.0, 0.3, 0.95))
	# shards in flight: one flat tone each, from a dark silhouette to a pale cool face, so every
	# piece reads against the night (dark head, pale haze low)
	m.set_shader_parameter("tone_lo", _lin_ok(Color("#16222a")))
	m.set_shader_parameter("tone_hi", _lin_ok(Color("#4b636d")))     # round 3 (inside): #5a737d, the palest shards went milky
	return m


## shader vec3 colours are sRGB here (the shader converts)
static func _lin_ok(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _rebuild() -> void:
	for k in sides:
		_fill(k)
	print("[getaway] glass: rebuilt for %s (impact at window %s, s %.4f)" % [q_key, imp["p"], s_imp])


func _fill(side: String) -> void:
	var sd: Dictionary = sides[side]
	var res := GMesh.build(imp, side)
	(sd["mi"] as MeshInstance3D).mesh = res["mesh"]
	sd["stats"] = res["stats"]
	var view := 1.0 if side == "hall" else -1.0
	var z: float = 0.05 if side == "hall" else -0.2
	var p: Vector2 = imp["p"]
	(sd["flare"] as MeshInstance3D).mesh = _flare_mesh(Vector3(p.x, p.y, z + 0.02 * view))
	(sd["dust"] as MeshInstance3D).mesh = _dust_mesh(side, z)


func _flare_mesh(at: Vector3) -> ArrayMesh:
	# [radius m, sRGB colour, strength, falloff]: a tight hot core, a small warm halo
	var discs := [[1.15, Color("#d08e4d"), 0.55, 2.4], [0.45, Color("#f6c27a"), 0.95, 1.3]]
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var uvs := PackedVector2Array()
	var cu := PackedFloat32Array()
	for dc in discs:
		var r: float = dc[0]
		var q := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for idx in [0, 1, 2, 0, 2, 3]:
			var o: Vector2 = q[idx]
			v.append(Vector3(o.x * r, o.y * r, 0.0))
			col.append(Color(dc[1], dc[2]))
			uvs.append(o * 0.5 + Vector2(0.5, 0.5))
			GMesh._c(cu, at, float(dc[3]))
	return _arrays(v, col, uvs, PackedVector2Array(), cu, PackedFloat32Array())


func _dust_mesh(side: String, z: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cu0 := PackedFloat32Array()
	var cu1 := PackedFloat32Array()
	var c: Vector2 = imp["c"]
	var V: float = imp["v"]
	var n := 9
	for i in n:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.7)
		var p := c + Vector2(cos(a) * HULL_HX, sin(a) * HULL_HY) * r
		var vel := Vector3(cos(a), sin(a) * 0.6, 0.0) * rng.randf_range(1.0, 4.0) + Vector3(0, 0.3, -V * rng.randf_range(0.25, 0.7))
		var born := float((imp["lag"] as PackedFloat32Array)[mini(int(rng.randf_range(0.0, 20.0)), (imp["lag"] as PackedFloat32Array).size() - 1)])
		var grow := rng.randf_range(1.5, 3.5)
		var peak := rng.randf_range(0.07, 0.13) if side == "city" else rng.randf_range(0.12, 0.22)
		var life := rng.randf_range(0.25, 0.5)
		var segs := 18
		for k in segs:
			var t0 := TAU * float(k) / float(segs)
			var t1 := TAU * float(k + 1) / float(segs)
			for pt in [Vector2.ZERO, Vector2(cos(t0), sin(t0)), Vector2(cos(t1), sin(t1))]:
				v.append(Vector3(pt.x, pt.y, 0.0))
				col.append(Color(1, 1, 1, 1.0 if pt == Vector2.ZERO else 0.0))
				uvs.append(Vector2.ZERO)
				uv2s.append(Vector2(peak, life))
				GMesh._c(cu0, Vector3(p.x, p.y, z), born)
				GMesh._c(cu1, vel, grow)
	return _arrays(v, col, uvs, uv2s, cu0, cu1)


static func _arrays(v: PackedVector3Array, col: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array, cu0: PackedFloat32Array, cu1: PackedFloat32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uvs
	if not uv2s.is_empty():
		arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_CUSTOM0] = cu0
	var fl := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if not cu1.is_empty():
		arr[Mesh.ARRAY_CUSTOM1] = cu1
		fl |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
	return m
