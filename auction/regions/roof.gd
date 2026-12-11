extends "res://auction/kit.gd"
## Part "roof" of ESTREL & CIE: top_y() (L5, the eaves) .. lid top (seam body | roof at L5).
## Plan: auction/plan.gd.
##
## FORM: THE CROWN. Four lead roofs (and the four chamfer hips between them) pitched from the eaves
##   up ROOF_RISE to the plinth: no flat deck anywhere (seen from the flying car the whole roof is
##   sloped lead). Lead-grey hip ribs on the eight hips and a few big standing seams (SEAMS) on the
##   four main planes. On the plinth (its ring is the roof walk on local east, pass 4) THE PAVILION:
##   a broad low octagonal glass lantern between eight stone corner piers standing proud of the
##   glass, the glass cut by a few thin bars; a flat stone lid overhanging 4 m with a smaller flat
##   step on it: blunt, no point, no dome, no ball.
## LIGHT: the lantern is THE bright thing of the building: warm gold glass, brighter low; its light
##   paints the corner piers' sides, the plinth's top edge and the lid's soffit (area sources in
##   kit.gd); a soft halo hugging the glass, under the lid.
## KEEP-OUTS: roof_walk_rect() at roof_walk_y() (the plinth ring on local east: rails and hatch,
##   pass 4); nothing of the lift above the eaves.

func build(p_b) -> void:
	setup(p_b)
	_roof()
	_ribs()
	_lantern()


func _roof() -> void:
	var outer := Plan.body_outline()
	var inner := Plan.oct_outline(Plan.PLINTH_HALF)
	var y0 := Plan.top_y()
	var y1 := Plan.roof_top_y()
	var shd := sh("lead")
	for i in 8:
		var j := (i + 1) % 8
		var a := _v3(outer[i], y0)
		var bq := _v3(outer[j], y0)
		var c := _v3(inner[j], y1)
		var d := _v3(inner[i], y1)
		var n := (bq - a).cross(d - a).normalized()
		if n.y < 0.0:
			n = -n
		b.quad(a, bq, c, d, shd, n)
	b.poly(_ring(outer, y0), Plan.DEEP, Vector3.DOWN)
	b.poly(_ring(inner, y1), Plan.DEEP, Vector3.UP)


## The eight hips and the standing seams on the four main planes: closed ridged ribs on the lead.
func _ribs() -> void:
	var outer := Plan.body_outline()
	var inner := Plan.oct_outline(Plan.PLINTH_HALF)
	var y0 := Plan.top_y()
	var y1 := Plan.roof_top_y()
	for i in 8:
		_rib(_v3(outer[i], y0), _v3(inner[i], y1))
	for i: int in [0, 2, 4, 6]:
		var j: int = (i + 1) % 8
		for f in Plan.SEAMS:
			var a := _v3(outer[i].lerp(outer[j], f), y0)
			var z := _v3(inner[i].lerp(inner[j], f), y1)
			_rib(a, z)


## A rib from a (eaves) to z (plinth): a ridge RIB_H above the line, RIB_W wide, sunk 0.5 m into
## the lead so it sits on either plane; closed at both ends.
func _rib(a: Vector3, z: Vector3) -> void:
	var dir := (z - a).normalized()
	var side := dir.cross(UP).normalized() * (Plan.RIB_W * 0.5)
	var dn := UP * -0.5
	var up := UP * Plan.RIB_H
	var pa := [a + side + dn, a + up, a - side + dn]
	var pz := [z + side + dn, z + up, z - side + dn]
	var shd := sh("rib")
	for k in 2:
		var p0: Vector3 = pa[k]
		var p1: Vector3 = pa[k + 1]
		var q0: Vector3 = pz[k]
		var q1: Vector3 = pz[k + 1]
		var n := (q0 - p0).cross(p1 - p0).normalized()
		if n.dot((p0 + p1) * 0.5 - (a + z) * 0.5 - up * 0.3) < 0.0:
			n = -n
		b.quad(p0, q0, q1, p1, shd, n)
	b.quad(pa[0], pa[1], pa[2], pa[2], shd, -dir)
	b.quad(pz[0], pz[1], pz[2], pz[2], shd, dir)
	b.quad(pa[0], pa[2], pz[2], pz[0], Plan.DEEP, -UP)


func _lantern() -> void:
	var ry := Plan.roof_top_y()
	prism(Plan.oct_outline(Plan.PLINTH_HALF), ry - Plan.PLINTH_BELOW, ry + Plan.PLINTH_H, sh("pier"), {}, true, true, true)
	var lo := Plan.oct_outline(Plan.LANTERN_HALF)
	var y0 := Plan.lantern_y0()
	var y1 := Plan.lid_y0()
	var holes := {}
	for i in 8:
		var fr := frame(lo[i], lo[(i + 1) % 8])
		holes[i] = [_hole_at(fr, {"tc": 0.0, "w": fr[3] - Plan.LANTERN_PIER, "y0": y0 + Plan.LANTERN_SILL, "y1": y1 - Plan.LANTERN_SILL, "dep": 0.6,
			"panes": [[0.0, fr[3] - Plan.LANTERN_PIER, y0 + Plan.LANTERN_SILL, y1 - Plan.LANTERN_SILL, {"color": Plan.LIT_HOT, "cols": 3, "rows": 2, "bar": 0.012, "intensity": 0.85, "bottom_boost": 0.35, "top_dim": 0.35, "mullion": 0.4}]]})]
	prism(lo, y0, y1, sh("pier"), holes, false, false, false)
	# the eight corner piers, proud of the glass (two boxes meeting at each corner)
	var pw := Plan.LANTERN_PIER * 0.5 + 0.4
	for i in 8:
		var fr := frame(lo[i], lo[(i + 1) % 8])
		fbox(fr, 0.0, pw, -0.2, Plan.LANTERN_PIER_OUT, y0, y1, sh("edge"), false, false)
		fbox(fr, fr[3] - pw, fr[3], -0.2, Plan.LANTERN_PIER_OUT, y0, y1, sh("edge"), false, false)
	# the lid: a thick flat slab overhanging the glass, and a smaller flat step on it
	prism(Plan.oct_outline(Plan.LID_HALF), y1, Plan.lid_y1(), sh("pier"), {}, true, true, true)
	prism(Plan.oct_outline(Plan.LID_TOP_HALF), Plan.lid_y1(), Plan.lid_y1() + Plan.LID_TOP_H, sh("pier"), {}, true, false, true)
	# a soft halo hugging the glass: its top edge at the lid's underside, so the sky stays clear
	var r := Plan.LANTERN_HALF * 1.35
	halo(Vector3(0, y1 - r, -Plan.BODY_DC), r, Plan.LIT, 0.2, 2.4)
