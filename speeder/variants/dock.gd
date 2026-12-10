extends "res://speeder/actors/dock.gd"
const Session = preload("res://speeder/variants/session.gd")
const WIDE_BODY_CLEARANCE := 0.24

func setup(world, opts: Dictionary) -> void:
	super.setup(world, Session.options(opts))
	if Session.flight and Session.selected != 2:
		# Move the complete practice deck, rails and colliders together. The original
		# exit at z=2.2 still has 0.31 m of deck before the edge (walker radius 0.26).
		position.z = WIDE_BODY_CLEARANCE
