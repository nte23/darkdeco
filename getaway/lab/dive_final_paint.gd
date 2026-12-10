extends RefCounted
## Painted dressing for THE DIVE, final cut (owner: dive_final). Flat unshaded cards only, built
## once; the caller moves / fades them as a pure function of c.
##   veil(parent, y, size)     a flat haze plane at height y (teal, blend_mix, alpha set per frame)
##   strip(parent, a, b, h)    a thin warm lit line from a to b, h tall (the pier heads' lip lamps)
##   pool(parent)              a soft warm oval (additive): the lamps' light on the stone
## Copied and trimmed from getaway/lab/dive_a.gd (veils) and dive_b_paint.gd (pool).

const SH_VEIL := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col;
uniform float alpha = 0.0;
void fragment() {
	ALBEDO = col;
	ALPHA = alpha;
}
"""

const SH_STRIP := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 col;
uniform float alpha = 1.0;
void fragment() {
	// a lit lip: full along its length, a hard top edge, a short soft fall-off below
	float v = UV.y;
	ALBEDO = col;
	ALPHA = alpha * (1.0 - smoothstep(0.55, 1.0, v));
}
"""

const SH_POOL := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.82, 0.56, 0.30, 1.0);
uniform float strength = 0.4;
void fragment() {
	float qx = UV.x * 2.0 - 1.0;
	float qy = UV.y < 0.25 ? (0.25 - UV.y) / 0.25 : (UV.y - 0.25) / 0.75;
	float r = length(vec2(qx, qy));
	float a = clamp(1.0 - r, 0.0, 1.0);
	a = a * a * (3.0 - 2.0 * a);
	ALBEDO = col.rgb;
	ALPHA = a * strength;
}
"""


static func _mat(code: String, prio: int) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = prio
	return m


static func lin(col: Color) -> Vector3:
	var l := col.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## a horizontal haze plane, size x size, centred on (cx, y, cz)
static func veil(parent: Node3D, name: String, cx: float, y: float, cz: float, size: float, col: Color) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = pm
	mi.position = Vector3(cx, y, cz)
	var m := _mat(SH_VEIL, 0)
	m.set_shader_parameter("col", lin(col))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi


## a vertical strip from a to b (world, the same y), h tall, its top edge at y, facing south (+z)
static func strip(parent: Node3D, name: String, a: Vector3, b: Vector3, h: float, col: Color) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = Vector2(a.distance_to(b), h)
	qm.center_offset = Vector3(0.0, -h * 0.5, 0.0)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = qm
	var mid := (a + b) * 0.5
	var dir := (b - a).normalized()
	mi.transform = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), mid)
	var m := _mat(SH_STRIP, 8)
	m.set_shader_parameter("col", lin(col))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi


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


## a flat (horizontal) lit band from a to b (world, the same y), `depth` deep toward -z (north)
## from the line a-b: the lip seen from above
static func band(parent: Node3D, name: String, a: Vector3, b: Vector3, depth: float, col: Color) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(a.distance_to(b), depth)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = pm
	mi.position = (a + b) * 0.5 + Vector3(0.0, 0.05, -depth * 0.5)
	var m := _mat(SH_VEIL, 8)
	m.set_shader_parameter("col", lin(col))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi


const SH_HALO := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform vec3 core : source_color = vec3(1.0, 0.925, 0.714);
uniform vec3 rim : source_color = vec3(0.867, 0.576, 0.243);
uniform float strength = 0.0;
void vertex() {
	// a billboard: the quad always faces the camera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	// two tight rings: a hot core and an amber rim, nothing beyond the quad's radius
	float r = length(UV * 2.0 - 1.0);
	float c = 1.0 - smoothstep(0.10, 0.22, r);
	float h = (1.0 - smoothstep(0.22, 1.0, r)) * 0.35;
	ALBEDO = (core * c + rim * h) * strength;
}
"""


## a small camera-facing lamp halo (two rings), `size` m across; the caller places it
static func halo(parent: Node3D, name: String, size: float) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = qm
	mi.material_override = _mat(SH_HALO, 12)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi
