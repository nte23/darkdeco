extends RefCounted
## Prominent turbine inserts: wide rounded bellies sit below the swept fender covers.
## The front pair has exposed circular mouths; the larger rear pair stays faired in.
const Nacelle = preload("res://speeder/engine.gd")
const SOURCE_FRONT := -3.38
const SOURCE_REAR := -1.05
const OUTER := [Vector2(-3.38, 0.50), Vector2(-3.34, 0.54), Vector2(-3.20, 0.54),
	Vector2(-3.12, 0.47), Vector2(-2.90, 0.43), Vector2(-1.28, 0.43), Vector2(-1.05, 0.39)]


static func build(world, geometry: Node3D, profile: Callable, side_offset: float, tourer := false) -> void:
	for side: float in [-1.0, 1.0]:
		for aft: bool in [false, true]:
			var engine := Node3D.new()
			engine.name = "%sTurbine%s" % ["Rear" if aft else "Front", "Right" if side > 0 else "Left"]
			geometry.add_child(engine)
			var b = world.new_builder(engine, "fitted_turbine")
			b.light = 0.0
			b.fog = 0.0
			var fitted := FittedBuilder.new()
			fitted.target = b
			fitted.profile = profile
			fitted.radius = _outer_radius
			fitted.side = side * side_offset
			fitted.aft = aft
			# A full circular mouth projects ahead of the front fender. The housing
			# blends back under its cover; the long rear insert fills the tandem arch.
			fitted.span = Vector2(2.18, 5.07) if tourer and aft else (
				Vector2(1.85, 4.06) if aft else Vector2(-4.26, -1.36))
			_build_insert(fitted)
			b.commit()


static func _outer_radius(x: float) -> float:
	for i in OUTER.size() - 1:
		if x <= OUTER[i + 1].x:
			return lerpf(OUTER[i].y, OUTER[i + 1].y,
				clampf((x - OUTER[i].x) / (OUTER[i + 1].x - OUTER[i].x), 0.0, 1.0))
	return OUTER[-1].y


static func _build_insert(b) -> void:
	# Dense longitudinal rings follow the fender's curve, including its rear return.
	# The original engine's long straight casing spans would bridge across that curve.
	var xs: Array[float] = []
	for i in 97:
		xs.append(lerpf(SOURCE_FRONT, SOURCE_REAR, float(i) / 96.0))
	for stop: Vector2 in OUTER:
		xs.append(stop.x)
	xs.sort()
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] < 0.00001:
			continue
		b.loft(Nacelle._ring(xs[i], 0.0, _outer_radius(xs[i])),
			Nacelle._ring(xs[i + 1], 0.0, _outer_radius(xs[i + 1])), _case_paint, false)
	b.poly(Nacelle._ring(SOURCE_REAR, 0.0, _outer_radius(SOURCE_REAR)), "#10181d", Vector3.RIGHT)
	if b.aft:
		# The rear pod is a closed fairing for now; a dorsal intake can be designed
		# separately without a second forward-facing fan competing with the nose.
		b.poly(Nacelle._ring(SOURCE_FRONT, 0.0, 0.50), _case_paint, Vector3.LEFT)
	else:
		# Lip, throat, fan and spinner share one mapping and stay aligned.
		Nacelle._annulus(b, SOURCE_FRONT, 0.0, 0.445, 0.50, _intake_paint, Vector3.LEFT)
		Nacelle._inner_throat(b, 0.0, SOURCE_FRONT, 0.445, -3.10, 0.405)
		b.poly(Nacelle._ring(-3.10, 0.0, 0.405), "#10181d", Vector3.LEFT)
		Nacelle._fan(b, 0.0)
		Nacelle._bullet(b, 0.0)
	# A restrained parting line distinguishes the insert from its painted cover.
	# No hanging struts or broad barrel bands interrupt the continuous silhouette.
	var x0 := -2.91
	var x1 := -2.88
	b.loft(Nacelle._ring(x0, 0.0, _outer_radius(x0) * 1.004),
		Nacelle._ring(x1, 0.0, _outer_radius(x1) * 1.004), "#263e48", false)
	Nacelle._annulus(b, x0, 0.0, _outer_radius(x0), _outer_radius(x0) * 1.004, "#263e48", Vector3.LEFT)
	Nacelle._annulus(b, x1, 0.0, _outer_radius(x1), _outer_radius(x1) * 1.004, "#263e48", Vector3.RIGHT)


static func _case_paint(p: Vector3, n: Vector3) -> Color:
	var c := Color("#1c303b").lerp(Color("#496773"), clampf((p.y + 0.25) / 1.35, 0.0, 1.0))
	return c.lerp(Color("#10181d"), maxf(0.0, -n.y) * 0.65)


static func _intake_paint(p: Vector3, _n: Vector3) -> Color:
	return Color("#405d68").lerp(Color("#819da3"), clampf((p.y + 0.09) / 1.14, 0.0, 1.0))


class FittedBuilder extends RefCounted:
	var target
	var profile: Callable
	var radius: Callable
	var span: Vector2
	var side := 0.0
	var aft := false

	func point(p: Vector3) -> Vector3:
		var t := clampf((p.x - SOURCE_FRONT) / (SOURCE_REAR - SOURCE_FRONT), 0.0, 1.0)
		var x := lerpf(span.x, span.y, t)
		var f: Vector4 = profile.call(x)
		var normalized := Vector2(p.y - Nacelle.HEIGHT, p.z) / float(radius.call(p.x))
		var taper := lerpf(1.0, 0.14, smoothstep(0.78, 1.0, t))
		if aft:
			taper *= lerpf(0.28, 1.0, smoothstep(0.0, 0.18, t))
		# Lower, broader bellies project beyond the cover. The upper shoulders
		# narrow back inside it, preserving the integrated fender/pod silhouette.
		var centre := f.y - 0.35
		var upper := maxf(0.05, f.y + f.z - 0.022 - centre)
		var bottom := (-0.20 if aft else -0.13) - 0.09 * sin(PI * t)
		var lower := maxf(0.12, centre - bottom)
		var shoulder := smoothstep(0.0, 0.78, normalized.x)
		var width := lerpf(f.w * 1.36 + 0.15, f.w * 0.91, shoulder)
		var outward := 0.15 * (1.0 - shoulder) * taper
		# Keep the entire front mouth and recessed fan round, then transition to
		# the curved cover behind them. The lip sits ahead of the fender's tip.
		var mouth := 0.0 if aft else 1.0 - smoothstep(0.13, 0.34, t)
		centre = lerpf(centre, 0.48, mouth)
		upper = lerpf(upper, 0.57, mouth)
		lower = lerpf(lower, 0.57, mouth)
		width = lerpf(width, 0.60, mouth)
		outward = lerpf(outward, 0.15, mouth)
		var rise := upper if normalized.x >= 0.0 else lower
		return Vector3(x, centre + normalized.x * rise * taper,
			side + signf(side) * outward + normalized.y * width * taper)

	func ring(source: PackedVector3Array) -> PackedVector3Array:
		var result := PackedVector3Array()
		for p in source:
			result.append(point(p))
		return result

	func loft(a: PackedVector3Array, c: PackedVector3Array, shade, caps := true) -> void:
		# Rebuild face normals after deformation; the builder paints the final surfaces.
		target.loft(ring(a), ring(c), shade, caps)

	func poly(points: PackedVector3Array, shade, normal: Vector3) -> void:
		target.poly(ring(points), shade, normal)

	func quad(a: Vector3, c: Vector3, d: Vector3, e: Vector3, shade, normal: Vector3) -> void:
		var pa := point(a)
		var pc := point(c)
		var pd := point(d)
		var pe := point(e)
		var mapped := (pc - pa).cross(pd - pa).normalized()
		if (c - a).cross(d - a).dot(normal) < 0.0:
			mapped = -mapped
		target.quad(pa, pc, pd, pe, shade, mapped)
