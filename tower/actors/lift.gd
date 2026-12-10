extends "res://foot/lift_actor.gd"
## The casino tower's EAST LIFT: the cab between the arcade bay at L1, the public walk at L2 and a
## ledge at L4 (the grand entry's level), in the slot of the foot kit's lift housing on the east
## face. Everything is the shared module openworld/lift/lift.gd (through foot/lift_actor.gd, the
## cab light toned for a walk); the spec is the foot's own lift
## part (tower/regions/foot_shared.gd, through Foot.lift_spec), the slot, the housing and the
## ledges are drawn by the foot kit (foot/parts/lift.gd, "spawn": false there).
## The cab waits at L2 (the walk); the key rides the module's default cycle L2 -> L4 -> L1 -> L2,
## so every stop can be reached from every other one.
## Ride test: tower/tools/ride_check.gd.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Foot = preload("res://foot/foot.gd")
const FootShared = preload("res://tower/regions/foot_shared.gd")


func setup(world, opts: Dictionary) -> void:
	name = "lift"
	var sp: Dictionary = Foot.lift_spec(FootShared.spec(null), "casino_east")
	sp["home"] = 1
	setup_lift(world, opts, sp)
