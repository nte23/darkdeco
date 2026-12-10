extends RefCounted
## Bench recipe "street" (the default; scene footbench, --bench=street): THE L2 STREET part family
## (foot/parts/street.gd) on all three hosts, over B's trunk (piers, coves, recesses, a tie band):
##   a  the covered walk: south face with a shop under a gallery canopy, a stair door, a lift, lamps
##      by the 30 m rule, paving joints, figures in the shop's light; the SW corner (the canopy turns
##      it); the west face uncovered in front of a stretch (canopy "skip"); the east face with the
##      FOOTBRIDGE (33 m) to a small landing in the avenue between a and b (a stand-in: on the bench
##      the hosts stand 90 m apart, the city's canyons are 30 m)
##   b  south + west walks, a shop with its own awning, the second footbridge (33 m) from its west
##      walk to the same landing (both bridges meet it)
##   c  the generated tower stand-in in cheap mode: the same set (covered walk, shop, stair, lamps,
##      a corner, an uncovered stretch, a footbridge with a gate to a landing)
## specs(h) -> {"a": spec, "b": spec, "c": spec}; h[key]["half"] = Vector2(half x, half d) of the host.

const OpenPlan = preload("res://openworld/plan.gd")
const HOST_X := {"a": -170.0, "b": 0.0, "c": 170.0}   ## = foot/bench/regions/hosts.gd (landing maths)


func specs(h: Dictionary) -> Dictionary:
	var l1 := OpenPlan.layer_y(0)
	var l2 := OpenPlan.layer_y(1)
	var l4 := OpenPlan.layer_y(3)
	var r := {}
	var ha: Vector2 = h["a"]["half"]
	var hb: Vector2 = h["b"]["half"]
	var hc: Vector2 = h["c"]["half"]
	var pa := [-36.0, -12.0, 12.0, 36.0]
	# the landing between a and b (world x): a's east walk edge .. b's west walk edge
	var a_edge: float = HOST_X["a"] + ha.x + 5.0
	var b_edge: float = HOST_X["b"] - hb.x - 5.0
	var span := 33.0
	var land_d := (b_edge - a_edge) - 2.0 * span
	var bridge_d := 10.0                      # both bridges at d 10 (a's east face: t = -d; b's west: t = d)
	# ---- a ----
	r["a"] = {
		"faces": [
			{"side": "south", "o": ha.y, "t0": -ha.x, "t1": ha.x, "parts": _trunk(pa, [0.0], l2) + [
				{"kind": "shop", "t": -24.0, "awning": false, "name": "TABAC", "figures": 2},
				{"kind": "stair", "t": 26.0, "dir": -1.0},
				{"kind": "lift", "id": "bench_a", "t": 2.0, "back": ha.y - 8.0, "front": ha.y + 2.5, "y0": l1 - 6.0,
					"top": l4 + 14.0, "stops": [l1, l2, l4], "ledges": [l1, l4]},
				{"kind": "street/canopy", "piers": pa},
				{"kind": "street/lamps"},
				{"kind": "street/paving"}]},
			{"side": "west", "o": ha.x, "t0": -ha.y, "t1": ha.y, "parts": _trunk(pa, [], l2) + [
				{"kind": "shop", "t": 30.0, "name": "CAFE"},
				# uncovered in front of the host's (imagined) lit windows: t -30 .. 14
				{"kind": "street/canopy", "piers": pa, "skip": [[-30.0, 14.0]]},
				{"kind": "street/lamps"},
				{"kind": "street/paving"}]},
			{"side": "east", "o": ha.x, "t0": -ha.y, "t1": ha.y, "parts": _trunk(pa, [], l2) + [
				{"kind": "street/bridge", "t": -bridge_d, "len": span, "w": 4.0, "land": {"w": 9.0, "d": land_d, "open": 4.0}},
				{"kind": "street/canopy", "piers": pa},
				{"kind": "street/lamps"},
				{"kind": "street/paving"}]},
			{"side": "north", "o": ha.y, "parts": [{"kind": "door", "t": 0.0, "y": l1, "o": ha.y, "h": 26.0, "ledge": [-7.0, 7.0, 6.0]}]},
		],
		"walk": {"along": [{"face": "south", "ends": ["join", "join"]}, {"face": "west", "ends": ["join", "wall"]},
				{"face": "east", "ends": ["wall", "join"]}],
			"corners": [["south", "west", {"parts": [{"kind": "corner_pier"}, {"kind": "street/canopy"}]}],
				["south", "east", {"parts": [{"kind": "corner_pier"}, {"kind": "street/canopy"}]}]]},
		"figures": [["west", 24.0, ha.x + 3.0, l2, 200.0]],
	}
	# ---- b ----
	r["b"] = {
		"faces": [
			{"side": "south", "o": hb.y, "t0": -hb.x, "t1": hb.x, "parts": _trunk([-18.0, 0.0, 18.0], [], l2) + [
				{"kind": "shop", "t": -6.0, "name": "RADIO", "figures": 1},
				{"kind": "street/canopy", "piers": [-18.0, 0.0, 18.0]},
				{"kind": "street/lamps"},
				{"kind": "street/paving"}]},
			{"side": "west", "o": hb.x, "t0": -hb.y, "t1": hb.y, "parts": _trunk(pa, [], l2) + [
				{"kind": "street/bridge", "t": bridge_d, "len": span, "w": 4.0, "lamp": false, "end": "join"},
				{"kind": "stair", "t": 32.0, "dir": -1.0},
				{"kind": "street/canopy", "piers": pa},
				{"kind": "street/lamps"},
				{"kind": "street/paving"}]},
		],
		"walk": {"along": [{"face": "south", "ends": ["wall", "join"]}, {"face": "west", "ends": ["join", "wall"]}],
			"corners": [["south", "west", {"parts": [{"kind": "corner_pier"}, {"kind": "street/canopy"}]}]]},
	}
	# ---- c (cheap) ----
	r["c"] = {
		"faces": [
			{"side": "south", "o": hc.y, "t0": -hc.x, "t1": hc.x, "parts": _trunk(pa, [], l2) + [
				{"kind": "shop", "t": 0.0, "awning": false, "name": "DINER", "figures": 1},
				{"kind": "stair", "t": 30.0, "dir": -1.0},
				{"kind": "street/canopy", "piers": pa, "skip": [[-50.0, -22.0]]},
				{"kind": "street/lamps"},
				{"kind": "street/paving"}]},
			{"side": "west", "o": hc.x, "t0": -hc.y, "t1": hc.y, "parts": _trunk(pa, [], l2) + [
				{"kind": "street/bridge", "t": 0.0, "len": 28.0, "end": "gate", "land": {"w": 8.0, "d": 6.0}},
				{"kind": "street/canopy", "piers": pa},
				{"kind": "street/lamps"}]},
		],
		"walk": {"along": [{"face": "south", "ends": ["join", "wall"]}, {"face": "west", "ends": ["join", "wall"]}],
			"corners": [["south", "west", {"parts": [{"kind": "corner_pier"}, {"kind": "street/canopy"}]}]]},
	}
	return r


## B's trunk under the walk (trunk family) and the coves (street): no overhang (the canopy covers).
func _trunk(piers: Array, slits: Array, l2: float) -> Array:
	var r: Array = [{"kind": "piers", "t": piers}, {"kind": "coves", "t": piers},
		{"kind": "recess", "piers": piers}, {"kind": "band", "y": -100.0, "piers": piers}]
	for s in slits:
		r.append({"kind": "slits", "t": s, "y0": -62.0, "y1": -20.0})
	return r
