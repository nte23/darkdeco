extends RefCounted
## FORM: vaulted upper chamber, seven broad sunburst blades, four-sided lantern.
## LIGHT: lantern and two slim panes below. KEEP-OUT: everything above L8.
const Plan = preload("res://blank/plan.gd")
const Kit = preload("res://blank/kit.gd")

func build(b) -> void:
	var k := Kit.new(b)
	var y := Plan.top_y0()
	k.tier(26.0, 24.0, y, y + 34.0)
	k.tier(20.0, 18.0, y + 34.0, Plan.fan_y())
	for n in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		var s := 18.0 if absf(n.z) > 0.5 else 20.0
		k.arch(n, y + 35.0, 32.0, 57.0, 3.0, s, 2.6, Callable(k, "pier"))
		for u in [-5.0, 5.0]:
			k.window_run(n, u, y + 39.0, y + 77.0, s, 1.7, y + 39.0, 31.0)
	# A single closed fan slab, not intersecting fans on all four faces.
	# Its rounded silhouette is broad from front/rear and quiet from the service side.
	var fan := PackedVector2Array([Vector2(-8, Plan.fan_y()), Vector2(8, Plan.fan_y())])
	for i in 33:
		var angle := deg_to_rad(20.0 + 140.0 * float(i) / 32.0)
		fan.append(Vector2(cos(angle) * 42.0, Plan.fan_y() + sin(angle) * 42.0))
	b.prism_z(fan, -16.0, 16.0, Callable(k, "pier"))
	for n in [Vector3.BACK, Vector3.FORWARD]:
		for i in 7:
			var a := deg_to_rad(24.0 + float(i) * 21.0)
			var z := a + deg_to_rad(1.0)
			var ray := PackedVector2Array([
				Vector2(cos(a) * 10, Plan.fan_y() + sin(a) * 10),
				Vector2(cos(a) * 41.5, Plan.fan_y() + sin(a) * 41.5),
				Vector2(cos(z) * 41.5, Plan.fan_y() + sin(z) * 41.5),
				Vector2(cos(z) * 10, Plan.fan_y() + sin(z) * 10)])
			k.profile(n, ray, 15.9, 16.12, Callable(k, "edge"))
	# Closed neck connects the blades and lantern physically.
	k.tier(8.0, 8.0, Plan.fan_y(), Plan.lantern_y() + 3.0)
	k.tier(7.0, 7.0, Plan.lantern_y(), Plan.lantern_y() + 29.0)
	for n in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		k.pane(n, 0.0, Plan.lantern_y() + 3.0, 23.0, 8.0, 7.1, 1)
		for u in [-5.3, 5.3]:
			k.slab(n, u - 0.55, u + 0.55, Plan.lantern_y(), Plan.lantern_y() + 29.0, 6.8, 8.2, Callable(k, "pier"))
	k.tier(5.0, 5.0, Plan.lantern_y() + 29.0, Plan.lantern_y() + 33.0)
	k.box(-0.65, 0.65, Plan.lantern_y() + 33.0, Plan.mast_y(), -0.65, 0.65)
