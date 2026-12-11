extends RefCounted
## The car owner's checks (getaway/DESIGN.md section 6), run by getaway/selftest.gd after the
## spine's checks: func run(st). Lines "[getaway-test] PASS|FAIL car: ...".

const Path = preload("res://getaway/path.gd")
const State = preload("res://getaway/car/car_state.gd")


func _lit(d, nm: String) -> float:
	if d.car_body == null or not is_instance_valid(d.car_body):
		return -1.0
	var mi := d.car_body.get_node_or_null("Light/" + nm) as MeshInstance3D
	if mi == null:
		return -1.0
	if not mi.is_visible_in_tree():
		return 0.0
	return float((mi.material_override as ShaderMaterial).get_shader_parameter("gain"))


func _gains(d) -> Array:
	var out: Array = []
	var lt := d.car_body.get_node_or_null("Light") as Node3D
	if lt == null:
		return out
	for n in lt.get_children():
		var mi := n as MeshInstance3D
		out.append([mi.name, mi.visible, float((mi.material_override as ShaderMaterial).get_shader_parameter("gain")) if mi.visible else 0.0])
	for id in ["T1", "T2", "T3", "T4"]:
		out.append(["Scratch_" + id, (d.car_body.get_node("Scratch_" + id) as Node3D).visible, 0.0])
	out.append(["Skids", true, (d.car_body.get_node("Skids") as Node3D).scale.y])
	return out


func _same(a: Array, b: Array) -> String:
	if a.size() != b.size():
		return "%d vs %d entries" % [a.size(), b.size()]
	for i in a.size():
		if a[i][0] != b[i][0] or a[i][1] != b[i][1] or absf(float(a[i][2]) - float(b[i][2])) > 1e-5:
			return "%s: %s vs %s" % [a[i][0], str(a[i]), str(b[i])]
	return ""


func run(st) -> void:
	var d = st.d
	# 1. registered, the stand-in hidden, on the mount
	var body: Node3D = d.car_body
	var ok_reg: bool = body != null and is_instance_valid(body) and String(body.name) == "HeroCar"
	var standin_hidden: bool = d.standin == null or not is_instance_valid(d.standin) or not d.standin.visible
	st.check(ok_reg and standin_hidden and body.get_parent() == d.car_mount, "car: the hero car is registered, the stand-in hidden, the body on the car mount",
		"body %s, parent %s, stand-in %s" % [body.get_path() if body != null else "none", body.get_parent().name if body != null else "-",
			"hidden" if standin_hidden else "VISIBLE"])
	if not ok_reg:
		return

	# 2. on display: lamps off, no beam, no lift glow, skids down
	st.restart(0.0)
	await st.tick(2)
	var off: bool = _lit(d, "lens_core_L") == 0.0 and _lit(d, "beam_L") == 0.0 and _lit(d, "halo_core_R") == 0.0 and _lit(d, "pad_FL") == 0.0 \
		and absf((body.get_node("Skids") as Node3D).scale.y - 1.0) < 1e-4 and _lit(d, "display_cone") > 0.02 and _lit(d, "crest_0") > 0.05
	st.check(off, "car: on display the lamps are off (no lens light, halo, beam), no lift glow, skids down, the display light on",
		"t %.2f s %.2f: lens %.3f beam %.3f halo %.3f pad %.3f skids %.2f display %.3f crest %.3f" % [d.t, d.c.s, _lit(d, "lens_core_L"), _lit(d, "beam_L"),
			_lit(d, "halo_core_R"), _lit(d, "pad_FL"), (body.get_node("Skids") as Node3D).scale.y, _lit(d, "display_cone"), _lit(d, "crest_0")])

	# 3. lamps on after the lamps event (and hovering: lift glows, skids up)
	var t_on: float = d.clock.t_of(float(Path.EVENTS["lamps"]) + 1.0)
	st.restart(t_on)
	await st.tick(2)
	var on: bool = _lit(d, "lens_core_L") > 0.5 and _lit(d, "lens_core_R") > 0.5 and _lit(d, "beam_L") > 0.05 and _lit(d, "pad_RR") > 0.1 \
		and _lit(d, "tail_core_L") > 0.2 and _lit(d, "tail_core_L") < _lit(d, "lens_core_L") and _lit(d, "display_cone") == 0.0 and _lit(d, "flare_L") == 0.0
	st.check(on, "car: after the lamps event the lamps, beams, tail lamps and lift glows are on",
		"t %.2f s %.2f: lens %.3f / %.3f beam %.3f tail %.3f pad %.3f skids %.2f" % [d.t, d.c.s, _lit(d, "lens_core_L"), _lit(d, "lens_core_R"),
			_lit(d, "beam_L"), _lit(d, "tail_core_L"), _lit(d, "pad_RR"), (body.get_node("Skids") as Node3D).scale.y])

	# 4. the left lamp dead after a T2 miss, its scratches on; the right lamp lives
	var t_dmg: float = d.clock.t_of(float(Path.EVENTS["scrape_T2"]) + 0.5)
	st.restart(t_dmg)
	d.q["T2"] = {"state": "miss", "grade": 0.0, "t": t_dmg}
	await st.tick(2)
	var dead: bool = _lit(d, "lens_core_L") == 0.0 and _lit(d, "beam_L") == 0.0 and _lit(d, "halo_core_L") == 0.0 \
		and _lit(d, "beam_R") > 0.05 and (body.get_node("Scratch_T2") as Node3D).visible and not (body.get_node("Scratch_T3") as Node3D).visible
	st.check(dead, "car: after a T2 miss the left lamp is dead (no lens, halo, beam), the right lit, the T2 scratches on",
		"t %.2f s %.2f: left lens %.3f beam %.3f, right beam %.3f, scratches T2 %s T3 %s" % [d.t, d.c.s, _lit(d, "lens_core_L"),
			_lit(d, "beam_L"), _lit(d, "beam_R"), (body.get_node("Scratch_T2") as Node3D).visible, (body.get_node("Scratch_T3") as Node3D).visible])

	# 5. purity: the same frame reached through a different history renders the same
	var t_p: float = d.clock.t_of(19.0)
	st.restart(t_p)
	await st.tick(1)
	var g1 := _gains(d)
	st.restart(2.0)
	await st.seconds(0.5)
	st.restart(t_p)
	await st.tick(1)
	var g2 := _gains(d)
	var k: Dictionary = Path.car(d.c.s, d.q)["k"]
	State.apply(body, State.from_k(k, d.c.s, d.q, d.c.idle, 0.0, String(d.c.set_id) == "city"))
	var g3 := _gains(d)
	var diff := _same(g1, g2)
	var diff3 := _same(g1, g3)
	st.check(diff == "" and diff3 == "" and g1.size() > 10, "car: a frame is a pure function of its time (same after a different history, same as a still's state)",
		"%d light / damage entries at t %.2f; %s; %s" % [g1.size(), t_p, "history: same" if diff == "" else "history: " + diff,
			"still: same" if diff3 == "" else "still: " + diff3])

	# 6. after the hand-over: under the speeder's assembly, lamps on
	if d.vehicle == null:
		st.info("car: no speeder in this build: the hand-over checks are skipped")
		return
	var auto0: bool = d.auto
	d.auto = true
	st.restart(d.t_handover() - 0.4)
	await st.until(func(): return d.phase != "script", 1.5)
	await st.tick(3)
	var under: bool = body.get_parent() == d.vehicle.assembly
	var model := d.vehicle.assembly.get_node_or_null("Model") as Node3D
	st.check(under and body.visible and (model == null or not model.visible) and _lit(d, "beam_R") > 0.05 and _lit(d, "pad_FL") > 0.1,
		"car: after the hand-over the body hangs under the speeder's assembly, the speeder's own body hidden, lamps and lift glows on",
		"phase %s, parent %s, speeder model %s, beam %.3f, pad %.3f, local %s" % [d.phase, body.get_parent().name,
			"hidden" if model == null or not model.visible else "VISIBLE", _lit(d, "beam_R"), _lit(d, "pad_FL"), str(body.transform.origin)])
	d.auto = auto0
	st.restart(0.0)
	await st.tick(1)
	st.check(body.get_parent() == d.car_mount and _lit(d, "beam_R") == 0.0, "car: restart puts the body back on the mount, on display",
		"parent %s, beam %.3f" % [body.get_parent().name, _lit(d, "beam_R")])
