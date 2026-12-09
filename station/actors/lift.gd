extends "res://openworld/lift/lift.gd"
## MERIDIAN's lift: the cab between STATION WEST's terrace (L2, at the platform's height) and the
## plaza (L4), in the slot on the west tower's front. Everything is the shared module
## openworld/lift/lift.gd; the spec comes from station/plan.gd lift_spec(), the slot and the door
## frames are drawn by station/regions/liftway.gd, the floors at both doors are in
## station/regions/nav.gd (L4) and nav_l2.gd (the terrace).
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://station/plan.gd")


func setup(world, opts: Dictionary) -> void:
	name = "lift"
	setup_lift(world, opts, Plan.lift_spec())
