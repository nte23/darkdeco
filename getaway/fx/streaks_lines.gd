extends RefCounted
## Thin painted lines and flat patches for the outside effects (owner: fx outside; used by
## streaks.gd, sparks.gd, spill.gd). One mesh, rebuilt per frame from plain arrays.
##
##   var L := Lines.new(parent, additive, name)   # a MeshInstance3D under parent
##   L.begin()
##   L.seg(a, b, col_a, col_b, width_px)          # a line a -> b, width in SCREEN pixels
##   L.tri(a, b, c, col_a, col_b, col_c)          # a flat triangle (patches, halos)
##   L.end()                                       # uploads; hides the node when empty
##
## Lines are camera-facing ribbons expanded in the vertex shader by a fixed number of pixels, so
## a line is 1-2 px at any depth (DESIGN.md section 7, rule 8) and the mesh needs no camera from
## the script: the frame stays a pure function of what is drawn. Colours are sRGB, alpha =
## strength. additive = light (blend_add, fogged like deco_glow: the haze eats it); otherwise
## alpha-blended paint fogged like deco_overlay. Unshaded, no depth write, no shadows.

const CODE_HEAD := """
shader_type spatial;
render_mode unshaded, %s, depth_draw_never, cull_disabled%s;
#include "res://shaders/fog.gdshaderinc"
varying vec3 v_world;
varying vec4 v_p;
void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_p = CUSTOM1;
	vec4 vc = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float wpx = CUSTOM1.x;
	if (wpx > 0.0) {
		vec4 vo = MODELVIEW_MATRIX * vec4(CUSTOM0.xyz, 1.0);
		float nz = -0.06;
		if (vc.z > nz && vo.z < nz) { vc.xyz = mix(vo.xyz, vc.xyz, (nz - vo.z) / (vc.z - vo.z)); }
		if (vo.z > nz && vc.z < nz) { vo.xyz = mix(vc.xyz, vo.xyz, (nz - vc.z) / (vo.z - vc.z)); }
		vec4 pc = PROJECTION_MATRIX * vc;
		vec4 po = PROJECTION_MATRIX * vo;
		vec2 sc = pc.xy / pc.w * VIEWPORT_SIZE;
		vec2 so = po.xy / po.w * VIEWPORT_SIZE;
		vec2 dv = so - sc;
		if (CUSTOM1.w > 0.5) { dv = -dv; }
		vec2 dir = length(dv) > 1e-4 ? normalize(dv) : vec2(1.0, 0.0);
		vec2 nrm = vec2(-dir.y, dir.x);
		pc.xy += nrm * CUSTOM0.w * wpx / VIEWPORT_SIZE * pc.w;
		POSITION = pc;
	} else {
		POSITION = PROJECTION_MATRIX * vc;
	}
}
"""

const FRAG_MIX := """
void fragment() {
	ALBEDO = srgb2lin(COLOR.rgb) * v_p.y;
	ALPHA = COLOR.a;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, v_p.z);
}
"""

const FRAG_ADD := """
void fragment() {
	vec4 fg = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
	ALBEDO = srgb2lin(COLOR.rgb) * v_p.y * COLOR.a * (1.0 - fg.a * v_p.z);
}
"""

static var _mats := {}

var mi: MeshInstance3D
var mesh: ArrayMesh
var fog := 1.0          ## mix: fog weight; add: fog attenuation
var intensity := 1.0
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _c0 := PackedFloat32Array()
var _c1 := PackedFloat32Array()


static func material(additive: bool) -> ShaderMaterial:
	var key := "add" if additive else "mix"
	if _mats.has(key) and is_instance_valid(_mats[key]):
		return _mats[key]
	var sh := Shader.new()
	if additive:
		sh.code = (CODE_HEAD % ["blend_add", ", fog_disabled"]) + FRAG_ADD
	else:
		sh.code = (CODE_HEAD % ["blend_mix", ""]) + FRAG_MIX
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 2 if additive else 1
	_mats[key] = m
	return m


func _init(parent: Node3D, additive: bool, nm: String) -> void:
	mesh = ArrayMesh.new()
	mi = MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = material(additive)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	mi.visible = false
	parent.add_child(mi)


func begin() -> void:
	_v.clear()
	_c.clear()
	_c0.clear()
	_c1.clear()


func _vert(p: Vector3, col: Color, other: Vector3, side: float, wpx: float, is_end: float) -> void:
	_v.append(p)
	_c.append(col)
	_c0.append(other.x)
	_c0.append(other.y)
	_c0.append(other.z)
	_c0.append(side)
	_c1.append(wpx)
	_c1.append(intensity)
	_c1.append(fog)
	_c1.append(is_end)


## a line a -> b, wpx screen pixels wide
func seg(a: Vector3, b: Vector3, ca: Color, cb: Color, wpx: float = 1.5) -> void:
	if ca.a <= 0.002 and cb.a <= 0.002:
		return
	_vert(a, ca, b, 0.5, wpx, 0.0)
	_vert(a, ca, b, -0.5, wpx, 0.0)
	_vert(b, cb, a, 0.5, wpx, 1.0)
	_vert(a, ca, b, -0.5, wpx, 0.0)
	_vert(b, cb, a, -0.5, wpx, 1.0)
	_vert(b, cb, a, 0.5, wpx, 1.0)


func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	_vert(a, ca, a, 0.0, 0.0, 0.0)
	_vert(b, cb, b, 0.0, 0.0, 0.0)
	_vert(c, cc, c, 0.0, 0.0, 0.0)


## a soft patch on a plane: centre o, half axes ua and ub (vectors in the plane), alpha peak at
## the centre falling to 0 at the rim (a fan with one inner ring, so the top is broad and soft)
func patch(o: Vector3, ua: Vector3, ub: Vector3, col: Color, n: int = 14) -> void:
	if col.a <= 0.002:
		return
	var cin := Color(col.r, col.g, col.b, col.a * 0.72)
	var c0 := Color(col.r, col.g, col.b, 0.0)
	var inner := []
	var outer := []
	for i in n:
		var a := TAU * float(i) / float(n)
		var dv := ua * cos(a) + ub * sin(a)
		inner.append(o + dv * 0.5)
		outer.append(o + dv)
	for i in n:
		var j := (i + 1) % n
		tri(o, inner[i], inner[j], col, cin, cin)
		tri(inner[i], outer[i], outer[j], cin, c0, c0)
		tri(inner[i], outer[j], inner[j], cin, c0, cin)


## a flat painted strip with CRISP side edges: from o along dir (unit) for `length`, half width
## w0 at the start opening to w1 at the end (a trapezoid fan), side = the unit vector across it
## (in its plane); stops = [[u 0..1, Color], ...] sorted by u: the colour and alpha along the
## length only (nothing fades across the width)
func strip(o: Vector3, dir: Vector3, side: Vector3, length: float, w0: float, w1: float, stops: Array) -> void:
	if stops.size() < 2:
		return
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_c := Color()
	for i in stops.size():
		var u: float = stops[i][0]
		var col: Color = stops[i][1]
		var cen := o + dir * (length * u)
		var hw := lerpf(w0, w1, u)
		var pl := cen - side * hw
		var pr := cen + side * hw
		if i > 0 and (prev_c.a > 0.002 or col.a > 0.002):
			tri(prev_l, prev_r, pr, prev_c, prev_c, col)
			tri(prev_l, pr, pl, prev_c, col, col)
		prev_l = pl
		prev_r = pr
		prev_c = col


func end() -> void:
	mesh.clear_surfaces()
	if _v.is_empty():
		mi.visible = false
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_CUSTOM0] = _c0
	arr[Mesh.ARRAY_CUSTOM1] = _c1
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	mi.visible = true


func hide() -> void:
	if mi.visible:
		mesh.clear_surfaces()
		mi.visible = false
