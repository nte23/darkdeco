extends "res://foot/lift_actor.gd"
## THE COURIER's lift: the foot's lift housing on the south face (t 42, world x 183) between the L2
## walk and the gallery at L4 that joins THE BRIDGE's doorstep. Everything moving is the shared module
## openworld/lift/lift.gd (through foot/lift_actor.gd: the cab light toned for a walk); the spec is the foot's lift part (press/regions/foot_shared.gd, "spawn":
## false), the slot, the gallery, its floors and rails are drawn by the foot kit (foot/parts/lift.gd).
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const FootShared = preload("res://press/regions/foot_shared.gd")
const Foot = preload("res://foot/foot.gd")


func setup(world, opts: Dictionary) -> void:
	name = "lift"
	setup_lift(world, opts, Foot.lift_spec(FootShared.spec(), "courier"))
