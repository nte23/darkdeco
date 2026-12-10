extends RefCounted
## Painted dressing for the dive outside the tower (module ext, getaway/ext/ext.gd; moved from
## getaway/lab/dive_final_paint.gd). Flat unshaded cards only, built once; the caller moves /
## fades them as a pure function of c.
##   veil(parent, name, cx, y, cz, size, col)   a flat haze plane at height y (alpha set per frame)
##   strip(parent, name, a, b, h, col)           a thin warm lit line from a to b, h tall (lip lamps, side views)
##   band(parent, name, a, b, depth, col)        a flat lit band on a crest (lip lamps seen from above)
##   halo(parent, name, size)                    a small camera-facing lamp halo
##   pool(parent, name)                          a soft warm oval (additive); unused today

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


## a lamp's halo that stays in the world (the teeth's lanterns, the foot's lamp): a billboard like
## halo() but depth-tested (stone in front hides it), pulled PULL m toward the eye so the stone the
## lamp sits on does not cut it, and hazed by the city's fog (shaders/fog.gdshaderinc)
const SH_LAMP := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fog.gdshaderinc"
uniform vec3 core : source_color = vec3(1.0, 0.925, 0.714);
uniform vec3 rim : source_color = vec3(0.867, 0.576, 0.243);
uniform float strength = 0.8;
uniform float pull = 1.2;
varying vec3 v_world;
void vertex() {
	v_world = MODEL_MATRIX[3].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vp.xyz += normalize(-centre) * min(pull, max(length(centre) - 0.5, 0.0));
	POSITION = PROJECTION_MATRIX * vp;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float c = 1.0 - smoothstep(0.10, 0.24, r);
	float h = (1.0 - smoothstep(0.24, 1.0, r)) * 0.30;
	vec4 fg = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
	ALBEDO = (core * c + rim * h) * strength * (1.0 - 0.85 * fg.a);
}
"""

static var _lamp_mat: ShaderMaterial = null


## a world lamp halo, `size` m across, at `pos` (world); shares one material
static func lamp_halo(parent: Node3D, name: String, pos: Vector3, size: float) -> MeshInstance3D:
	if _lamp_mat == null or not is_instance_valid(_lamp_mat):
		_lamp_mat = _mat(SH_LAMP, 12)
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = qm
	mi.material_override = _lamp_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	mi.position = pos
	parent.add_child(mi)
	return mi
