extends RefCounted
## Lab test region "plants" (scene gardens_lab): the plant kit gardens/flora.gd at scale.
## Build alone:  python gardens/tools/render.py OUT.png --scene gardens_lab --only env,plants --timeout 400
## Game arg --plants=MODE picks the test (default scale):
##   exp     the shader experiment: three cards in the shared surface shader through a MultiMesh
##           with instance colours (red alpha 1, green alpha 0.5, blue turned away) and three cards
##           in the Gardens' plant shader (lamp 0, 1, 0.5 turned away); far copies 500 m north for the
##           fog weight (render with --tw-fog=1)
##   scale   five terraces 300 m long: 2000 palms (800 tall, 1200 small), 6000 ferns and bushes,
##           3000 vine panels on the edges, 600 flower clusters, 1500 halos, each kind one node
##   chunked the same with 60 m chunks and visibility ranges (far palms swapped for the cheap card)
##   buffer  the same 2000 palms written into a custom buffer as plain triangles (cost comparison)
##   kinds   one of every kind in a row, for close looks
## Everything stands round x 0, d 0 on L2 (Plan.base_y()); terraces step up to the north.

const Plan = preload("res://gardens/plan.gd")
const GKit = preload("res://gardens/kit.gd")
const Flora = preload("res://gardens/flora.gd")

const TER_N := 5            ## terraces
const TER_LEN := 300.0      ## m along x
const TER_DEPTH := 20.0     ## m from one riser to the next
const TER_RISE := 10.0      ## m per step

var b


func _mode() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plants="):
			return a.substr(9)
	return "scale"


func build(p_b) -> void:
	b = p_b
	b.light = 0.0
	var mode := _mode()
	Flora.reset_stats()
	var t0 := Time.get_ticks_usec()
	match mode:
		"exp":
			_experiment()
		"kinds":
			_floor(0)
			_kinds()
		"buffer":
			_terraces()
			_scale(true, false)
		"chunked":
			_terraces()
			_scale(false, true)
		_:
			_terraces()
			_scale(false, false)
	print("[plants] mode %s: region body %.1f ms, flora stats %s" % [mode, (Time.get_ticks_usec() - t0) / 1000.0, Flora.stats])


# ---------------------------------------------------------------------------------------------
# Terraces (plain concrete stand-ins)

func _y(k: int) -> float:
	return Plan.base_y() + float(k) * TER_RISE


func _floor(k: int) -> void:
	GKit.box(b, -TER_LEN * 0.5 - 20.0, TER_LEN * 0.5 + 20.0, _y(k) - 30.0, _y(k), -60.0, TER_DEPTH * TER_N + 20.0, [Plan.CONC_SHADE, Plan.CONC_LIT, Plan.CONC_SHADE_LO, Plan.CONC_LIT, Plan.DEEP])


func _terraces() -> void:
	_floor(0)
	for k in TER_N:
		var d0 := float(k) * TER_DEPTH
		GKit.box(b, -TER_LEN * 0.5, TER_LEN * 0.5, _y(0) - 30.0, _y(k + 1), d0, TER_DEPTH * TER_N + 20.0,
			[Plan.CONC_SHADE, Plan.CONC_LIT, Plan.CONC_SHADE_LO, Plan.CONC_LIT, Plan.DEEP])
		# planter parapet along the front edge of the terrace top
		GKit.box(b, -TER_LEN * 0.5, TER_LEN * 0.5, _y(k + 1) - 0.5, _y(k + 1) + 0.8, d0 - 0.3, d0 + 1.2,
			[Plan.CONC_LIT_LO, Plan.CONC_LIT, Plan.CONC_SHADE_LO, Plan.CONC_LIT, Plan.DEEP])


# ---------------------------------------------------------------------------------------------
# Scale test

func _scale(as_buffer: bool, chunked: bool) -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = 4242
	var x0 := -TER_LEN * 0.5 + 2.0
	var x1 := TER_LEN * 0.5 - 2.0
	var tall_p := PackedVector3Array()
	var tall_h := PackedFloat32Array()
	var tall_l := PackedFloat32Array()
	var small_p := PackedVector3Array()
	var small_h := PackedFloat32Array()
	var small_l := PackedFloat32Array()
	var fern_p := PackedVector3Array()
	var fern_h := PackedFloat32Array()
	var bush_p := PackedVector3Array()
	var bush_h := PackedFloat32Array()
	var flo_p := PackedVector3Array()
	var flo_h := PackedFloat32Array()
	var vine_p := PackedVector3Array()
	var vine_h := PackedFloat32Array()
	var vine_w := PackedFloat32Array()
	var vine_y := PackedFloat32Array()
	var halo_p := PackedVector3Array()
	var halo_r := PackedFloat32Array()
	for k in TER_N:
		var y := _y(k + 1)
		var d0 := float(k) * TER_DEPTH      # front edge (south) of terrace k's top
		var d1 := d0 + TER_DEPTH            # its back (the next riser)
		# tall palms: 160 per terrace, in the back band, every other one with an uplight
		for i in 160:
			var x := lerpf(x0, x1, (float(i) + rs.randf_range(0.1, 0.9)) / 160.0)
			var d := rs.randf_range(d1 - 6.0, d1 - 1.5)
			tall_p.append(Vector3(x, y, -d))
			tall_h.append(rs.randf_range(18.0, 30.0))
			var lit := i % 2 == 0
			tall_l.append(0.85 if lit else 0.1)
			if lit:
				halo_p.append(Vector3(x, y + 0.6, -d + 0.8))
				halo_r.append(rs.randf_range(1.4, 2.0))
		# small palms: 240 per terrace, in the front planting band
		for i in 240:
			var x := lerpf(x0, x1, (float(i) + rs.randf_range(0.0, 1.0)) / 240.0)
			var d := rs.randf_range(d0 + 1.5, d0 + 5.0)
			small_p.append(Vector3(x, y, -d))
			small_h.append(rs.randf_range(4.0, 8.0))
			small_l.append(rs.randf_range(0.3, 1.0))
		# ferns and bushes: 1200 per terrace (600 + 600), along both bands
		for i in 600:
			var x := rs.randf_range(x0, x1)
			var front := i % 2 == 0
			var d := rs.randf_range(d0 + 1.2, d0 + 5.5) if front else rs.randf_range(d1 - 7.0, d1 - 0.8)
			fern_p.append(Vector3(x, y, -d))
			fern_h.append(rs.randf_range(0.9, 2.0))
			x = rs.randf_range(x0, x1)
			d = rs.randf_range(d0 + 1.2, d0 + 5.5) if not front else rs.randf_range(d1 - 7.0, d1 - 0.8)
			bush_p.append(Vector3(x, y, -d))
			bush_h.append(rs.randf_range(0.9, 2.4))
		# flowers: 120 per terrace, in the front band
		for i in 120:
			flo_p.append(Vector3(rs.randf_range(x0, x1), y, -rs.randf_range(d0 + 1.2, d0 + 4.0)))
			flo_h.append(rs.randf_range(0.5, 0.9))
		# vines: 600 per terrace edge, hanging down the riser below the front edge
		for i in 600:
			var x := lerpf(x0, x1, (float(i) + rs.randf_range(0.0, 1.0)) / 600.0)
			vine_p.append(Vector3(x, y + 0.6, -(d0 - 0.35)))
			vine_h.append(rs.randf_range(3.0, 9.0))
			vine_w.append(rs.randf_range(1.0, 2.0))
			vine_y.append(rs.randf_range(-0.25, 0.25))
		# halos: lantern halos on the walk (3.5 m posts) to make 1500 in all with the uplights
		for i in 220:
			var x := lerpf(x0, x1, (float(i) + 0.5) / 220.0)
			halo_p.append(Vector3(x, y + 3.6, -(d0 + 9.0 + (1.5 if i % 2 == 0 else -1.5))))
			halo_r.append(rs.randf_range(1.0, 1.4))
	# trim the halos to 1500
	while halo_p.size() > 1500:
		halo_p.remove_at(halo_p.size() - 1)
		halo_r.remove_at(halo_r.size() - 1)

	var ck := {"chunk": 60.0} if chunked else {}
	var t := Time.get_ticks_usec()
	if as_buffer:
		_palms_as_buffer(tall_p, tall_h, small_p, small_h)
		_lap("palms (custom buffer)", t, tall_p.size() + small_p.size())
	else:
		var o := ck.duplicate()
		o.merge({"seed": 1, "lit": tall_l})
		if chunked:
			o.merge({"range": 700.0, "far_range": 3000.0})
		Flora.scatter(b, Flora.PALM_TALL, tall_p, tall_h, o)
		o = ck.duplicate()
		o.merge({"seed": 2, "lit": small_l})
		if chunked:
			o["range"] = 600.0
		Flora.scatter(b, Flora.PALM_SMALL, small_p, small_h, o)
		_lap("palms (multimesh)", t, tall_p.size() + small_p.size())
	t = Time.get_ticks_usec()
	var o2 := ck.duplicate()
	o2.merge({"seed": 3, "lit": 0.75})
	if chunked:
		o2["range"] = 350.0
	Flora.scatter(b, Flora.FERN, fern_p, fern_h, o2)
	o2["seed"] = 4
	o2["lit"] = 0.55
	Flora.scatter(b, Flora.BUSH, bush_p, bush_h, o2)
	o2["seed"] = 5
	o2["lit"] = 0.7
	Flora.scatter(b, Flora.FLOWERS, flo_p, flo_h, o2)
	o2["seed"] = 6
	o2["lit"] = 0.45
	o2["w"] = vine_w
	o2["yaw"] = vine_y
	if chunked:
		o2["range"] = 900.0
	Flora.scatter(b, Flora.VINE, vine_p, vine_h, o2)
	_lap("ferns, bushes, flowers, vines", t, fern_p.size() + bush_p.size() + flo_p.size() + vine_p.size())
	t = Time.get_ticks_usec()
	var oh := ck.duplicate()
	if chunked:
		oh["range"] = 1500.0
	Flora.halos(b, halo_p, halo_r, Plan.WARM, 0.55, oh)
	_lap("halos", t, halo_p.size())
	print("[plants] counts: tall palms %d, small palms %d, ferns %d, bushes %d, flowers %d, vines %d, halos %d" % [
		tall_p.size(), small_p.size(), fern_p.size(), bush_p.size(), flo_p.size(), vine_p.size(), halo_p.size()])
	print("[plants] triangles per mesh: tall palm %d/%d/%d, small palm %d/%d, far palm %d, fern %d/%d, bush %d, flowers %d, vine %d/%d/%d, hedge %d" % [
		Flora.tri_count(Flora.PALM_TALL, 0), Flora.tri_count(Flora.PALM_TALL, 1), Flora.tri_count(Flora.PALM_TALL, 2),
		Flora.tri_count(Flora.PALM_SMALL, 0), Flora.tri_count(Flora.PALM_SMALL, 1), Flora.tri_count(Flora.PALM_FAR, 0),
		Flora.tri_count(Flora.FERN, 0), Flora.tri_count(Flora.FERN, 1), Flora.tri_count(Flora.BUSH, 0),
		Flora.tri_count(Flora.FLOWERS, 0), Flora.tri_count(Flora.VINE, 0), Flora.tri_count(Flora.VINE, 1),
		Flora.tri_count(Flora.VINE, 2), Flora.tri_count(Flora.HEDGE, 0)])


func _lap(what: String, t: int, n: int) -> void:
	print("[plants] %s: %d items in %.1f ms" % [what, n, (Time.get_ticks_usec() - t) / 1000.0])


## The same palms as plain triangles in one custom buffer (deco_surface would cull the backs, so
## the plant shader is used through vertex colours only: lamp take-up comes from COLOR.a, the lit
## colour is lost). Only for the cost comparison.
func _palms_as_buffer(tp: PackedVector3Array, th: PackedFloat32Array, sp: PackedVector3Array, sh: PackedFloat32Array) -> void:
	var buf = b.custom_buffer(Flora.material(Flora.PALM_TALL, 1.0))
	var rs := RandomNumberGenerator.new()
	rs.seed = 99
	var verts_total := 0
	for pass_i in 2:
		var P: PackedVector3Array = tp if pass_i == 0 else sp
		var H: PackedFloat32Array = th if pass_i == 0 else sh
		var kind: int = Flora.PALM_TALL if pass_i == 0 else Flora.PALM_SMALL
		for i in P.size():
			var m: ArrayMesh = Flora.mesh(kind, i % (3 if pass_i == 0 else 2))
			var arr := m.surface_get_arrays(0)
			var mv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var mc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var tr := Transform3D(Basis(Vector3.UP, rs.randf() * TAU) * Basis.from_scale(Vector3(H[i], H[i], H[i])), P[i])
			for j in mv.size():
				buf.add_vertex(tr * mv[j], Vector3.UP, mc[j])
			verts_total += mv.size()
	print("[plants] custom buffer: %d vertices" % verts_total)


# ---------------------------------------------------------------------------------------------
# One of each kind, for close looks

func _kinds() -> void:
	var y := _y(0)
	var row := [[Flora.PALM_TALL, 22.0], [Flora.PALM_SMALL, 6.0], [Flora.FERN, 1.6], [Flora.BUSH, 1.8],
		[Flora.FLOWERS, 0.8], [Flora.HEDGE, 1.1]]
	var x := -30.0
	for e in row:
		var o := {"seed": 7, "lit": 0.8, "lit_jitter": 0.0}
		if e[0] == Flora.HEDGE:
			o["w"] = PackedFloat32Array([6.0])
		Flora.scatter(b, e[0], PackedVector3Array([Vector3(x, y, -10.0)]), PackedFloat32Array([e[1]]), o)
		Flora.halos(b, PackedVector3Array([Vector3(x, y + 0.6, -9.0)]), 1.6, Plan.WARM, 0.6)
		x += 12.0
	# vines on a wall
	GKit.box(b, 40.0, 60.0, y, y + 10.0, 10.0, 12.0, [Plan.CONC_SHADE, Plan.CONC_LIT, Plan.CONC_SHADE_LO, Plan.CONC_LIT, Plan.DEEP])
	var vp := PackedVector3Array()
	var vh := PackedFloat32Array()
	for i in 12:
		vp.append(Vector3(41.0 + i * 1.5, y + 10.0, -9.95))
		vh.append(3.0 + float(i % 4) * 1.6)
	Flora.scatter(b, Flora.VINE, vp, vh, {"yaw": PackedFloat32Array([0.0]), "lit": 0.6})


# ---------------------------------------------------------------------------------------------
# The shader experiment

func _card_mesh(white: bool) -> ArrayMesh:
	# one card 8 m wide and 8 m tall, front facing +z (clockwise seen from +z: Godot's front face)
	var v := PackedVector3Array([Vector3(-4, 0, 0), Vector3(-4, 8, 0), Vector3(4, 8, 0), Vector3(-4, 0, 0), Vector3(4, 8, 0), Vector3(4, 0, 0)])
	var n := PackedVector3Array()
	n.resize(6)
	n.fill(Vector3(0, 0, 1))
	var c := PackedColorArray()
	c.resize(6)
	c.fill(Color(1, 1, 1, 1) if white else Color(0.5, 0.5, 0.5, 1.0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	var fmt := 0
	if not white:
		var by := PackedByteArray()
		for i in 6:
			by.append_array(PackedByteArray([255, 128, 0, 255]))
		arr[Mesh.ARRAY_CUSTOM0] = by
		fmt = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return m


func _mm_node(nm: String, m: Mesh, mat: Material, xs: Array, yaws: Array, cols: Array, customs: Array, z: float, scl: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaws[i]).scaled(Vector3(scl, scl, scl)), Vector3(xs[i], _y(0), z)))
		mm.set_instance_color(i, cols[i])
		mm.set_instance_custom_data(i, customs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = mat
	b.root.add_child(mi)


func _experiment() -> void:
	_floor(0)
	var white := _card_mesh(true)
	var grey := _card_mesh(false)
	var surf: Material = b.mats["surface"]
	var fl := Flora.material(Flora.FERN, 1.0)
	# near row A: deco_surface, instance colours red a1 / green a0.5 / blue a1 turned away
	_mm_node("exp_surface", white, surf, [-30.0, -20.0, -10.0], [0.0, 0.0, PI],
		[Color(1, 0, 0, 1), Color(0, 1, 0, 0.5), Color(0, 0, 1, 1)],
		[Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 1)], 0.0, 1.0)
	# near row B: plant shader, lamp 0 / 1 / 0.5 turned away (custom: lamp, bright, hue, fog)
	_mm_node("exp_flora", grey, fl, [10.0, 20.0, 30.0], [0.0, 0.0, PI],
		[Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 1)],
		[Color(0, 1, 0, 1), Color(1, 1, 0, 1), Color(0.5, 1, 0, 1)], 0.0, 1.0)
	# far row, 500 m north, 5x size: surface white a1 / white a0.5; flora fog weight 1 / 0
	_mm_node("exp_far_surface", white, surf, [-60.0, -15.0], [0.0, 0.0],
		[Color(1, 1, 1, 1), Color(1, 1, 1, 0.5)], [Color(1, 1, 1, 1), Color(1, 1, 1, 1)], -500.0, 5.0)
	_mm_node("exp_far_flora", grey, fl, [30.0, 75.0], [0.0, 0.0],
		[Color(1, 1, 1, 1), Color(1, 1, 1, 1)], [Color(0, 1, 0, 1), Color(0, 1, 0, 0)], -500.0, 5.0)
	# halo test: 5 billboard halos in a row
	var hp := PackedVector3Array()
	for i in 5:
		hp.append(Vector3(-20.0 + i * 10.0, _y(0) + 12.0, -5.0))
	Flora.halos(b, hp, 2.5, Plan.WARM, 0.8)
