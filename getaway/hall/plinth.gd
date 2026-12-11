extends RefCounted
## HALL SET (getaway): THE PRIZE CAR'S PLINTH on the empty floor right of the medallion, in
## front of the slot machines (the lead's display spot (4.0, 0, -26.5); the car's rest pose is
## the path owner's: getaway/notes/path.md "Plinth and heading", pivot (3.4, 1.35, -26.3),
## heading 205, plinth top 0.30). The plinth is centred on the car's footprint and turned with it.
##   * two low stepped slabs with chamfered (deco) corners, top at PLINTH_TOP, a long octagon
##     a little larger than the car;
##   * a thin edge of light under the top slab's lip all round (a lit strip, the only amber),
##     which falls on the lower tread and, faintly, on the floor;
##   * one small lit sign in front of it, GRAND PRIZE in the world's deco capitals.
## Colors are final (K.begin). Floor paint here lies below reflection.gd FLOOR_PAINT_Y, so the
## mirror floor moves it to the gloss layer by itself (it was built before the mirror).

const K = preload("res://casino/regions/kit.gd")
const Letters = preload("res://press/letters.gd")
const Builder = preload("res://scripts/builder.gd")
const LAYER_GLOSS := 20         ## casino/actors/reflection.gd: seen by the main camera, not the mirror

## the car's rest pose (path notes): its pivot sits PIVOT_BACK behind the car's middle
const REST_PIVOT := Vector3(4.0, 1.35, -26.5)
const HEADING := 350.22         ## compass: 0 = -Z, 90 = +X; the nose points up the hall, a little left
const PIVOT_BACK := 0.34        ## speeder BODY_PIVOT.x: pivot behind the car's middle
const PLINTH_TOP := 0.30
const STEP := 0.15
## the slabs in the car's frame: [half length, half width, corner chamfer]
const TOP_SLAB := [3.65, 1.6, 0.55]
const BASE_SLAB := [3.87, 1.82, 0.66]

const TOP_C := Color("#1a242b")        ## the slab top (a face looking up: cool, one step over the floor)
const TREAD_C := Color("#172027")
const RISER_C := Color("#11191f")      ## the risers: near-black slate
const RISER_SIDE_C := Color("#0e161c")
## round 3: the strip and the sign are held down, so that the car under its display light is the
## warm point of S04..S09 (they were the brightest things beside it)
const LIT_HI := Color("#c98547")       ## the lit strip
const LIT_LO := Color("#93582f")
const SPILL := Color("#7b4f34")        ## STEP_LIT: the tread catching the strip's light
const SIGN_AT := Vector3(2.15, 0.0, -21.9)
const SIGN_TEXT := "GRAND PRIZE"
const SIGN_H := 0.085           ## letter height (about 10 px in the entry frame)
const SIGN_LIT := Color("#b47643")
## THE DISPLAY LIGHT: a cone of warm haze from high above down onto the car on its plinth (the
## chandelier's haze colour, centerpiece.gd HAZE_COL), a closed cone (it reads from every side,
## unlike a frontal sheet). Its alpha is 0 at its head AND at its foot (about the car's belly), at
## most DISP_A over the car's roof: no pool edge on the plinth, only a thin veil on the car
const DISP_TOP := 9.0
const DISP_HEAD := 0.14         ## the head's size relative to the foot
const DISP_FOOT := [3.55, 1.55] ## the foot's half length / half width (in the car's frame): the top slab
const DISP_A := 0.13
const DISP_FOOT_Y := 1.0
const DISP_COL := Color("#754e33")
const DISP_N := 28


func build(b) -> void:
	K.begin(b)
	var h: float = deg_to_rad(HEADING)
	var fwd := Vector2(sin(h), cos(h))          # plan (x, d): the nose direction (d = -z)
	var lat := Vector2(fwd.y, -fwd.x)
	var c := Vector2(REST_PIVOT.x, -REST_PIVOT.z) + fwd * PIVOT_BACK
	var base: PackedVector2Array = _octagon(c, fwd, lat, BASE_SLAB)
	var top: PackedVector2Array = _octagon(c, fwd, lat, TOP_SLAB)
	b.prism_y(base, 0.0, STEP, _slab_shade(TREAD_C))
	b.prism_y(top, STEP, PLINTH_TOP, _slab_shade(TOP_C))
	_edge_light(b, top, base)
	_sign(b)
	_display_light(b, c, fwd, lat)


## the display light: a closed elliptical cone, sliced in height so its alpha falls off upward
## and down to its foot. Its own small material (DISP_SHADER): the alpha also falls off where the
## cone's surface turns edge-on to the camera, so it reads as a soft shaft of light from every side
## (with the shared overlay material its outline was a hard brown trapezoid from low cameras)
func _display_light(b, c: Vector2, fwd: Vector2, lat: Vector2) -> void:
	var ys: Array = [DISP_FOOT_Y, 2.3, 4.0, 6.2, DISP_TOP]
	var al: Array = [0.0, DISP_A, DISP_A * 0.7, DISP_A * 0.3, 0.0]
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var cl := PackedColorArray()
	var fa: float = float(DISP_FOOT[0])
	var fb: float = float(DISP_FOOT[1])
	for j in ys.size() - 1:
		var k0: float = lerpf(1.0, DISP_HEAD, (float(ys[j]) - DISP_FOOT_Y) / (DISP_TOP - DISP_FOOT_Y))
		var k1: float = lerpf(1.0, DISP_HEAD, (float(ys[j + 1]) - DISP_FOOT_Y) / (DISP_TOP - DISP_FOOT_Y))
		var quad: Array = []
		for i in DISP_N:
			quad.clear()
			for e in [[i, k0, ys[j], al[j]], [i + 1, k0, ys[j], al[j]], [i + 1, k1, ys[j + 1], al[j + 1]], [i, k1, ys[j + 1], al[j + 1]]]:
				var a: float = TAU * float(e[0]) / float(DISP_N)
				var q: Vector2 = c + fwd * (cos(a) * fa * float(e[1])) + lat * (sin(a) * fb * float(e[1]))
				var n2: Vector2 = (fwd * (cos(a) / fa) + lat * (sin(a) / fb)).normalized()
				quad.append([Vector3(q.x, float(e[2]), -q.y), Vector3(n2.x, 0.0, -n2.y), Color(1, 1, 1, float(e[3]))])
			for t in [0, 1, 2, 0, 2, 3]:
				v.append(quad[t][0])
				nm.append(quad[t][1])
				cl.append(quad[t][2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_COLOR] = cl
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = DISP_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("col", DISP_COL)
	var mi := MeshInstance3D.new()
	mi.name = "display_light"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(mi)


const DISP_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec4 col : source_color;
uniform float edge_pow = 1.6;
void fragment() {
	float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = col.rgb;
	ALPHA = COLOR.a * pow(f, edge_pow);
}
"""


## a long octagon (plan x, d) around c: half length / half width / chamfer along fwd / lat
static func _octagon(c: Vector2, fwd: Vector2, lat: Vector2, s: Array) -> PackedVector2Array:
	var hl: float = s[0]
	var hw: float = s[1]
	var ch: float = s[2]
	var loc: Array = [Vector2(hl, hw - ch), Vector2(hl - ch, hw), Vector2(-hl + ch, hw), Vector2(-hl, hw - ch),
		Vector2(-hl, -hw + ch), Vector2(-hl + ch, -hw), Vector2(hl - ch, -hw), Vector2(hl, -hw + ch)]
	var out := PackedVector2Array()
	for q in loc:
		out.append(c + fwd * q.x + lat * q.y)
	return out


## one flat tone per face: the top, the risers (darker where they turn away from the hall)
static func _slab_shade(top_c: Color) -> Callable:
	return func(_p: Vector3, n: Vector3) -> Color:
		if n.y > 0.5:
			return top_c
		if n.y < -0.5:
			return RISER_SIDE_C
		return RISER_C.lerp(RISER_SIDE_C, clampf(-n.z, 0.0, 1.0))


## the lit strip under the top slab's lip (a thin band just proud of the riser, all round), its
## light on the lower tread (a band fading outward) and a faint breath on the floor
func _edge_light(b, top: PackedVector2Array, base: PackedVector2Array) -> void:
	var y0: float = PLINTH_TOP - 0.05
	var y1: float = PLINTH_TOP - 0.025
	var n: int = top.size()
	var ctr := Vector2.ZERO
	for q in top:
		ctr += q
	ctr /= float(n)
	for i in n:
		var p: Vector2 = top[i]
		var q: Vector2 = top[(i + 1) % n]
		var e: Vector2 = q - p
		var o := Vector2(e.y, -e.x).normalized()
		if o.dot((p + q) * 0.5 - ctr) < 0.0:
			o = -o
		var pa: Vector2 = p + o * 0.006
		var qa: Vector2 = q + o * 0.006
		var nrm := Vector3(o.x, 0.0, -o.y)
		b.quad(Vector3(pa.x, y0, -pa.y), Vector3(qa.x, y0, -qa.y), Vector3(qa.x, y1, -qa.y), Vector3(pa.x, y1, -pa.y), K.SG(LIT_HI, LIT_LO, y1, y0), nrm)
		# the light on the lower tread: from the riser's foot out to the base slab's edge
		var pb: Vector2 = base[i]
		var qb: Vector2 = base[(i + 1) % n]
		var yt: float = STEP + 0.003
		b.overlay_poly(PackedVector3Array([Vector3(p.x, yt, -p.y), Vector3(q.x, yt, -q.y), Vector3(qb.x, yt, -qb.y), Vector3(pb.x, yt, -pb.y)]),
			[Color(SPILL, 0.4), Color(SPILL, 0.4), Color(SPILL, 0.08), Color(SPILL, 0.08)], 1.0, 0.0)
		# the breath on the floor beyond the base slab
		var ob: Vector2 = o * 0.45
		var yf: float = 0.009
		b.overlay_poly(PackedVector3Array([Vector3(pb.x, yf, -pb.y), Vector3(qb.x, yf, -qb.y), Vector3(qb.x + ob.x, yf, -(qb.y + ob.y)), Vector3(pb.x + ob.x, yf, -(pb.y + ob.y))]),
			[Color(SPILL, 0.16), Color(SPILL, 0.16), Color(SPILL, 0.0), Color(SPILL, 0.0)], 1.0, 0.0)


## the small sign: a dark panel on two slim legs, facing the hall, lit capitals
func _sign(b) -> void:
	var x: float = SIGN_AT.x
	var d: float = -SIGN_AT.z
	var h_txt := SIGN_H
	var w: float = Letters.width(SIGN_TEXT, h_txt) * 0.5 + 0.12
	var yb := 0.5
	var yt := 0.82
	b.box_d(x - w, x + w, yb, yt, d - 0.025, d + 0.025, K.SF("#0f171d", "#0c1318", "#1a232a", "#0b1217"))
	for sx in [-1.0, 1.0]:
		var lx: float = x + sx * (w - 0.12)
		b.box_d(lx - 0.014, lx + 0.014, 0.0, yb, d - 0.014, d + 0.014, K.S("#0d141a"))
	# a hairline frame inside the panel (dim) and the lit capitals
	var fz: float = d - 0.0255
	var fr: Dictionary = K.S("#6a4630")
	var i0 := 0.035
	var t := 0.008
	b.quad(Vector3(x - w + i0, yt - i0 - t, -fz), Vector3(x + w - i0, yt - i0 - t, -fz), Vector3(x + w - i0, yt - i0, -fz), Vector3(x - w + i0, yt - i0, -fz), fr, Vector3(0, 0, 1))
	b.quad(Vector3(x - w + i0, yb + i0, -fz), Vector3(x + w - i0, yb + i0, -fz), Vector3(x + w - i0, yb + i0 + t, -fz), Vector3(x - w + i0, yb + i0 + t, -fz), fr, Vector3(0, 0, 1))
	# the letters on their own node, kept OUT of the mirror floor (casino/actors/reflection.gd:
	# layer 20 is seen by the main camera only): the sign stays, its mirrored letters read too
	# loudly in S06 (window owner, 2026-12-10)
	var ln := Node3D.new()
	ln.name = "sign_letters"
	b.root.add_child(ln)
	var lb = Builder.new(ln, String(b.region) + "_letters", b.mats, b.registry)
	K.begin(lb)
	Letters.emit(lb, SIGN_TEXT, Vector3(x, (yb + yt) * 0.5 - h_txt * 0.5, -(d - 0.026)), Vector3(0, 0, 1), h_txt, SIGN_LIT)
	lb.commit()
	for c in ln.get_children():
		if c is VisualInstance3D:
			(c as VisualInstance3D).layers = 1 << (LAYER_GLOSS - 1)
	# its light: a small tight glow on the floor in front of it
	b.overlay_poly(PackedVector3Array([Vector3(x - w, 0.009, -(d - 0.03)), Vector3(x + w, 0.009, -(d - 0.03)), Vector3(x + w * 0.8, 0.009, -(d - 0.5)), Vector3(x - w * 0.8, 0.009, -(d - 0.5))]),
		[Color(SPILL, 0.14), Color(SPILL, 0.14), Color(SPILL, 0.0), Color(SPILL, 0.0)], 1.0, 0.0)
