extends RefCounted
## HALL SET (getaway): THE NIGHT BEHIND THE GREAT WINDOW, seen from inside the hall.
## The hall is the top of the casino tower, 480 m up: through the glass the city stands in flat
## layers, each a little lighter and hazier than the one in front, haze rising from below, a dark
## sky at the head, and close behind the glass the terrace (its floor, the balustrade on its half
## disc, the palm by the door) as near-black silhouettes. Cool tones only: the hall's warm light
## stays the focus. All in WINDOW SPACE (getaway/window_plan.gd: origin on the glass at the foot's
## middle, +X right seen from inside, -Z out), under one node placed at hall (0, 0, -165).
##
## How it shows through a wall that stands in its way (the casino's old recess wall at d 165, the
## glass plane itself, built by casino/regions/arch.gd, which is not ours to edit):
##   1. PUNCH (transparent pass, alpha 0, two passes over the glass outline at window z +0.012,
##      just in front of the old wall; Godot 4.5+ stencil): A (priority -112) is depth tested as
##      usual and marks with stencil 37 the pixels where the opening is really visible; B (-111),
##      depth test inverted and stencil equal 37, writes the far depth (DEPTH 0, reverse z) on
##      exactly those pixels. So the old wall's depth is gone inside the opening and nothing that
##      stands in front of it (the reveals, the door furniture, the car, people) is touched.
##      (One pass cannot do it: a written DEPTH is also the depth that is tested.)
##   2. NIGHT (priorities -100 .. -90, far to near): every layer is depth TESTED as usual, so it
##      only shows where the punch opened the depth (anywhere else the stone is nearer), and it
##      paints over the old wall's colour. The sky and the tower layers WRITE depth (so a flying
##      shard is hidden only by a tower it really passes behind, the nearest at 28 m); the terrace,
##      the balustrade and the palm do not (a shard flying over them or lying on the terrace is
##      never hidden by them).
##   3. Every night fragment is also clipped to the window: the ray from the camera to it must
##      cross the glass plane inside the outline (so the big sky card never shows through any
##      other gap of the hall, nor hides a gap in the hole test).
## The glass (getaway/fx/glass.gd) draws after all of this (priorities 1 and 2), translucent.
## Debug: --gw-night-debug=punch (pass A red, under the night), noclip (no window clip).

const WP = preload("res://getaway/window_plan.gd")

const WIN := Vector3(0.0, 0.0, -165.0)       ## the window frame in hall space
const PUNCH_Z := 0.012
const PUNCH_GROW := 0.04                      ## the punch reaches under the reveal's back edge
const CLIP_GROW := 0.06                       ## the night's clip outline (the reveal hides the rest)

## the sky at z -250: [y, sRGB] from the haze low to the dark head
const SKY_Z := -250.0
const SKY := [[-400.0, "#3c5764"], [-30.0, "#3c5764"], [0.0, "#38525f"], [25.0, "#314957"], [55.0, "#2a3f4d"],
	[95.0, "#223444"], [150.0, "#1a2938"], [600.0, "#141f2b"]]
const HAZE := Color("#3c5764")

## tower layers far to near: {z, tone, haze [lo, hi] (all haze below lo, own tone above hi),
## towers [[x0, x1, top, tiers]]}; blunt heads (stepped crowns, flat tops, never a needle)
const LAYERS := [
	{"z": -215.0, "tone": "#2f4552", "haze": [-40.0, 0.0], "towers": [
		[-150.0, -128.0, 8.0, 1], [-118.0, -100.0, 22.0, 2], [-86.0, -70.0, 4.0, 1], [-58.0, -36.0, 30.0, 2],
		[-22.0, -10.0, 12.0, 1], [2.0, 20.0, 26.0, 2], [30.0, 44.0, 6.0, 1], [54.0, 74.0, 34.0, 3],
		[86.0, 100.0, 14.0, 1], [112.0, 134.0, 24.0, 2], [146.0, 170.0, 10.0, 1]]},
	{"z": -125.0, "tone": "#243845", "haze": [-38.0, -6.0], "towers": [
		[-92.0, -76.0, 18.0, 2], [-62.0, -50.0, 6.0, 1], [-40.0, -26.0, 32.0, 2], [-12.0, -2.0, 0.0, 1],
		[8.0, 22.0, 20.0, 2], [34.0, 44.0, 2.0, 1], [52.0, 68.0, 38.0, 3], [80.0, 96.0, 12.0, 1]]},
	{"z": -62.0, "tone": "#1a2a33", "haze": [-34.0, -10.0], "towers": [
		[-34.0, -19.0, 30.0, 2], [-6.0, 3.0, -8.0, 1], [11.0, 23.0, 16.0, 2], [32.0, 44.0, 40.0, 3]]},
	{"z": -28.0, "tone": "#121c22", "haze": [-30.0, -14.0], "towers": [
		[-30.0, -10.5, 46.0, 2]]},
]
## lit slits (cool, pale; a few tall ones, never a grid): [layer index, x, y0, y1]
const SLITS := [[1, -33.5, 8.0, 22.0], [1, 59.0, 14.0, 30.0], [2, -27.0, 2.0, 21.0], [2, 37.5, 10.0, 31.0],
	[2, 16.5, -2.0, 9.0], [3, -14.5, 6.0, 34.0]]
const SLIT_C := [Color("#5f7b85"), Color("#58737d"), Color("#4e6871"), Color("#3e555e")]
const SLIT_W := [0.9, 0.55, 0.32, 0.18]

## the terrace (tower/regions: floor y 0 = 480, half disc radius 8 on the axis, edge at z -15.94;
## glass_shard.gdshader on_floor uses the same shape), its balustrade 1.05 high, the palm
const TER_R := 8.0
const TER_C := -7.94
const TER_NEAR := Color("#1a272e")
const TER_FAR := Color("#22323b")
const RAIL_C := Color("#0e1519")
const RAIL_H := 1.05
const PALM := Color("#0b100f")
const PALM_AT := Vector3(2.75, 0.0, -0.74)

const NIGHT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, %s, cull_disabled, fog_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
uniform float half_w = 3.56;
uniform float spring_y = 7.5;
varying vec3 v_loc;
varying vec3 v_cam;
vec3 s2l(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void vertex() {
	v_loc = VERTEX;
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	// only through the window: the ray camera -> here crosses the glass plane inside the outline
	vec3 c = v_cam;
	vec3 p = v_loc;
	if (c.z <= 0.001 || p.z >= c.z - 0.001) {
		discard;
	}
	vec3 q = c + (p - c) * (c.z / (c.z - p.z));
	bool inside = abs(q.x) <= half_w && q.y >= -0.1 && (q.y <= spring_y
		|| q.x * q.x + (q.y - spring_y) * (q.y - spring_y) <= half_w * half_w);
	if (!inside && NOCLIP < 0.5) {
		discard;
	}
	ALBEDO = s2l(COLOR.rgb);
	ALPHA = 1.0;
}
"""

## the punch, in two passes over the same outline (Godot 4.5+ stencil): A, depth TESTED as usual,
## marks the pixels where the opening is really visible (not behind the car, a door plate, the
## reveal); B, depth test inverted, writes the far depth only on those marked pixels
const STENCIL_REF := 37
const PUNCH_A := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
stencil_mode write, compare_always, 37;
void fragment() {
	ALBEDO = vec3(1.0, 0.0, 0.0);
	ALPHA = DEBUG_A;
}
"""
const PUNCH_B := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, depth_test_inverted, cull_disabled, fog_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
stencil_mode read, compare_equal, 37;
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
	DEPTH = 0.0;
}
"""

var _sh_d: Shader
var _sh_n: Shader
var _root: Node3D


var _dbg := ""


func build(b) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gw-night-debug="):
			_dbg = a.substr(17)
	_root = Node3D.new()
	_root.name = "night"
	_root.position = WIN
	b.root.add_child(_root)
	_sh_d = Shader.new()
	_sh_d.code = (NIGHT_SHADER % "depth_draw_always").replace("NOCLIP", "1.0" if _dbg.contains("noclip") else "0.0")
	_sh_n = Shader.new()
	_sh_n.code = (NIGHT_SHADER % "depth_draw_never").replace("NOCLIP", "1.0" if _dbg.contains("noclip") else "0.0")
	_punch()
	_sky()
	for i in LAYERS.size():
		_layer(i)
	_terrace()
	_palm()


# ---------------------------------------------------------------------------------------------
# meshes

class Geo:
	var v := PackedVector3Array()
	var c := PackedColorArray()

	func tri(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color) -> void:
		v.append_array([a, b, d])
		c.append_array([ca, cb, cd])

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, ca: Color, cb: Color, cd: Color, ce: Color) -> void:
		tri(a, b, d, ca, cb, cd)
		tri(a, d, e, ca, cd, ce)

	## a frontal rectangle at z, colour by height (a callable y -> Color), sliced at ys
	func rect(x0: float, x1: float, ys: Array, z: float, col: Callable) -> void:
		for j in ys.size() - 1:
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			if y1 - y0 < 0.0005:
				continue
			var c0: Color = col.call(y0)
			var c1: Color = col.call(y1)
			quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), c0, c0, c1, c1)


func _commit(g: Geo, nm: String, prio: int, depth_write: bool) -> void:
	if g.v.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = g.v
	arr[Mesh.ARRAY_COLOR] = g.c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = _sh_d if depth_write else _sh_n
	mat.render_priority = prio
	mat.set_shader_parameter("half_w", WP.HALF_W + CLIP_GROW)
	mat.set_shader_parameter("spring_y", WP.SPRING_Y)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)


## the glass outline grown a little, at PUNCH_Z: it clears the old wall's depth in the opening
func _punch() -> void:
	var g := Geo.new()
	var hw: float = WP.HALF_W + PUNCH_GROW
	var ys: float = WP.SPRING_Y
	var n := 48
	var ctr := Vector3(0.0, ys * 0.5, PUNCH_Z)
	var pts: Array = [Vector3(-hw, -0.05, PUNCH_Z), Vector3(-hw, ys, PUNCH_Z)]
	for i in range(1, n):
		var th: float = PI - PI * float(i) / float(n)
		pts.append(Vector3(hw * cos(th), ys + hw * sin(th), PUNCH_Z))
	pts.append(Vector3(hw, ys, PUNCH_Z))
	pts.append(Vector3(hw, -0.05, PUNCH_Z))
	var k := Color(0, 0, 0, 0)
	for i in pts.size():
		g.tri(ctr, pts[i], pts[(i + 1) % pts.size()], k, k, k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = g.v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	for pk in 2:
		var sh := Shader.new()
		sh.code = PUNCH_A.replace("DEBUG_A", "1.0" if _dbg.contains("punch") else "0.0") if pk == 0 else PUNCH_B
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.render_priority = -112 + pk
		var mi := MeshInstance3D.new()
		mi.name = "punch_%s" % ("ab"[pk])
		mi.mesh = m
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)


static func _ramp(y: float, stops: Array) -> Color:
	if y <= float(stops[0][0]):
		return Color(String(stops[0][1]))
	for i in range(1, stops.size()):
		if y <= float(stops[i][0]):
			var a: float = stops[i - 1][0]
			var bb: float = stops[i][0]
			return Color(String(stops[i - 1][1])).lerp(Color(String(stops[i][1])), (y - a) / (bb - a))
	return Color(String(stops[stops.size() - 1][1]))


func _sky() -> void:
	var g := Geo.new()
	var ys: Array = []
	for s in SKY:
		ys.append(float(s[0]))
	g.rect(-700.0, 700.0, ys, SKY_Z, func(y: float) -> Color: return _ramp(y, SKY))
	_commit(g, "sky", -100, true)


## one layer of towers: bodies fading into the haze toward their feet, blunt stepped crowns
func _layer(i: int) -> void:
	var L: Dictionary = LAYERS[i]
	var z: float = L["z"]
	var tone := Color(String(L["tone"]))
	var lo: float = L["haze"][0]
	var hi: float = L["haze"][1]
	var col := func(y: float) -> Color: return HAZE.lerp(tone, clampf((y - lo) / (hi - lo), 0.0, 1.0))
	var g := Geo.new()
	for t in L["towers"]:
		var x0: float = t[0]
		var x1: float = t[1]
		var top: float = t[2]
		var tiers: int = t[3]
		var w: float = x1 - x0
		var crown: float = minf(w * 0.55, 3.0 * float(tiers))
		var body: float = top - crown
		var ys: Array = [-300.0]
		for c in [lo, hi]:
			if float(c) > -299.0 and float(c) < body - 0.05:
				ys.append(float(c))
		ys.append(body)
		g.rect(x0, x1, ys, z, col)
		# stepped crown tiers, each narrower, the last one flat
		var xa := x0
		var xb := x1
		var y := body
		var step: float = crown / float(maxi(tiers, 1))
		for k in tiers:
			var inset: float = (xb - xa) * 0.16
			xa += inset
			xb -= inset
			g.rect(xa, xb, [y, y + step], z, col)
			y += step
	_commit(g, "layer_%d" % i, -99 + i * 2, true)
	# its slits, just in front of it (same priority + 1, no depth write needed: they are flat)
	var s := Geo.new()
	for sl in SLITS:
		if int(sl[0]) != i:
			continue
		var x: float = sl[1]
		var hw: float = float(SLIT_W[i]) * 0.5
		var sc: Color = SLIT_C[i]
		var fade := func(y: float) -> Color: return HAZE.lerp(sc, clampf((y - lo) / (hi - lo) * 0.7 + 0.3, 0.0, 1.0))
		s.rect(x - hw, x + hw, [float(sl[2]), float(sl[3])], z + 0.05, fade)
	_commit(s, "slits_%d" % i, -98 + i * 2, false)


## the terrace floor (half disc on a rectangle), the balustrade along its edge
func _terrace() -> void:
	var g := Geo.new()
	var edge: Array = []      # the balustrade's line, left side to right side
	edge.append(Vector3(-TER_R, 0.0, 0.0))
	edge.append(Vector3(-TER_R, 0.0, TER_C))
	var n := 32
	for i in range(1, n):
		var th: float = PI - PI * float(i) / float(n)
		edge.append(Vector3(TER_R * cos(th), 0.0, TER_C - TER_R * sin(th)))
	edge.append(Vector3(TER_R, 0.0, TER_C))
	edge.append(Vector3(TER_R, 0.0, 0.0))
	var fl := func(p: Vector3) -> Color: return TER_NEAR.lerp(TER_FAR, clampf(-p.z / 16.0, 0.0, 1.0))
	var ctr := Vector3(0.0, 0.0, -6.0)
	for i in edge.size() - 1:
		var a: Vector3 = edge[i]
		var bq: Vector3 = edge[i + 1]
		g.tri(ctr, a, bq, fl.call(ctr), fl.call(a), fl.call(bq))
	g.tri(ctr, edge[edge.size() - 1], edge[0], fl.call(ctr), fl.call(edge[edge.size() - 1]), fl.call(edge[0]))
	_commit(g, "terrace", -91, false)
	# the balustrade: a top rail, a mid rail, slim posts; vertical bands along the edge
	var r := Geo.new()
	var up := Vector3.UP
	for i in edge.size() - 1:
		var a: Vector3 = edge[i]
		var bq: Vector3 = edge[i + 1]
		for band in [[RAIL_H - 0.07, RAIL_H], [0.5, 0.55], [0.0, 0.06]]:
			r.quad(a + up * float(band[0]), bq + up * float(band[0]), bq + up * float(band[1]), a + up * float(band[1]), RAIL_C, RAIL_C, RAIL_C, RAIL_C)
		# posts every ~0.55 m along the segment
		var ln: float = a.distance_to(bq)
		var m: int = maxi(int(ln / 0.55), 1)
		var dirv: Vector3 = (bq - a) / ln
		for k in m:
			var p: Vector3 = a + dirv * (ln * (float(k) + 0.5) / float(m))
			var h: Vector3 = dirv * 0.025
			r.quad(p - h, p + h, p + h + up * RAIL_H, p - h + up * RAIL_H, RAIL_C, RAIL_C, RAIL_C, RAIL_C)
	_commit(r, "balustrade", -90, false)


## the palm beside the door (portal.gd: 0.74 m outside the glass, fronds to 2.5 m), flat
func _palm() -> void:
	var g := Geo.new()
	var xc: float = PALM_AT.x
	var z: float = PALM_AT.z
	var k := PALM
	var P := func(x: float, y: float) -> Vector3: return Vector3(x, y, z)
	g.quad(P.call(xc - 0.26, 0.0), P.call(xc + 0.26, 0.0), P.call(xc + 0.31, 0.55), P.call(xc - 0.31, 0.55), k, k, k, k)
	g.quad(P.call(xc - 0.05, 0.55), P.call(xc + 0.05, 0.55), P.call(xc + 0.03, 1.75), P.call(xc - 0.03, 1.75), k, k, k, k)
	var crown := Vector2(xc, 1.75)
	for f in [[168.0, 0.95], [142.0, 1.05], [112.0, 0.85], [84.0, 0.75], [58.0, 1.0], [30.0, 1.05], [6.0, 0.9], [196.0, 0.7], [-16.0, 0.65]]:
		var a: float = deg_to_rad(float(f[0]))
		var ln: float = float(f[1]) / 3.0
		var dir := Vector2(cos(a), sin(a))
		var p := crown
		var wid := 0.075
		for sgm in 3:
			var q: Vector2 = p + dir * ln
			var w1: float = 0.075 * (1.0 - float(sgm + 1) / 3.0) + 0.008
			var nrm := Vector2(-dir.y, dir.x)
			g.quad(P.call(p.x - nrm.x * wid, p.y - nrm.y * wid), P.call(q.x - nrm.x * w1, q.y - nrm.y * w1), P.call(q.x + nrm.x * w1, q.y + nrm.y * w1), P.call(p.x + nrm.x * wid, p.y + nrm.y * wid), k, k, k, k)
			p = q
			wid = w1
			dir = (dir + Vector2(0.0, -0.45)).normalized()
	_commit(g, "palm", -89, false)
