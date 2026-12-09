extends "res://openworld/lift/lift.gd"
## THE PLAZA's lift: the lift tower's cab between the square (L2) and the flight deck (L4). Everything
## is the shared module openworld/lift/lift.gd; the spec comes from plaza/plan.gd lift_spec(), the
## slot is drawn by plaza/regions/garage.gd _lift(), the doors' floors are in plaza/regions/nav.gd.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://plaza/plan.gd")


func setup(world, opts: Dictionary) -> void:
	name = "lift"
	setup_lift(world, opts, Plan.lift_spec())
