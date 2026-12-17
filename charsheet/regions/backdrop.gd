extends RefCounted
## A continuous floor and a stepped studio wall. All light is painted into the
## vertex colours, including the reflection of the central glass on the floor.

func build(b) -> void:
	b.fog = 0.0
	b.light = 0.0
	b.view_origin = Vector3(0, 0.84, 7.65)
	# Cool light at shoulder height, falling into shadow at the skirting.
	var levels := [[-1.0, "#192932"], [0.0, "#304851"], [1.32, "#607a80"],
		[1.86, "#516b74"], [2.65, "#21343e"], [5.0, "#10191f"], [12.0, "#10191f"]]
	for i in range(1, levels.size()):
		var low: Array = levels[i - 1]
		var high: Array = levels[i]
		b.box_d(-30, 30, low[0], high[0], 1.5, 1.65,
			{"vgrad": [low[0], high[0], low[1], high[1], 1.0]})
	b.box_d(-30, 30, -0.02, 0.072, 1.45, 1.5, "#16262d")
	b.box_d(-30, 30, 0.067, 0.076, 1.44, 1.5, "#58717a")
	# Splayed reveals and fine verticals framing the two groups.
	for side in [-1, 1]:
		for i in 3:
			var x: float = side * (3.53 + 0.085 * i)
			b.box_d(x - 0.055, x + 0.055, 0, 5, 1.43 - i * 0.04, 1.5,
				{"all": "#21343e", "vmul": [0, 2.4, 0.48, 1.36]})
			b.box_d(x - 0.004, x + 0.004, 0, 5, 1.42 - i * 0.04, 1.48, "#536b70")
		b.box_d(3.77 * side - 0.05, 3.77 * side + 0.05, 0, 5, 1.25, 1.5, "#10191f")
		for i in 3:
			var x: float = side * (0.54 + 0.045 * i)
			var y := 2.32 - i * 0.085
			b.box_d(x - 0.014, x + 0.014, 0, y, 1.34, 1.5,
				{"vgrad": [0, y, "#27343a", "#9d805a", 1.0]})
	# One amber, stepped light behind the central hat. Side fins pick up its spill.
	for i in range(-4, 5):
		var x := i * 0.11
		var h := 2.82 - absi(i) * 0.108
		b.box_d(x - 0.055, x + 0.055, 0, h, 1.38, 1.5, "#26363b")
		b.box_d(x - 0.049, x + 0.049, 0.07, h - 0.023, 1.369, 1.38,
			{"vgrad": [0.1, h, "#79563c", "#ffd394", 1.0]})
		b.glow(Vector3(x, h - 0.45, -1.32), 0.82, "#ffc878", 0.043, 2.4)
	b.box_d(-30, 30, -0.25, 0, -7.5, 1.6, {"all": "#101a20", "top": "#1b2b32"})
	for side in [-1, 1]:
		var inner := Color("#d08e4d", 0.34)
		var clear := Color("#d08e4d", 0.0)
		b.overlay_poly(PackedVector3Array([Vector3(0, 0.001, -1.34), Vector3(side * 0.57, 0.001, -1.34),
			Vector3(side * 1.25, 0.001, 3.42), Vector3(0, 0.001, 3.42)]), [inner, inner, clear, clear])
	b.box_d(-30, 30, -0.01, 0.001, -2.94, -2.925, "#435458")
	b.box_d(-30, 30, -0.01, 0.001, -3.0, -2.99, "#293a41")
