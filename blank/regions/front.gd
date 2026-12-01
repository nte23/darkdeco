extends RefCounted
## FORM: monumental nested guest arch; stepped east-side service surround.
## LIGHT: clean amber glass and a CASINO sign, with painted spill on stone.
## KEEP-OUT: facade only. No external platforms, walks, stairs, rails or figures yet.
const Plan = preload("res://blank/plan.gd")
const Kit = preload("res://blank/kit.gd")
const Letters = preload("res://press/letters.gd")
const Light = preload("res://tower/light.gd")

func build(b) -> void:
	var k := Kit.new(b)
	var n := Vector3.BACK
	var y := Plan.guest_y()
	var s := Plan.GUEST_DEPTH
	k.arch_panel(n, y, 39.0, 69.0, s + 0.18, Plan.DEEP)
	var srcs := [Light.area(Vector3(0, y + 17, s + 0.4), n, Vector3(5, 0, 0), Vector3(0, 17, 0), 0.8, 17.0)]
	var arch_shade := func(p: Vector3, normal: Vector3) -> Color:
		return Light.lit(Plan.stone_col(Plan.PIER, p, normal), p, normal, srcs, 1.0, 0.35)
	for i in 3:
		k.arch(n, y, Plan.ARCH_W - i * 7.0, Plan.ARCH_H - i * 6.0,
			2.2, s + 0.3 + i * 0.7, 1.1, arch_shade)
	# Human-scale door under a tall clean pane, without props behind the glass.
	var glass := func(p: Vector3, _normal: Vector3) -> Color:
		return Plan.LIT_HOT.lerp(Plan.LIT.darkened(0.25), clampf((p.y - y) / 47.0, 0.0, 1.0))
	k.arch_panel(n, y + 0.15, 10.0, 47.0, s + 0.38, glass)
	k.spill(n, 0.0, y + 0.2, 42.0, 10.0, s + 0.25, 0.55)
	for u in [-2.4, 2.4]:
		k.slab(n, u - 0.08, u + 0.08, y, y + 43.0, s + 0.39, s + 0.65, Plan.DEEP)
	for h in [3.0, 18.0, 35.0]:
		k.slab(n, -5.0, 5.0, y + h, y + h + 0.18, s + 0.39, s + 0.65, Plan.DEEP)
	k.slab(n, -0.08, 0.08, y, y + 3.0, s + 0.39, s + 0.65, Plan.DEEP)
	Letters.emit(b, "CASINO", Vector3(0, y - 14.0, s + 0.25), n, 8.0, Plan.LIT_HOT,
		{"style": "skeleton", "depth": 0.22, "side": Plan.DEEP})
	k.spill(n, 0.0, y - 14.0, 8.0, 30.0, s + 0.12, 0.18)
	# Service entrance at L2: same stone language, modest human-scale doors.
	n = Vector3.RIGHT
	y = Plan.service_y()
	s = Plan.SERVICE_FACE
	for i in 3:
		var w := 13.0 - i * 3.0
		k.slab(n, -w * 0.5, w * 0.5, y, y + 17.0 + i * 4.0, s + i * 0.45, s + 0.4 + i * 0.45, Callable(k, "pier"))
	k.slab(n, -2.0, 2.0, y, y + 4.8, s + 1.3, s + 1.55, Plan.DEEP)
	k.pane(n, 0.0, y + 0.1, 3.7, 2.6, s + 1.58, 1)
	k.slab(n, -0.05, 0.05, y, y + 3.8, s + 1.6, s + 1.7, Plan.DEEP)
	k.slab(n, -2.2, 2.2, y + 4.8, y + 5.3, s + 1.0, s + 2.5, Callable(k, "stone"))
	k.slab(n, -0.8, 0.8, y + 4.55, y + 4.75, s + 2.05, s + 2.2, Plan.LIT_HOT)
	k.spill(n, 0.0, y + 4.4, 0.35, 2.0, s + 1.32, 0.65)
