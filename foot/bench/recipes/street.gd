extends RefCounted
## Bench recipe "street" (the default; scene footbench, --bench=street): direction B's walk and trunk
## (ARCADE STREET) on all three hosts, from the kit's parts: a 5 m walk at L2 with a corner, piers to
## the ground with coves, recesses and a tie band, an overhang, a shop, a stair door, a stub with its
## gate, slits; host a also gets a working lift (L1, L2, L4) and a door at L1; host c is the cheap one.
## specs(h) -> {"a": spec, "b": spec, "c": spec}; h[key]["half"] = Vector2(half x, half d) of the host.
## A copy of this file with other parts is a new recipe: --bench=<its name>.

const OpenPlan = preload("res://openworld/plan.gd")


func specs(h: Dictionary) -> Dictionary:
	var l1 := OpenPlan.layer_y(0)
	var l2 := OpenPlan.layer_y(1)
	var l4 := OpenPlan.layer_y(3)
	var r := {}
	# a: square 100 x 100, south + west walk, SW corner, lift on the south face
	var ha: Vector2 = h["a"]["half"]
	var pa := [-36.0, -12.0, 12.0, 36.0]
	r["a"] = {
		"faces": [
			{"side": "south", "o": ha.y, "t0": -ha.x, "t1": ha.x, "parts": _trunk(pa, [0.0], l2) + [
				{"kind": "shop", "t": -24.0},
				{"kind": "stair", "t": 26.0, "dir": -1.0},
				{"kind": "lift", "id": "bench_a", "t": 2.0, "back": ha.y - 8.0, "front": ha.y + 2.5, "y0": l1 - 6.0,
					"top": l4 + 14.0, "stops": [l1, l2, l4], "ledges": [l1, l4]},
				{"kind": "sign", "t": -24.0, "o": ha.y + 5.0 - 2.6 + 0.05, "y": l2 + 12.9, "text": "BENCH", "h": 1.6}]},
			{"side": "west", "o": ha.x, "t0": -ha.y, "t1": ha.y, "parts": _trunk(pa, [], l2) + [
				{"kind": "shop", "t": 20.0},
				{"kind": "stub", "t": 0.0, "len": 9.0}]},
			{"side": "north", "o": ha.y, "parts": [{"kind": "door", "t": 0.0, "y": l1, "o": ha.y, "h": 26.0, "ledge": [-7.0, 7.0, 6.0]}]},
		],
		"walk": {"along": [{"face": "south", "ends": ["gate", "join"]}, {"face": "west", "ends": ["join", "wall"]}],
			"corners": [["south", "west", {"parts": [{"kind": "corner_pier"}]}]]},
		"figures": [["south", -21.0, ha.y + 2.0, l2, 95.0], ["west", 6.0, ha.x + 3.0, l2, 300.0]],
	}
	# b: rectangle 60 (x) x 100 (d), south + east walk (unequal sides), SE corner
	var hb: Vector2 = h["b"]["half"]
	r["b"] = {
		"faces": [
			{"side": "south", "o": hb.y, "t0": -hb.x, "t1": hb.x, "parts": _trunk([-18.0, 0.0, 18.0], [], l2) + [
				{"kind": "shop", "t": -9.0}]},
			{"side": "east", "o": hb.x, "t0": -hb.y, "t1": hb.y, "parts": _trunk([-36.0, -12.0, 12.0, 36.0], [0.0], l2) + [
				{"kind": "stair", "t": 30.0, "dir": -1.0},
				{"kind": "stub", "t": -24.0, "len": 9.0}]},
		],
		"walk": {"along": [{"face": "south", "ends": ["join", "wall"]}, {"face": "east", "ends": ["wall", "join"]}],
			"corners": [["south", "east", {"parts": [{"kind": "corner_pier"}]}]]},
		"figures": [["south", -6.0, hb.y + 2.0, l2, 80.0]],
	}
	# c: the generated tower stand-in, cheap: south walk, piers, a shop
	var hc: Vector2 = h["c"]["half"]
	r["c"] = {
		"faces": [{"side": "south", "o": hc.y, "t0": -hc.x, "t1": hc.x, "parts": _trunk(pa, [], l2) + [{"kind": "shop", "t": 0.0}]}],
		"walk": {"along": [{"face": "south"}]},
	}
	return r


func _trunk(piers: Array, slits: Array, l2: float) -> Array:
	var r: Array = [{"kind": "piers", "t": piers}, {"kind": "coves", "t": piers},
		{"kind": "recess", "piers": piers}, {"kind": "band", "y": -100.0, "piers": piers},
		{"kind": "overhang", "y": l2 + 12.0}]
	for s in slits:
		r.append({"kind": "slits", "t": s, "y0": -62.0, "y1": -20.0})
	return r
