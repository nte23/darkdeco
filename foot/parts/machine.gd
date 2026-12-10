extends RefCounted
## PART FILE "machine" of the foot kit (foot/foot.gd; the part interface is in its header).
## THE MACHINE OF A SERVICE FACE (KIT_BRIEF rule 3): ONE piece of plant at giant scale (20-45 m),
## drawn as a few big painted masses, never a stack of slats, spokes or a lit grid. Its glow sits
## deep inside and lights the stone round it (the throat, the blades, the reveals); the rest is dark.
## One machine per service face. Each can carry a service gantry / ledge (drawn, railed from its own
## outline, not walkable: nothing leads there yet) with ONE small lit door in a stepped surround.
##
## Kinds (part dict "kind": the alias or "machine/<type>"; numbers in the face frame, y = world):
## COMMON KEYS (every type)
##   t        0.0      centre along the face
##   o        face root below L1, else the face's wall: the plane the machine stands on
##   door     type's default; 0 = no door (fan: +1 / -1 = the gantry's end it stands at)
##   door_w   2.6      the door's pane, m
##   door_h   4.2
##   glow     1.0 fan, 0.85 louvre: the brightness of the light inside (0..1; 0 = dark plant)
##   glow_fog 0.3 fan, 0.55 louvre: the fog weight of the glowing surfaces (1 = fogged like stone; lower reads
##                     further in the city's haze)
##
## "fan"  THE FAN DRUM: a round housing standing proud of the face, a deep dark throat, a dim glow
##        deep inside that lights the throat's wall, three or four broad vanes as dark silhouettes.
##   y        L1 + 40  the drum's centre height
##   r        14.0     the throat's radius (the housing's outer radius is r + rim)
##   rim      3.5      the housing's lip
##   proud    9.0      how far the housing stands out of the face (= the throat's depth)
##   vanes    4        3 or 4 broad vanes
##   vane_w   0.62     a vane's tip width, share of r
##   turn     18.0     the vanes' turn, degrees
##   plate    3.0      the square stepped plate behind the drum: its margin round the housing (0: none)
##   gantry   true     a railed service gantry under the drum, the door at its end
##   door     1        the door at the gantry's +t end (-1: -t end, 0: none)
##
## "louvre"  THE LOUVRE: a deep stepped frame holding a few giant sloped blades, each a mass several
##        metres deep; warm light leaks only along the lower edge of each blade onto the blade below.
##   y0, y1   L1 + 4, L1 + 44   the opening
##   w        30.0     the opening's width
##   blades   4        3..5
##   blade_d  6.5      a blade's depth out of the face (the reveal is this + 1.2)
##   blade_h  3.4      a blade's thickness
##   drop     3.2      how far a blade's front edge hangs below its back
##   leak     1.5      the reach (m) of the warm leak under each blade's nose onto the blade below
##   frame    2.6      the frame's step width
##   ledge    true     a railed ledge along the foot of the frame, the door at its +t end
##   door     1        (+1 / -1 the ledge's end; 0 none)
##
## "duct_organ"  THE DUCT ORGAN: a few giant chamfered ducts of different heights on a manifold band,
##        running down into the haze; unlit, thin lighter chamfer edges; one small lit inspection
##        door with its surround at the foot of one duct (on the band) and a ladder up that duct.
##   band_y   L1 - 60  the manifold band's bottom
##   band_h   9.0
##   size     7.0      a duct's width
##   pitch    10.5     duct to duct
##   tops     [26, 50, 36, 14]   each duct's height above the band's top (their count = the ducts, 3..5)
##   low      ground   where the ducts end below (default: the ground, into the haze)
##   door_at  1        the duct with the door (index; -1 none)
##   ladder   true     a ladder silhouette up the door's duct
##
## Cheap mode (k.cheap): fewer segments, no gantries or ladders, flat tones for the glows.

const Light = preload("res://tower/light.gd")

const DOOR_LIT := Color("#eda44c")
const GLOW_HOT := Color("#d08e4d")       ## the heart of a machine's inner glow (LIT)
const GLOW_COLD := Color("#120d0a")      ## where the glow ends (warm near-black, never stone)
const VANE := Color("#06090b")
const IRON := Color("#0b1114")


# =============================================================================================
# layout (shared by sources() and build(), so the light sits exactly where the geometry is)
# =============================================================================================

func _o(k, f: Dictionary, p: Dictionary, top: float) -> float:
	if p.has("o"):
		return float(p["o"])
	return float(f["root"]) if top <= float(k.L1) + 0.1 else float(f["wall"])


func _fan_geo(k, f: Dictionary, p: Dictionary) -> Dictionary:
	var r := float(p.get("r", 14.0))
	var rim := float(p.get("rim", 3.5))
	var yc := float(p.get("y", float(k.L1) + 40.0))
	var g := {"t": float(p.get("t", 0.0)), "y": yc, "r": r, "R": r + rim, "proud": float(p.get("proud", 9.0)),
		"plate": float(p.get("plate", 3.0)), "glow": float(p.get("glow", 1.0))}
	g["o"] = _o(k, f, p, yc + r + rim)
	g["gantry"] = bool(p.get("gantry", true)) and not k.cheap
	g["gy"] = yc - g["R"] - 2.0                               # the gantry's deck
	var ds := float(p.get("door", 1.0))
	g["door"] = ds
	g["dw"] = float(p.get("door_w", 2.6))
	g["dh"] = float(p.get("door_h", 4.2))
	var clear: float = float(g["R"]) + (float(g["plate"]) + 2.4 if float(g["plate"]) > 0.0 else 0.0)
	g["dt"] = g["t"] + signf(ds) * (clear + 4.2)
	return g


func _louvre_geo(k, f: Dictionary, p: Dictionary) -> Dictionary:
	var y0 := float(p.get("y0", float(k.L1) + 4.0))
	var y1 := float(p.get("y1", float(k.L1) + 44.0))
	var g := {"t": float(p.get("t", 0.0)), "y0": y0, "y1": y1, "w": float(p.get("w", 30.0)),
		"n": clampi(int(p.get("blades", 4)), 3, 5), "bd": float(p.get("blade_d", 6.5)),
		"bh": float(p.get("blade_h", 3.4)), "drop": float(p.get("drop", 3.2)), "fr": float(p.get("frame", 2.6)),
		"glow": float(p.get("glow", 0.85))}
	g["o"] = _o(k, f, p, y1)
	g["ledge"] = bool(p.get("ledge", true)) and not k.cheap
	var ds := float(p.get("door", 1.0))
	g["door"] = ds
	g["dw"] = float(p.get("door_w", 2.6))
	g["dh"] = float(p.get("door_h", 4.2))
	g["ly"] = y0 - float(g["fr"]) * 2.0 - 1.0              # the ledge's deck: under the stepped sill
	g["dt"] = g["t"] + signf(ds) * (g["w"] * 0.5 + float(g["fr"]) * 2.0 + 5.0)
	# blade tops (at the back): the first under the head, evenly down to the sill
	var pitch: float = (y1 - y0) / float(g["n"])
	g["pitch"] = pitch
	var tops: Array = []
	for i in int(g["n"]):
		tops.append(y1 - 0.6 - pitch * float(i))
	g["tops"] = tops
	return g


func _organ_geo(k, f: Dictionary, p: Dictionary) -> Dictionary:
	var by := float(p.get("band_y", float(k.L1) - 60.0))
	var tops: Array = p.get("tops", [26.0, 50.0, 36.0, 14.0])
	if tops.size() > 5:
		tops = tops.slice(0, 5)
	var g := {"t": float(p.get("t", 0.0)), "by": by, "bh": float(p.get("band_h", 9.0)), "s": float(p.get("size", 7.0)),
		"pitch": float(p.get("pitch", 10.5)), "tops": tops, "low": float(p.get("low", float(k.gy)))}
	var top_max := by
	for h in tops:
		top_max = maxf(top_max, by + float(g["bh"]) + float(h))
	g["top_max"] = top_max
	g["o"] = _o(k, f, p, top_max)
	g["di"] = int(p.get("door_at", 1))
	if int(g["di"]) >= tops.size():
		g["di"] = -1
	g["dw"] = float(p.get("door_w", 2.6))
	g["dh"] = float(p.get("door_h", 4.2))
	g["ladder"] = bool(p.get("ladder", true)) and not k.cheap
	g["glow"] = float(p.get("glow", 0.85))
	return g


func _duct_t(g: Dictionary, i: int) -> float:
	var n: int = (g["tops"] as Array).size()
	return float(g["t"]) + (float(i) - float(n - 1) * 0.5) * float(g["pitch"])


# =============================================================================================
# the part interface
# =============================================================================================

func sources(k, f: Dictionary, p: Dictionary) -> Array:
	var r: Array = []
	if k.cheap:
		return r
	var N: Vector3 = k.n3(f)
	var T: Vector3 = k.t3(f)
	match String(p["type"]):
		"fan":
			var g := _fan_geo(k, f, p)
			if float(g["glow"]) > 0.01:
				# deep in the throat, facing out: lights the throat's wall, grading toward the mouth
				var c: Vector3 = k.w3(f, g["t"], _fan_back(g) + 0.8, g["y"])
				r.append(Light.area(c, N, T * float(g["r"]) * 0.55, Vector3.UP * float(g["r"]) * 0.55,
					1.25 * float(g["glow"]), float(g["proud"]) * 0.55, Vector2.ZERO, 0.25))
			if g["door"] != 0.0:
				r.append(_door_src(k, f, g["dt"], g["o"], g["gy"], g["dw"], g["dh"]))
		"louvre":
			var g := _louvre_geo(k, f, p)
			if float(g["glow"]) > 0.01:
				# one long slot under each blade's lower (front) edge, shining down onto the blade below:
				# a thin warm line along its nose, the rest of the blade dark
				var dn: Vector3 = (-Vector3.UP - N * 0.35).normalized()
				for yt in g["tops"]:
					var y: float = float(yt) - float(g["drop"]) - float(g["bh"]) - 0.15
					r.append(Light.area(k.w3(f, g["t"], float(g["o"]) + float(g["bd"]) - 1.4, y), dn, T * float(g["w"]) * 0.5,
						N * 1.2, 0.9 * float(g["glow"]), float(p.get("leak", 1.5)), Vector2(1.0, 0.0), 0.35))
			if g["door"] != 0.0:
				r.append(_door_src(k, f, g["dt"], g["o"], g["ly"], g["dw"], g["dh"]))
		"duct_organ":
			var g := _organ_geo(k, f, p)
			if int(g["di"]) >= 0:
				var df := _organ_door_face(k, g)
				r.append(_door_src(k, f, _duct_t(g, g["di"]), df, float(g["by"]) + float(g["bh"]), g["dw"], g["dh"]))
	return r


func build(k, f: Dictionary, p: Dictionary):
	match String(p["type"]):
		"fan":
			return _fan(k, f, p)
		"louvre":
			return _louvre(k, f, p)
		"duct_organ":
			return _organ(k, f, p)
		_:
			k.note("machine: unknown type %s (fan, louvre, duct_organ)" % p["type"])
	return null


# =============================================================================================
# THE FAN DRUM
# =============================================================================================

func _fan(k, f: Dictionary, p: Dictionary):
	var g := _fan_geo(k, f, p)
	var tc: float = g["t"]
	var yc: float = g["y"]
	var r: float = g["r"]
	var R: float = g["R"]
	var o: float = g["o"]
	var of: float = o + float(g["proud"])
	var ob: float = _fan_back(g)               # the throat's back (in front of the plate)
	var pl: float = g["plate"]
	var ext: float = R + pl + 2.5
	if k.in_keepout(f, tc - ext, tc + ext, yc - ext - 4.0, yc + ext, "fan"):
		return null
	var T: Vector3 = k.t3(f)
	var N: Vector3 = k.n3(f)
	var segs := 28 if k.cheap else 48
	# the square stepped plate behind the drum (two steps; deco, not a frame of small parts)
	if pl > 0.0:
		var s1 := R + pl
		k.fbox(f, tc - s1 - 2.4, tc + s1 + 2.4, o - 0.5, o + 0.7, yc - s1 - 2.4, yc + s1 + 2.4, k.SH_WALL)
		k.fbox(f, tc - s1, tc + s1, o - 0.5, o + 1.6, yc - s1, yc + s1, k.SH_PIER)
	var cb: Vector3 = k.w3(f, tc, o - 0.5, yc)
	var cf: Vector3 = k.w3(f, tc, of, yc)
	var ct: Vector3 = k.w3(f, tc, ob, yc)
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var d0: Vector3 = T * cos(a0) + Vector3.UP * sin(a0)
		var d1: Vector3 = T * cos(a1) + Vector3.UP * sin(a1)
		var dm: Vector3 = (d0 + d1).normalized()
		# the housing's outer drum (faces looking up turn DEEP in the core's shades)
		k.q(cb + d0 * R, cb + d1 * R, cf + d1 * R, cf + d0 * R, k.SH_PIER, dm)
		# the lip: a lighter edge ring outside, the plain face inside (a trapezoid: not subdivided)
		var re := R - 0.7
		k.b.quad(cf + d0 * re, cf + d0 * R, cf + d1 * R, cf + d1 * re, k.SH_EDGE, N)
		k.b.quad(cf + d0 * r, cf + d0 * re, cf + d1 * re, cf + d1 * r, k.SH_PIER, N)
		# the throat: its wall takes the inner glow (painted light through the core's q)
		k.q(cf + d0 * r, cf + d1 * r, ct + d1 * r, ct + d0 * r, k.SH_RECESS, -dm)
	# the glow deep inside: a radial gradient on the throat's back (hot heart, dark rim), with a
	# lower fog weight so it reads in the haze; vanes and hub stand in front of it as silhouettes
	_disc_glow(k, f, tc, ob + 0.02, yc, r, float(g["glow"]), float(p.get("glow_fog", 0.3)), segs)
	var nv := clampi(int(p.get("vanes", 4)), 3, 4)
	var turn := deg_to_rad(float(p.get("turn", 18.0)))
	var vw := float(p.get("vane_w", 0.62)) * r
	var org: Vector3 = k.w3(f, tc, 0.0, 0.0)
	var vsh := func(pp: Vector3, nn: Vector3) -> Color: return _dark(k, VANE, pp, nn)
	for i in nv:
		var a := turn + TAU * float(i) / float(nv)
		k.prism(org, T, N, _vane(yc, r, vw, a), ob + 1.4, ob + 2.6, vsh)
	# the hub: a short round boss on a stay behind it (dark)
	var hub: Array = []
	for i in 16:
		var a := TAU * float(i) / 16.0
		hub.append(Vector2(cos(a) * r * 0.17, yc + sin(a) * r * 0.17))
	k.prism(org, T, N, hub, ob + 1.0, ob + 3.4, vsh)
	# the gantry under the drum and the door at its end
	var note := "fan %s t%.0f y%.0f d%.0f" % [f["name"], tc, yc, 2.0 * R]
	if g["gantry"]:
		var e0 := tc - R - 2.0
		var e1 := tc + R + 2.0
		if g["door"] > 0.0:
			e1 = float(g["dt"]) + float(g["dw"]) * 0.5 + 3.0
		elif g["door"] < 0.0:
			e0 = float(g["dt"]) - float(g["dw"]) * 0.5 - 3.0
		_gantry(k, f, e0, e1, o, minf(of, o + 6.5), g["gy"])
	if g["door"] != 0.0:
		_door(k, f, g["dt"], o, g["gy"], g["dw"], g["dh"])
	return {"note": note}


func _fan_back(g: Dictionary) -> float:
	return float(g["o"]) + (1.6 if float(g["plate"]) > 0.0 else 0.0) + 0.4


## One vane: a broad paddle from the hub to near the rim (convex, so the prism's caps fan right).
func _vane(yc: float, r: float, vw: float, a: float) -> Array:
	var loc: Array = [Vector2(r * 0.14, -r * 0.09), Vector2(r * 0.80, -vw * 0.5), Vector2(r * 0.90, -vw * 0.36),
		Vector2(r * 0.93, 0.0), Vector2(r * 0.90, vw * 0.36), Vector2(r * 0.80, vw * 0.5), Vector2(r * 0.14, r * 0.09)]
	var ca := cos(a)
	var sa := sin(a)
	var out: Array = []
	for v: Vector2 in loc:
		out.append(Vector2(v.x * ca - v.y * sa, yc + v.x * sa + v.y * ca))
	return out


func _disc_glow(k, f: Dictionary, tc: float, o: float, yc: float, r: float, glow: float, fogw: float, segs: int) -> void:
	var T: Vector3 = k.t3(f)
	var N: Vector3 = k.n3(f)
	var c: Vector3 = k.w3(f, tc, o, yc)
	var hot: Color = GLOW_COLD.lerp(GLOW_HOT, clampf(glow, 0.0, 1.0))
	var mid: Color = GLOW_COLD.lerp(hot, 0.42)
	if k.cheap:
		hot = GLOW_COLD.lerp(hot, 0.6)
		mid = hot
	var rings: Array = [[0.0, hot], [0.38, mid], [0.78, GLOW_COLD.lerp(mid, 0.25)], [1.0, GLOW_COLD]]
	var old_fog: float = k.b.fog
	k.b.fog = fogw
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var d0: Vector3 = T * cos(a0) + Vector3.UP * sin(a0)
		var d1: Vector3 = T * cos(a1) + Vector3.UP * sin(a1)
		for j in rings.size() - 1:
			var ra: float = float(rings[j][0]) * r
			var rb: float = float(rings[j + 1][0]) * r
			var ca: Color = rings[j][1]
			var cbb: Color = rings[j + 1][1]
			var sh := func(pp: Vector3, _nn: Vector3) -> Color:
				return ca if (pp - c).length() < (ra + rb) * 0.5 else cbb
			if j == 0:
				k.b.tri(c, c + d0 * rb, c + d1 * rb, sh, N)
			else:
				k.b.quad(c + d0 * ra, c + d0 * rb, c + d1 * rb, c + d1 * ra, sh, N)
	k.b.fog = old_fog


## A dark iron surface that still takes the painted light (vanes, rungs).
func _dark(k, base: Color, pp: Vector3, nn: Vector3) -> Color:
	return k._lit(base, pp, nn)


# =============================================================================================
# THE LOUVRE
# =============================================================================================

func _louvre(k, f: Dictionary, p: Dictionary):
	var g := _louvre_geo(k, f, p)
	var tc: float = g["t"]
	var hw: float = float(g["w"]) * 0.5
	var y0: float = g["y0"]
	var y1: float = g["y1"]
	var o: float = g["o"]
	var fr: float = g["fr"]
	var bd: float = g["bd"]
	var bh: float = g["bh"]
	var drop: float = g["drop"]
	var rv := o + bd + 1.2                      # the reveal's front (the inner frame step)
	if k.in_keepout(f, tc - hw - 2.0 * fr, tc + hw + 2.0 * fr, y0 - 2.0 * fr, y1 + 2.0 * fr, "louvre"):
		return null
	# the frame: an outer step flush-ish on the face, the inner step deep (it holds the blades)
	var f2 := 2.0 * fr
	k.fbox(f, tc - hw - f2, tc - hw - fr, o - 0.5, o + 1.4, y0 - f2, y1 + f2, k.SH_WALL)
	k.fbox(f, tc + hw + fr, tc + hw + f2, o - 0.5, o + 1.4, y0 - f2, y1 + f2, k.SH_WALL)
	k.fbox(f, tc - hw - fr, tc + hw + fr, o - 0.5, o + 1.4, y1 + fr, y1 + f2, k.SH_WALL)
	k.fbox(f, tc - hw - fr, tc + hw + fr, o - 0.5, o + 1.4, y0 - f2, y0 - fr, k.SH_WALL)
	k.fbox(f, tc - hw - fr, tc - hw, o - 0.5, rv, y0 - fr, y1 + fr, k.SH_PIER)
	k.fbox(f, tc + hw, tc + hw + fr, o - 0.5, rv, y0 - fr, y1 + fr, k.SH_PIER)
	k.fbox(f, tc - hw, tc + hw, o - 0.5, rv, y1, y1 + fr, k.SH_PIER)
	k.fbox(f, tc - hw, tc + hw, o - 0.5, rv, y0 - fr, y0, k.SH_PIER)
	# the dark back
	k.fbox(f, tc - hw, tc + hw, o - 0.5, o + 0.3, y0, y1, k.SH_RECESS, false, false)
	# the leak's heart: a thin warm strip right under each blade's nose, set back in the gap (the
	# light itself falls on the blade below through the core's painted light)
	var ob := o + 0.3
	var glow: float = g["glow"]
	if glow > 0.01:
		var old_fog: float = k.b.fog
		k.b.fog = float(p.get("glow_fog", 0.55))
		var hot: Color = GLOW_COLD.lerp(GLOW_HOT, clampf(glow, 0.0, 1.0) * 0.75)
		if k.cheap:
			hot = GLOW_COLD.lerp(hot, 0.6)
		for yt in g["tops"]:
			var ya: float = float(yt) - drop - bh
			var sh := func(pp: Vector3, _nn: Vector3) -> Color:
				return hot if pp.y > ya - 0.2 else GLOW_COLD
			# a short vertical strip hanging just behind the nose, under the blade's underside
			var ol: float = o + bd - 1.2
			var yu: float = ya + drop * 1.2 / maxf(bd - 0.3, 0.5)
			var a0: Vector3 = k.w3(f, tc - hw, ol, ya - 1.2)
			var a1: Vector3 = k.w3(f, tc + hw, ol, ya - 1.2)
			k.b.quad(a0, a1, a1 + Vector3.UP * (yu - ya + 1.2), a0 + Vector3.UP * (yu - ya + 1.2), sh, k.n3(f))
		k.b.fog = old_fog
	# the blades: sloped masses, back at the back plate, front edge `drop` lower
	var T: Vector3 = k.t3(f)
	var N: Vector3 = k.n3(f)
	var org: Vector3 = k.w3(f, tc - hw, 0.0, 0.0)
	for yt in g["tops"]:
		var ytf: float = yt
		var prof: Array = [Vector2(ob, ytf), Vector2(ob, ytf - bh), Vector2(o + bd, ytf - bh - drop), Vector2(o + bd, ytf - drop)]
		k.prism(org, N, T, prof, 0.0, hw * 2.0, k.SH_PIER)
		# the blade's nose: a lighter edge strip on its front face's top
		k.fbox(f, tc - hw, tc + hw, o + bd, o + bd + 0.25, ytf - drop - 0.7, ytf - drop, k.SH_EDGE)
	var note := "louvre %s t%.0f y%.0f..%.0f w%.0f %d blades" % [f["name"], tc, y0, y1, hw * 2.0, (g["tops"] as Array).size()]
	if g["ledge"]:
		var e0 := tc - hw - f2
		var e1 := tc + hw + f2
		if g["door"] > 0.0:
			e1 = float(g["dt"]) + float(g["dw"]) * 0.5 + 3.0
		elif g["door"] < 0.0:
			e0 = float(g["dt"]) - float(g["dw"]) * 0.5 - 3.0
		_gantry(k, f, e0, e1, o, o + 4.5, g["ly"])
	if g["door"] != 0.0:
		_door(k, f, g["dt"], o, g["ly"], g["dw"], g["dh"])
	return {"note": note}


# =============================================================================================
# THE DUCT ORGAN
# =============================================================================================

func _organ_door_face(_k, g: Dictionary) -> float:
	return float(g["o"]) + 0.3 + float(g["s"])     # the ducts' front face


func _organ(k, f: Dictionary, p: Dictionary):
	var g := _organ_geo(k, f, p)
	var tops: Array = g["tops"]
	var n := tops.size()
	if n == 0:
		return null
	var o: float = g["o"]
	var s: float = g["s"]
	var hs := s * 0.5
	var by: float = g["by"]
	var bh: float = g["bh"]
	var low: float = g["low"]
	var oc := o + 0.3 + hs
	var t0 := _duct_t(g, 0) - hs - 3.0
	var t1 := _duct_t(g, n - 1) + hs + 3.0
	if k.in_keepout(f, t0, t1, low, float(g["top_max"]) + 3.0, "duct_organ"):
		return null
	for i in n:
		var td := _duct_t(g, i)
		var ytop: float = by + bh + float(tops[i])
		# below the band: down into the haze
		_duct(k, f, td, oc, hs, low, by, false)
		# above the band: to its own height, a heavier collar and a blunt stepped cap
		_duct(k, f, td, oc, hs, by + bh, ytop - 3.2, false)
		_duct(k, f, td, oc, hs + 0.7, ytop - 3.2, ytop, false)
		_duct(k, f, td, oc, hs - 1.2, ytop, ytop + 1.6, true)
	# the manifold band: deeper than the ducts, a stepped cap and a lighter nose
	var bo := oc + hs + 1.4
	k.fbox(f, t0, t1, o - 0.5, bo, by, by + bh, k.SH_PIER)
	k.fbox(f, t0 + 1.2, t1 - 1.2, o - 0.5, bo - 0.8, by + bh, by + bh + 1.2, k.SH_WALL)
	k.fbox(f, t0, t1, bo, bo + 0.25, by + bh - 0.8, by + bh, k.SH_EDGE)
	k.fbox(f, t0 - 1.0, t1 + 1.0, o - 0.5, bo + 0.6, by - 2.0, by, k.SH_WALL)
	var note := "duct organ %s t%.0f band y%.0f, %d ducts" % [f["name"], g["t"], by, n]
	var di: int = g["di"]
	if di >= 0:
		var td := _duct_t(g, di)
		var df := _organ_door_face(k, g)
		var yd := by + bh + 1.2
		# the band's top is the landing: a ledge out in front of it, railed from its outline
		if not k.cheap:
			_gantry(k, f, td - hs, td + hs, df, bo + 2.6, yd)
		_door(k, f, td, df, yd, g["dw"], g["dh"])
		if g["ladder"]:
			_ladder(k, f, td + hs - 1.4, df + 0.35, yd + float(g["dh"]) + 3.2, by + bh + float(tops[di]) - 3.2)
	return {"note": note}


## One chamfered duct (an octagon round (td, oc), half size hs), y0..y1, closed. The chamfers are
## the thin lighter edges.
func _duct(k, f: Dictionary, td: float, oc: float, hs: float, y0: float, y1: float, top: bool) -> void:
	if y1 <= y0 + 0.05:
		return
	var c := hs * 0.32
	var pts: Array = [Vector2(hs, -hs + c), Vector2(hs, hs - c), Vector2(hs - c, hs), Vector2(-hs + c, hs),
		Vector2(-hs, hs - c), Vector2(-hs, -hs + c), Vector2(-hs + c, -hs), Vector2(hs - c, -hs)]
	var P := func(v: Vector2, y: float) -> Vector3: return k.w3(f, td + v.x, oc + v.y, y)
	var T: Vector3 = k.t3(f)
	var N: Vector3 = k.n3(f)
	for i in 8:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % 8]
		var e := b - a
		var n2 := Vector2(e.y, -e.x).normalized()     # outward for this counter-clockwise ring
		var nn: Vector3 = (T * n2.x + N * n2.y).normalized()
		var sh: Callable = k.SH_EDGE if i % 2 == 1 else k.SH_PIER
		k.q(P.call(a, y0), P.call(b, y0), P.call(b, y1), P.call(a, y1), sh, nn)
	for cap in [[y1, Vector3.UP], [y0, Vector3.DOWN]]:
		var cy: float = cap[0]
		for i in range(1, 7):
			k.b.tri(P.call(pts[0], cy), P.call(pts[i], cy), P.call(pts[i + 1], cy), k.SH_WALL, cap[1])


# =============================================================================================
# the shared pieces: a service gantry / ledge, a small lit door in a stepped surround, a ladder
# =============================================================================================

## A railed service ledge t0..t1, from the face (o0) out to o1, deck at y: drawn from its own
## outline (rails on every free edge, none against the face), no floor collider (nothing leads
## there yet), two dark brackets under it.
func _gantry(k, f: Dictionary, t0: float, t1: float, o0: float, o1: float, y: float) -> void:
	var r: Array = k.plan_rect(f, t0, t1, o0 - 0.5, o1)
	var wall: Array = k.plan_rect(f, t0, t1, o0 - 1.5, o0)
	k.outline(y, [r], [], [], [wall], false, 0.8, [], 1.2)
	var N: Vector3 = k.n3(f)
	var T: Vector3 = k.t3(f)
	var dd := o1 - o0
	for tb in [t0 + 2.0, t1 - 2.0]:
		var org: Vector3 = k.w3(f, tb - 0.3, 0.0, 0.0)
		var prof: Array = [Vector2(o0, y - 0.8), Vector2(o0 + dd * 0.85, y - 0.8), Vector2(o0, y - 0.8 - dd * 1.1)]
		k.prism(org, N, T, prof, 0.0, 0.6, k.SH_WALL)


func _door_src(k, f: Dictionary, t: float, o: float, y: float, w: float, h: float) -> Dictionary:
	return Light.area(k.w3(f, t, o + 0.1, y + h * 0.5), k.n3(f), k.t3(f) * w * 0.5, Vector3.UP * h * 0.5, 1.15, 3.5)


## A small lit door on the plane o (sill at y): a clean pane with two bars, two stepped fin pairs
## and a stepped head that catch its light, a short soft halo.
func _door(k, f: Dictionary, t: float, o: float, y: float, w: float, h: float) -> void:
	var hw := w * 0.5
	k.fbox(f, t - hw, t + hw, o - 0.5, o + 0.02, y, y + h, k.SH_SLOT)
	k.pane(f, t - hw, t + hw, o + 0.06, y, y + h, DOOR_LIT, 1.0, 2, 1)
	for s: float in [-1.0, 1.0]:
		k.fbox(f, minf(t + s * hw, t + s * (hw + 0.55)), maxf(t + s * hw, t + s * (hw + 0.55)), o - 0.5, o + 0.75, y, y + h + 0.6, k.SH_PIER)
		k.fbox(f, minf(t + s * (hw + 0.55), t + s * (hw + 1.35)), maxf(t + s * (hw + 0.55), t + s * (hw + 1.35)), o - 0.5, o + 0.4, y, y + h + 1.7, k.SH_PIER)
	k.fbox(f, t - hw - 0.55, t + hw + 0.55, o - 0.5, o + 0.75, y + h, y + h + 0.6, k.SH_PIER)
	k.fbox(f, t - hw - 1.35, t + hw + 1.35, o - 0.5, o + 0.4, y + h + 1.1, y + h + 1.7, k.SH_PIER)
	k.fbox(f, t - hw * 0.6, t + hw * 0.6, o - 0.5, o + 0.3, y + h + 1.7, y + h + 2.6, k.SH_PIER)
	if not k.cheap:
		k.halo(f, t, o + 0.03, y + h * 0.5, hw + 1.4, h * 0.5 + 0.8, 2.5, 0.45)


## A ladder silhouette (two stringers, sparse rungs) on the plane o at t, y0..y1.
func _ladder(k, f: Dictionary, t: float, o: float, y0: float, y1: float) -> void:
	if y1 < y0 + 3.0:
		return
	var sh := func(pp: Vector3, nn: Vector3) -> Color: return _dark(k, IRON, pp, nn)
	for s: float in [-0.35, 0.35]:
		k.fbox(f, t + s - 0.06, t + s + 0.06, o - 0.4, o + 0.14, y0, y1, sh)
	var y := y0 + 0.9
	while y < y1 - 0.3:
		k.fbox(f, t - 0.3, t + 0.3, o, o + 0.1, y - 0.05, y + 0.05, sh)
		y += 1.8
