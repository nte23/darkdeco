extends RefCounted
## Painted dressing for the dive treatment "the wall" (owner: dive_b). Flat unshaded cards only:
##   pool(parent)      a soft warm oval (additive) for the lamps' light on the stone; the caller
##                     places and sizes the node each frame (a pure function of the car)
##   streaks(parent)   thin pale vertical lines fixed in the world in the air beside the fall line:
##                     they stand still, the falling camera makes them stream up
##   slab(parent, col) a flat alpha card of one colour (near-black foreground slabs, haze veils)

const SH_POOL := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.82, 0.56, 0.30, 1.0);
uniform float strength = 0.4;
void fragment() {
	// an oval brightest a quarter down from the top (the lamps' end), fading out on every side
	float qx = UV.x * 2.0 - 1.0;
	float qy = UV.y < 0.25 ? (0.25 - UV.y) / 0.25 : (UV.y - 0.25) / 0.75;
	float r = length(vec2(qx, qy));
	float a = clamp(1.0 - r, 0.0, 1.0);
	a = a * a * (3.0 - 2.0 * a);
	ALBEDO = col.rgb;
	ALPHA = a * strength;
}
"""

const SH_FLAT := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.05, 0.08, 0.1, 1.0);
uniform float strength = 1.0;
void fragment() {
	ALBEDO = col.rgb;
	ALPHA = col.a * strength * COLOR.a;
}
"""

const SH_LINES := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.435, 0.545, 0.576, 1.0);
uniform float strength = 0.0;
void fragment() {
	ALBEDO = col.rgb;
	ALPHA = COLOR.a * strength;
}
"""


static func _mat(code: String, prio: int) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = prio
	return m


## a unit quad in its local XY plane (x -0.5..0.5, y -1..0: the top edge at the origin), facing +Z
static func pool(parent: Node3D, name: String) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	qm.center_offset = Vector3(0.0, -0.5, 0.0)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = qm
	mi.material_override = _mat(SH_POOL, 4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi


static func slab(parent: Node3D, name: String, col: Color, pts: PackedVector3Array, alphas: PackedFloat32Array = PackedFloat32Array()) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in range(1, pts.size() - 1):
		for k in [0, i, i + 1]:
			verts.append(pts[k])
			cols.append(Color(1, 1, 1, alphas[k] if k < alphas.size() else 1.0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	var m := _mat(SH_FLAT, 6)
	m.set_shader_parameter("col", col)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi


## n thin vertical lines, fixed seed, in the box lo..hi (world), each len_min..len_max long and
## w wide; two crossed ribbons per line so they read from any side. Alpha fades at both ends.
static func streaks(parent: Node3D, name: String, n: int, lo: Vector3, hi: Vector3, len_min: float, len_max: float, w: float) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in n:
		var p := Vector3(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y), rng.randf_range(lo.z, hi.z))
		var l := rng.randf_range(len_min, len_max)
		var a := rng.randf_range(0.45, 1.0)
		for side in [Vector3(w * 0.5, 0, 0), Vector3(0, 0, w * 0.5)]:
			var top := p + Vector3(0, l, 0)
			var mid := p + Vector3(0, l * 0.35, 0)
			# bottom -> mid (fading in), mid -> top (fading out): a dash bright near its lower third
			for seg in [[p, mid, 0.0, a], [mid, top, a, 0.0]]:
				var b0: Vector3 = seg[0]
				var b1: Vector3 = seg[1]
				var a0: float = seg[2]
				var a1: float = seg[3]
				for v in [[b0 - side, a0], [b0 + side, a0], [b1 + side, a1], [b0 - side, a0], [b1 + side, a1], [b1 - side, a1]]:
					verts.append(v[0])
					cols.append(Color(1, 1, 1, v[1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = _mat(SH_LINES, 5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi
