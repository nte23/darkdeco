extends RefCounted
## HERO CAR: the painted light of the car (owner: car; getaway/DESIGN.md section 7).
## Every glow is its own MeshInstance3D with its own ShaderMaterial, so that the car's states
## (car_state.gd) can set each one's strength per frame with one uniform ("gain") and nothing
## has to be rebuilt. Additive, unshaded, no shadows, takes the scene's fog like deco_glow.
##
## Modes of the one shader:
##   0 FLAT   a radial glow lying in the mesh's own plane (the lift pads)
##   1 HALO   a radial glow that always faces the camera (lamp halos): never a streak edge-on
##   2 BEAM   one plane along an axis that turns about that axis toward the camera (head-lamp
##            beams, the lift downwash): warm at the lens, soft sides, a soft end, no hard edge
##   3 DISC   a flat lens disc with a 1-2 px soft rim (the lit lens over the dark lens)
##   4 PANE   a flat painted strip or pane (u along, v across): soft ends and soft sides by
##            end_pow / side_pow (0 = flat): glass tint, the lit share on top rims
## BEAM with face_cam 0 lies in a fixed plane (axis dir, across `side`): a fan painted on a floor.
## All of them are on visual layer 1 (the hall's mirror floor shows them).

const FLAT := 0
const HALO := 1
const BEAM := 2
const DISC := 3
const PANE := 4

static var _shader: Shader = null


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	return _shader


const CODE := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform, shadows_disabled;
#include "res://shaders/fog.gdshaderinc"
uniform int mode = 0;
uniform vec3 col = vec3(1.0);
uniform vec3 col_far = vec3(1.0);
uniform float gain = 1.0;
uniform float falloff = 2.0;
uniform float radius = 0.2;
uniform float sx = 1.0;
uniform float sy = 1.0;
uniform vec3 dir = vec3(-1.0, 0.0, 0.0);
uniform float len = 17.0;
uniform float w0 = 0.06;
uniform float w1 = 1.9;
uniform float end_pow = 1.8;
uniform float side_pow = 1.6;
uniform float fog_att = 1.0;
uniform int face_cam = 1;
uniform vec3 side = vec3(0.0, 0.0, 1.0);
// view-dependent beams (city): the beam shortens and fades as the view lines up with its axis
uniform float view_w = 0.0;
uniform float view_kmin = 0.3;
uniform float view_gmin = 0.5;
// view-gated halos: axis (parent space) and gate; on while cos(axis, to camera) < gate.x, off above gate.y
uniform vec4 face = vec4(-1.0, 0.0, 0.0, 0.0);
uniform vec2 gate = vec2(0.0, 0.5);
varying vec3 v_world;
varying vec2 v_uv;
varying float v_k;

void vertex() {
	v_uv = UV;
	v_k = 1.0;
	if (mode == 1) {
		vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		VERTEX = c + vec3((UV.x * 2.0 - 1.0) * radius * sx, (1.0 - UV.y * 2.0) * radius * sy, 0.0);
		v_world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		if (face.w > 0.5) {
			vec3 cw = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
			vec3 ax = normalize((MODEL_MATRIX * vec4(face.xyz, 0.0)).xyz);
			float cv = dot(ax, normalize(INV_VIEW_MATRIX[3].xyz - cw));
			v_k = 1.0 - smoothstep(gate.x, gate.y, cv);
		}
	} else if (mode == 2) {
		float u = UV.x;
		float v = UV.y * 2.0 - 1.0;
		float kl = 1.0;
		if (view_w > 0.0) {
			vec3 lw = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
			vec3 ax = normalize((MODEL_MATRIX * vec4(dir, 0.0)).xyz);
			float cv = abs(dot(ax, normalize(INV_VIEW_MATRIX[3].xyz - lw)));
			float open = 1.0 - smoothstep(0.45, 0.93, cv);
			kl = mix(1.0, mix(view_kmin, 1.0, open), view_w);
			v_k = mix(1.0, mix(view_gmin, 1.0, open), view_w);
		}
		vec3 a = dir * len * kl * u;
		vec3 s = side;
		if (face_cam == 1) {
			vec3 cam = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
			s = cross(dir, cam - a);
			if (length(s) < 1e-5) {
				s = vec3(0.0, 0.0, 1.0);
			}
		}
		s = normalize(s);
		vec3 p = a + s * v * mix(w0, w1 * kl, u);
		v_world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	} else {
		v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float a = 1.0;
	vec3 cc = col;
	if (mode == 2) {
		float u = v_uv.x;
		float v = v_uv.y * 2.0 - 1.0;
		a = pow(max(1.0 - u, 0.0), end_pow) * pow(max(1.0 - v * v, 0.0), side_pow);
		cc = mix(col, col_far, smoothstep(0.0, 0.7, u));
	} else if (mode == 3) {
		float r = length(v_uv * 2.0 - 1.0);
		a = 1.0 - smoothstep(1.0 - falloff, 1.0, r);
	} else if (mode == 4) {
		float u = clamp(v_uv.x, 0.0, 1.0);
		float v = clamp(v_uv.y * 2.0 - 1.0, -1.0, 1.0);
		if (end_pow > 0.0) {
			a *= pow(max(sin(3.14159265 * u), 1e-4), end_pow);
		}
		if (side_pow > 0.0) {
			a *= pow(max(1.0 - v * v, 1e-4), side_pow);
		}
	} else {
		float r = length(v_uv * 2.0 - 1.0);
		a = pow(max(1.0 - r, 0.0), max(falloff, 0.01));
	}
	vec4 fg = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
	ALBEDO = srgb2lin(cc) * gain * a * v_k * (1.0 - fg.a * fog_att);
}
"""


static func _mat(mode: int, col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("col_far", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("gain", 0.0)
	return m


static func _inst(parent: Node3D, nm: String, mesh: Mesh, mat: ShaderMaterial, pos: Vector3, margin: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = margin
	mi.layers = 1
	mi.visible = false
	parent.add_child(mi)
	return mi


static var _quad: QuadMesh = null


static func _quad_mesh() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2.0, 2.0)
	return _quad


## A camera-facing round halo at pos (parent space), radius in metres.
static func halo(parent: Node3D, nm: String, pos: Vector3, r: float, col: Color, falloff := 2.2) -> MeshInstance3D:
	var m := _mat(HALO, col)
	m.set_shader_parameter("radius", r)
	m.set_shader_parameter("falloff", falloff)
	return _inst(parent, nm, _quad_mesh(), m, pos, r + 0.5)


## A flat radial glow lying in the plane (u, v) through pos; rx, ry its radii along u and v.
static func flat(parent: Node3D, nm: String, pos: Vector3, u: Vector3, v: Vector3, rx: float, ry: float, col: Color, falloff := 2.2) -> MeshInstance3D:
	var mi := _inst(parent, nm, _quad_mesh(), _mat(FLAT, col), pos, 0.5)
	(mi.material_override as ShaderMaterial).set_shader_parameter("falloff", falloff)
	mi.basis = Basis(u.normalized() * rx, v.normalized() * ry, u.cross(v).normalized())
	return mi


## A flat lens disc of radius r at pos facing direction f; edge = the soft rim's share of r.
static func disc(parent: Node3D, nm: String, pos: Vector3, f: Vector3, r: float, col: Color, edge := 0.12, sy := 1.0) -> MeshInstance3D:
	var m := _mat(DISC, col)
	m.set_shader_parameter("falloff", edge)
	var mi := _inst(parent, nm, _quad_mesh(), m, pos, 0.3)
	var fn := f.normalized()
	var u := fn.cross(Vector3.UP)
	if u.length_squared() < 1e-6:
		u = fn.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := u.cross(fn).normalized()
	mi.basis = Basis(u * r, v * (r * sy), fn)
	return mi


static var _strip: ArrayMesh = null


## the grid the BEAM mode bends into place: only its UVs matter (u along, v across)
static func _strip_mesh() -> ArrayMesh:
	if _strip == null:
		var nu := 16
		var nv := 6
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in nu + 1:
			for j in nv + 1:
				var u := float(i) / nu
				var v := float(j) / nv
				verts.append(Vector3(-u, v - 0.5, 0.0))
				uvs.append(Vector2(u, v))
		for i in nu:
			for j in nv:
				var a := i * (nv + 1) + j
				var b := a + nv + 1
				idx.append_array([a, b, b + 1, a, b + 1, a + 1])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		_strip = ArrayMesh.new()
		_strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _strip


## One painted beam from pos along dir (parent space): length, width at the lens and at the end,
## warm col at the lens cooling to col_far, alpha falling as (1-u)^end_pow with soft sides.
static func beam(parent: Node3D, nm: String, pos: Vector3, dir: Vector3, length: float, wa: float, wb: float,
		col: Color, col_far: Color, end_pow := 1.8, side_pow := 1.6) -> MeshInstance3D:
	var m := _mat(BEAM, col)
	m.set_shader_parameter("col_far", Vector3(col_far.r, col_far.g, col_far.b))
	m.set_shader_parameter("dir", dir.normalized())
	m.set_shader_parameter("len", length)
	m.set_shader_parameter("w0", wa)
	m.set_shader_parameter("w1", wb)
	m.set_shader_parameter("end_pow", end_pow)
	m.set_shader_parameter("side_pow", side_pow)
	return _inst(parent, nm, _strip_mesh(), m, pos, length + wb + 1.0)


## The beam laid flat: in the plane of dir and side (a fan painted on a floor), not turned to
## the camera.
static func flat_beam(mi: MeshInstance3D, side_v: Vector3) -> void:
	var m := mi.material_override as ShaderMaterial
	m.set_shader_parameter("face_cam", 0)
	m.set_shader_parameter("side", side_v.normalized())


## A painted strip along pts (parent space); half[i] is the half-width vector at pts[i]. u runs
## along (0..1 by arc length), v across. end_pow / side_pow: soft ends / soft sides (0 = flat).
static func strip(parent: Node3D, nm: String, pts: PackedVector3Array, half: PackedVector3Array, col: Color,
		end_pow := 0.6, side_pow := 1.0) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var total := 0.0
	var acc: Array = [0.0]
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
		acc.append(total)
	for i in pts.size():
		var u: float = float(acc[i]) / maxf(total, 1e-6)
		verts.append(pts[i] - half[i])
		uvs.append(Vector2(u, 0.0))
		verts.append(pts[i] + half[i])
		uvs.append(Vector2(u, 1.0))
	for i in pts.size() - 1:
		var a := i * 2
		idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := _mat(PANE, col)
	m.set_shader_parameter("end_pow", end_pow)
	m.set_shader_parameter("side_pow", side_pow)
	return _inst(parent, nm, mesh, m, Vector3.ZERO, 0.5)


## Gate a halo by the view: lit while the angle between axis (parent space) and the direction
## to the camera has a cosine below lo, gone above hi (seen from behind and below, not head-on).
static func face_gate(mi: MeshInstance3D, axis: Vector3, lo: float, hi: float) -> void:
	var m := mi.material_override as ShaderMaterial
	var a := axis.normalized()
	m.set_shader_parameter("face", Vector4(a.x, a.y, a.z, 1.0))
	m.set_shader_parameter("gate", Vector2(lo, hi))


## Set any shader parameter of a glow (no-op on null).
static func set_param(mi: MeshInstance3D, nm: String, v) -> void:
	if mi == null:
		return
	(mi.material_override as ShaderMaterial).set_shader_parameter(nm, v)


## Set a glow's strength (0 hides it: no draw at all).
static func set_gain(mi: MeshInstance3D, g: float) -> void:
	if mi == null:
		return
	var on := g > 0.002
	mi.visible = on
	if on:
		(mi.material_override as ShaderMaterial).set_shader_parameter("gain", g)
