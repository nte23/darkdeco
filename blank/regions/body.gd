extends RefCounted
## FORM: long fluted stone piers; three setbacks, few large masses.
## LIGHT: three narrow runs per face, only two short groups lit on each side.
## KEEP-OUT: south upper centre belongs to guest arch; east L2 centre to service.
const Plan = preload("res://blank/plan.gd")
const Kit = preload("res://blank/kit.gd")

func build(b) -> void:
	var k := Kit.new(b)
	var tiers := Plan.body_tiers()
	for ti in tiers.size():
		var t: Array = tiers[ti]
		var y0: float = t[0]
		var y1: float = t[1]
		var hw: float = t[2]
		var hd: float = t[3]
		k.tier(hw, hd, y0, y1)
		for n in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
			var s := hd if absf(n.z) > 0.5 else hw
			var half := hw if absf(n.z) > 0.5 else hd
			for f in [-0.75, -0.37, 0.37, 0.75]:
				var u: float = half * f
				if ti == 2 and n == Vector3.BACK and absf(u) < Plan.ARCH_W * 0.5:
					continue
				k.slab(n, u - 3.8, u + 3.8, y0, y1 + (12.0 if ti < 2 else 0.0), s - 0.25, s + 2.8, Callable(k, "pier"))
				k.slab(n, u - 3.8, u - 3.35, y0, y1 + (12.0 if ti < 2 else 0.0), s + 2.8, s + 2.88, Callable(k, "edge"))
			if ti == 2:
				continue
			for wi in 3:
				var u: float = [-0.56, 0.0, 0.56][wi] * half
				if n == Vector3.RIGHT and ti == 0 and wi == 1:
					continue
				var lit := (ti == 0 and wi == 0) or (ti == 1 and wi == 2)
				var ly := lerpf(y0, y1, 0.53 if wi == 0 else 0.31)
				k.window_run(n, u, y0 + 26.0, y1 - 20.0, s, 2.7, ly, 23.0 if lit else 0.0)
