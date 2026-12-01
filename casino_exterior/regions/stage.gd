extends RefCounted
const D = preload("res://casino_exterior/design.gd")

func build(b) -> void:
	b.light = 0.0
	# Empty continuous ground, not a forecourt or external walking network.
	b.quad(Vector3(-100000, D.GROUND_Y, 100000), Vector3(100000, D.GROUND_Y, 100000),
		Vector3(100000, D.GROUND_Y, -100000), Vector3(-100000, D.GROUND_Y, -100000),
		"#304750", Vector3.UP)
