extends RefCounted
## HERO CAR: THE STATES (owner: car; getaway/DESIGN.md sections 4, 5). Pure functions: a state
## is a Dictionary computed from the frame (story time s, the path's channels k, q, idle) and
## nothing else, and apply() writes it onto the body car_body.gd built. No state builds up.
##
##   ON DISPLAY  s before Path.EVENTS.lamps: lamps off (dark lenses, a faint bezel, no halo, no
##               beam), no lift glow, the skids down on the plinth; the hall's display light on it
##               (a tight warm cone from above and its lit share on the fender crests and the
##               hood's shoulders), going out as the lamps come on
##   IGNITION    k.engine: the four lift glows come up from nothing one after another, uneven at
##               first; k.lamps: the lamps flare (about 0.3 s over-bright, a wide halo brighter
##               than the chandelier) and settle; the
##               beams come in; k.hover folds the skids up. While the clock waits at the gate G2
##               the lift glows breathe slowly with c.idle (weight 1 at the gate, 0 half a
##               second after it: nothing jumps when the key comes)
##   DRIVING     lamps, beams, tail lamps; the lift glows by k.hover and k.boost (longer and
##               hotter under boost); beams fainter in the city's haze
##   DAMAGE      scratch lines where each missed tap touched (from the contact on); the left
##               lamp dark with no beam and no halo from the T2 miss (k.lamp_l)
##   AFTER THE HAND-OVER (phase grace / free / ghost) the path no longer speaks: lamps on (a dead
##               lamp stays dead), damage as at the hand-over, lift glows from the real speed

const Path = preload("res://getaway/path.gd")
const Glow = preload("res://getaway/car/car_glow.gd")

## base strengths of each light (gain at level 1)
const BASE := {
	"lens_core": 1.0, "lens_rim": 0.55, "halo_core": 0.45, "halo_soft": 0.09, "flare": 0.85, "beam": 0.20,
	"tail_core": 0.38, "tail_halo": 0.16, "tail_soft": 0.03, "pad": 0.35, "wash": 0.05,
	"display_cone": 0.085, "crest": 0.22,
	"hot": 0.9, "back": 0.55, "back_core": 0.9, "plate": 0.45,
}
## round 3: the beam's two looks. HALL: as before (long and soft). CITY: a short crisp cone
## whose length and strength also follow the view (car_glow.gd view_w: it shortens to view_kmin
## and fades to view_gmin as the view lines up with the beam, from the nose or from behind).
const BEAM_HALL := {"len": 15.0, "w1": 1.7, "end_pow": 1.8, "side_pow": 1.6, "view_w": 0.0, "k": 1.0}
const BEAM_OUT := {"len": 6.5, "w1": 0.95, "end_pow": 1.25, "side_pow": 0.55, "view_w": 1.0, "k": 1.3}
const HOT_HALL := 0.35       ## the hot core's share in the hall (full outside)
const BACK_HALL := 0.6       ## the light past the nose seen from behind, its share in the hall
const PAD_CITY := 0.55       ## the lift glows outside: under the lamps, never a second warm point
const CRESTS := 6            ## car_body.gd: the lit strips on the rims (crest_0..5)
const BEAM_CITY := 0.85      ## the beams' share in the city's haze (they read heavier there)
const PAD_DELAY := {"FL": 0.0, "FR": 0.16, "RL": 0.07, "RR": 0.25}   ## the lift glows come up one by one
const PAD_PHASE := {"FL": 0.0, "FR": 2.1, "RL": 4.0, "RR": 5.3}


## the state on display (nothing lit, skids down)
static func display() -> Dictionary:
	return from_k({"engine": 0.0, "lamps": 0.0, "lamp_l": 0.0, "lamp_r": 0.0, "hover": 0.0, "boost": 0.0}, 0.0, {}, 0.0, 0.0, false)


## Everything from the path's channels k at story time s. q: quick-time results (for the
## scratches); idle, gate_w: the gate breathing; city: the beams' haze share.
static func from_k(k: Dictionary, s: float, q: Dictionary, idle: float, gate_w: float, city: bool) -> Dictionary:
	var ign: float = Path.EVENTS["ignite"]
	var ev_l: float = Path.EVENTS["lamps"]
	var engine := float(k.get("engine", 0.0))
	var lamps := float(k.get("lamps", 0.0))
	var hover := float(k.get("hover", 0.0))
	var boost := clampf(float(k.get("boost", 0.0)), 0.0, 1.0)
	# while a missed tap scrapes the stone the lift glows halve: the sparks' root is the hot point
	var scrape := clampf(float(k.get("scrape", 0.0)), 0.0, 1.0)
	# the flare: one short over-bright moment as the lamps come full, then steady
	var flare := pulse(s, ev_l + 0.42, 0.17)
	var st := {}
	st["display"] = 1.0 - smoothstep(ev_l - 0.1, ev_l + 0.7, s)
	for sd in ["L", "R"]:
		var lv := float(k.get("lamp_l" if sd == "L" else "lamp_r", lamps))
		st["lamp_" + sd] = lv * (1.0 + 0.6 * flare)
		st["flare_" + sd] = minf(lv, 1.0) * flare
		st["beam_" + sd] = pow(lv, 1.5) * (1.0 + 0.35 * flare) * (BEAM_CITY if city else 1.0) * float((BEAM_OUT if city else BEAM_HALL)["k"])
		st["tail_" + sd] = lamps
		st["hot_" + sd] = minf(lv, 1.0) * (1.0 if city else HOT_HALL)
		st["back_" + sd] = minf(lv, 1.0) * (1.0 if city else BACK_HALL)
	for pid in PAD_DELAY:
		var e := clampf((s - ign - float(PAD_DELAY[pid])) / 0.9, 0.0, 1.0)
		e = e * e * (3.0 - 2.0 * e)
		# uneven at first: a flicker that dies out as the engine comes full
		var ph: float = PAD_PHASE[pid]
		var flick := 1.0 + (1.0 - engine) * 0.45 * sin(s * 31.0 + ph) * sin(s * 11.3 + 1.7 * ph)
		var breathe := 1.0 + 0.14 * gate_w * sin(idle * 2.3 + ph)
		st["pad_" + pid] = e * flick * breathe * (0.6 + 0.4 * hover) * (1.0 + 0.5 * boost) * (1.0 - 0.5 * scrape) * (PAD_CITY if city else 1.0)
	st["wash_len"] = 0.12 + 0.08 * boost
	st["skids"] = hover
	st["beam_look"] = BEAM_OUT if city else BEAM_HALL
	var dmg := {}
	for id in ["T1", "T2", "T3", "T4"]:
		var si: float = float(Path.EVENTS["scrape_" + id])
		var miss: bool = Path.state(q, id) == "miss"
		dmg[id] = miss and s >= si - 1e-4
		# the skid plate glows at the contact: hot at once, gone within 0.5 s
		st["plate_" + id] = (1.0 - smoothstep(si, si + 0.5, s)) if miss and s >= si - 1e-4 else 0.0
	st["damage"] = dmg
	return st


## after the hand-over: lamps on (each as it was at the hand-over: a dead lamp stays dead),
## damage as at the hand-over, the lift glows from the vehicle's real speed
static func after(k_ho: Dictionary, s: float, q: Dictionary, speed: float, city: bool) -> Dictionary:
	var boost := smoothstep(25.0, 65.0, speed)
	var k := {"engine": 1.0, "lamps": 1.0, "lamp_l": float(k_ho.get("lamp_l", 1.0)),
		"lamp_r": float(k_ho.get("lamp_r", 1.0)), "hover": 1.0, "boost": boost}
	var st := from_k(k, maxf(s, float(Path.EVENTS["handover"])), q, 0.0, 0.0, city)
	return st


## A named preset for sheets and props: display | ignite (the flare) | idle (held at the gate) |
## drive | boost | damaged (every miss, the left lamp dead) | warm (everything on, for a warm-up)
static func preset(name: String, city := false) -> Dictionary:
	var ev: Dictionary = Path.EVENTS
	var miss := {"T1": "miss", "T2": "miss", "T3": "miss", "T4": "miss"}
	match name:
		"display":
			return display()
		"ignite":
			var s: float = float(ev["lamps"]) + 0.42
			return from_k(Path._k(s, {}), s, {}, 0.0, 0.0, city)
		"idle":
			var s2: float = 15.3
			return from_k(Path._k(s2, {}), s2, {}, 3.0, 1.0, city)
		"drive":
			var s3: float = 22.0
			return from_k(Path._k(s3, {}), s3, {}, 0.0, 0.0, city)
		"boost":
			var s4: float = 34.0
			return from_k(Path._k(s4, {}), s4, {}, 0.0, 0.0, city)
		"damaged":
			var s5: float = 36.0
			return from_k(Path._k(s5, miss), s5, miss, 0.0, 0.0, city)
		"warm":
			var st := from_k(Path._k(34.0, {}), 34.0, miss, 0.0, 0.0, city)
			st["plate_T2"] = 1.0
			st["plate_T3"] = 1.0
			return st
	return display()


## a smooth bump: 1 at c, 0 beyond +-w
static func pulse(x: float, c: float, w: float) -> float:
	var u := clampf(1.0 - absf(x - c) / w, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## Write a state onto the body (car_body.gd's node "HeroCar").
static func apply(root: Node3D, st: Dictionary) -> void:
	if root == null or not is_instance_valid(root):
		return
	var lt := root.get_node_or_null("Light") as Node3D
	if lt == null:
		return
	for sd in ["L", "R"]:
		var lv := float(st.get("lamp_" + sd, 0.0))
		var bv := float(st.get("beam_" + sd, 0.0))
		var tv := float(st.get("tail_" + sd, 0.0))
		for nm in ["lens_core", "lens_rim", "halo_core", "halo_soft"]:
			# the lens itself stays at most fully lit; the halos carry the flare
			var g := minf(lv, 1.0) if nm.begins_with("lens") else lv
			Glow.set_gain(lt.get_node_or_null(nm + "_" + sd) as MeshInstance3D, float(BASE[nm]) * g)
		var bm := lt.get_node_or_null("beam_" + sd) as MeshInstance3D
		Glow.set_gain(bm, float(BASE["beam"]) * bv)
		if bm != null and bm.visible:
			var look: Dictionary = st.get("beam_look", BEAM_HALL)
			for p in ["len", "w1", "end_pow", "side_pow", "view_w"]:
				Glow.set_param(bm, p, float(look[p]))
		var hv := float(st.get("hot_" + sd, 0.0))
		Glow.set_gain(lt.get_node_or_null("hot_" + sd) as MeshInstance3D, float(BASE["hot"]) * hv)
		var kv := float(st.get("back_" + sd, 0.0))
		Glow.set_gain(lt.get_node_or_null("back_" + sd) as MeshInstance3D, float(BASE["back"]) * kv)
		Glow.set_gain(lt.get_node_or_null("back_core_" + sd) as MeshInstance3D, float(BASE["back_core"]) * kv)
		Glow.set_gain(lt.get_node_or_null("tail_core_" + sd) as MeshInstance3D, float(BASE["tail_core"]) * tv)
		Glow.set_gain(lt.get_node_or_null("tail_halo_" + sd) as MeshInstance3D, float(BASE["tail_halo"]) * tv)
		Glow.set_gain(lt.get_node_or_null("tail_soft_" + sd) as MeshInstance3D, float(BASE["tail_soft"]) * tv)
		Glow.set_gain(lt.get_node_or_null("flare_" + sd) as MeshInstance3D, float(BASE["flare"]) * float(st.get("flare_" + sd, 0.0)))
	var dv := clampf(float(st.get("display", 0.0)), 0.0, 1.0)
	Glow.set_gain(lt.get_node_or_null("display_cone") as MeshInstance3D, float(BASE["display_cone"]) * dv)
	for i in CRESTS:
		Glow.set_gain(lt.get_node_or_null("crest_%d" % i) as MeshInstance3D, float(BASE["crest"]) * dv)
	var wl := float(st.get("wash_len", 0.12))
	for pid in PAD_DELAY:
		var pv := float(st.get("pad_" + pid, 0.0))
		Glow.set_gain(lt.get_node_or_null("pad_" + pid) as MeshInstance3D, float(BASE["pad"]) * pv)
		var w := lt.get_node_or_null("wash_" + pid) as MeshInstance3D
		Glow.set_gain(w, float(BASE["wash"]) * pv)
		if w != null and w.visible:
			(w.material_override as ShaderMaterial).set_shader_parameter("len", wl)
	var sk := root.get_node_or_null("Skids") as Node3D
	if sk != null:
		var h := clampf(float(st.get("skids", 0.0)), 0.0, 1.0)
		sk.scale = Vector3(1.0, lerpf(1.0, 0.05, h), 1.0)
	for id in ["T2", "T3"]:
		Glow.set_gain(lt.get_node_or_null("plate_" + id) as MeshInstance3D, float(BASE["plate"]) * float(st.get("plate_" + id, 0.0)))
	var dmg: Dictionary = st.get("damage", {})
	for id in ["T1", "T2", "T3", "T4"]:
		var n := root.get_node_or_null("Scratch_" + id) as Node3D
		if n != null:
			n.visible = bool(dmg.get(id, false))
