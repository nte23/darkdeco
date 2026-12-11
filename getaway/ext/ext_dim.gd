extends RefCounted
## EXT DIM: the casino tower's lit slits low on its south face, dimmed for the getaway's second
## fall only (owner: outside; asked by the camout owner on the blackboard: in S24 and S25 the ring-2
## lit slit panels are the brightest thing in the frame and run under the prompt band). Nothing in
## tower/ is touched: at setup the shaft's own window mesh is read once (scripts/builder.gd
## window(): 6 vertices per lit window), every lit window on the SOUTH face below Y_TOP is found,
## and a flat dark wash (DEEP, fogged like the stone) is laid 6 cm in front of each, a little wider
## than the window so the slot's spill on the pier fronts beside it goes dull too. Its strength is
## a pure function of t: ALPHA inside [T0, T1) (both are cuts: S24 begins, S26 begins), 0 elsewhere.

const T0 := 39.3
const T1 := 43.55
const ALPHA := 0.82
const Y_TOP := 402.0         ## the whole south face below the ring-1 heads (400): ring 2 and the slots above it
const SLOT_DEEP := 9.5       ## a lit slot (1 m wide) is this deep: its side walls take the slot's spill
const X_LOT := Vector2(-136.0, -14.0)
const SIDE := 2.5            ## the wash runs this far beyond each side of a window, fading out
const DEEP := Color("#10181d")

const SH := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/fog.gdshaderinc"
uniform vec3 col : source_color = vec3(0.0627, 0.0941, 0.1137);
uniform float alpha = 0.0;
varying vec3 v_world;
void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 fg = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
	ALBEDO = mix(col, fg.rgb, fg.a);
	ALPHA = alpha * COLOR.a;
}
"""

var mi: MeshInstance3D = null
var mat: ShaderMaterial = null
var count := 0


## find the shaft's window meshes under the city and build the wash under parent; false if none
func setup(city: Node3D, parent: Node3D) -> bool:
	if city == null:
		return false
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for n in city.find_children("shaft", "Node3D", true, false):
		var w := (n as Node).get_node_or_null("windows")
		if not (w is MeshInstance3D):
			continue
		var wm: MeshInstance3D = w
		if wm.mesh == null or wm.mesh.get_surface_count() < 1:
			continue
		var arr: Array = wm.mesh.surface_get_arrays(0)
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var xf: Transform3D = wm.global_transform
		var i := 0
		while i + 5 < vv.size():
			var nw: Vector3 = (xf.basis * nn[i]).normalized()
			if nw.z > 0.9:
				var lo := Vector3(INF, INF, INF)
				var hi := Vector3(-INF, -INF, -INF)
				for k in 6:
					var p: Vector3 = xf * vv[i + k]
					lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
					hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
				if hi.y <= Y_TOP and lo.x >= X_LOT.x and hi.x <= X_LOT.y:
					# a lit slot (1 m, its mouth 0.1 m behind the pier fronts) or a slit on a pier front
					var slot: bool = hi.x - lo.x > 0.9
					_rect(verts, cols, lo.x, hi.x, lo.y, hi.y, hi.z + (0.16 if slot else 0.06))
					if slot:
						for xw in [lo.x + 0.04, hi.x - 0.04]:
							_wall(verts, cols, float(xw), lo.y, hi.y, hi.z + 0.05, hi.z - SLOT_DEEP)
					count += 1
			i += 6
	if count == 0:
		return false
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sh := Shader.new()
	sh.code = SH
	mat = ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = 3
	mat.set_shader_parameter("col", DEEP)
	mi = MeshInstance3D.new()
	mi.name = "SlitDim"
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return true


## a window's wash: the window itself at full strength, a band each side fading to nothing
static func _rect(v: PackedVector3Array, c: PackedColorArray, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var xs := [x0 - SIDE, x0, x1, x1 + SIDE]
	var al := [0.0, 1.0, 1.0, 0.0]
	for k in 3:
		var a := Vector3(float(xs[k]), y0, z)
		var b := Vector3(float(xs[k + 1]), y0, z)
		var cc := Vector3(float(xs[k + 1]), y1, z)
		var d := Vector3(float(xs[k]), y1, z)
		var ca := Color(1, 1, 1, float(al[k]))
		var cb := Color(1, 1, 1, float(al[k + 1]))
		v.append_array(PackedVector3Array([a, b, cc, a, cc, d]))
		c.append_array(PackedColorArray([ca, cb, cb, ca, cb, ca]))


## a slot's side wall (the plane x), from its mouth z0 back to z1: the slot's own spill goes dull
static func _wall(v: PackedVector3Array, c: PackedColorArray, x: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var a := Vector3(x, y0, z0)
	var b := Vector3(x, y0, z1)
	var cc := Vector3(x, y1, z1)
	var d := Vector3(x, y1, z0)
	var w := Color(1, 1, 1, 1)
	v.append_array(PackedVector3Array([a, b, cc, a, cc, d]))
	c.append_array(PackedColorArray([w, w, w, w, w, w]))


func update(c) -> void:
	if mi == null:
		return
	var t: float = c.t
	var on: bool = String(c.set_id) == "city" and not c.free_flight and t >= T0 and t < T1
	mi.visible = on
	if on:
		mat.set_shader_parameter("alpha", ALPHA)


func hide() -> void:
	if mi != null:
		mi.visible = false
