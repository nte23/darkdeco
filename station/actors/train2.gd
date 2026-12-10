extends "res://station/actors/train.gd"
## The second train of scene "station": the same adapter (station/actors/train.gd) on the NORTH
## track, running EAST (in the open world: the world's south track U_S, the westbound service at
## platform 1). Game arg --train2-x=<m> stands its nose at local x = m; --no-train hides it too.
## phase only matters for the fallback loop.


func setup(world, opts) -> void:
	track = 1
	dir = 1.0
	arg = "train2-x"
	phase = CYCLE * 0.5
	super.setup(world, opts)
