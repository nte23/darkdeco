extends RefCounted
## FORM: the heavy root, one uninterrupted 450 m descent. LIGHT: stone only.
## KEEP-OUT: closes at L1; no streets, ground props or platforms.
const Plan = preload("res://blank/plan.gd")
const Kit = preload("res://blank/kit.gd")

func build(b) -> void:
	var k := Kit.new(b)
	k.tier(Plan.HALF_FOOT, Plan.FOOT_DEPTH, Plan.ground_y(), Plan.ground_y() + 28.0)
	k.tier(Plan.HALF_A, 48.0, Plan.ground_y() + 28.0, Plan.body_y0())
	for n in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		var s: float = 48.0 if absf(n.z) > 0.5 else Plan.HALF_A
		var half: float = Plan.HALF_A if absf(n.z) > 0.5 else 48.0
		for f in [-0.75, -0.37, 0.37, 0.75]:
			var u: float = half * f
			k.slab(n, u - 3.8, u + 3.8, Plan.ground_y() + 28.0, Plan.body_y0(), s - 0.3, s + 2.8, Callable(k, "pier"))
