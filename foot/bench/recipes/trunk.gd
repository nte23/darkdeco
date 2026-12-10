extends RefCounted
## Bench recipe "trunk" (scene footbench, --bench=trunk): the deep trunk and the L1 dock
## (foot/parts/trunk.gd) on the three hosts.
##   a  square 100 x 100: two tiers (130, 150 m) and the battered base on the south and west faces
##      (the south face wraps the SW corner), THE L1 DOCK on the south face over the middle bay (a truss
##      bracket, the car gap, one lamp, a figure), one dim slit in a lower-tier bay
##   b  60 x 100: three tiers (100, 120, 110 m) on the south and east faces (east wraps the SE corner),
##      one dim slit in an upper-tier bay of the east face
##   c  the generated tower stand-in: Trunk.box_spec(), cheap, canyon faces south, west and east
## specs(h) -> {"a": spec, "b": spec, "c": spec}; h[key]["half"] = Vector2(half x, half d).

const OpenPlan = preload("res://openworld/plan.gd")
const Trunk = preload("res://foot/parts/trunk.gd")

const SCREEN := 2.6          ## = the tiers' default screen (the dock stands on it)


func specs(h: Dictionary) -> Dictionary:
	var l1 := OpenPlan.layer_y(0)
	var r := {}
	# a: tiers on south + west, the dock on the south face
	var ha: Vector2 = h["a"]["half"]
	var pa := [-36.0, -12.0, 12.0, 36.0]
	var wrap := 6.0 + 2.5 + 9.0          # proud + step + batter: the deepest the tiers reach
	r["a"] = {
		"faces": [
			{"side": "south", "o": ha.y, "t0": -ha.x, "t1": ha.x, "parts": [
				{"kind": "trunk/tiers", "piers": pa, "ext1": wrap},
				{"kind": "trunk/dock", "t": 0.0, "o": ha.y + SCREEN, "y": l1},
				{"kind": "slits", "t": -24.0, "y0": -250.0, "y1": -180.0, "o": ha.y + 0.3, "panel": false}]},
			{"side": "west", "o": ha.x, "t0": -ha.y, "t1": ha.y, "parts": [
				{"kind": "trunk/tiers", "piers": pa},
				{"kind": "slits", "t": 24.0, "y0": -95.0, "y1": -30.0, "o": ha.x + 0.3, "panel": false}]},
		],
		"figures": [["south", 2.4, ha.y + SCREEN + 2.0, l1, 0.0]],
	}
	# b: three tiers on south + east (unequal faces)
	var hb: Vector2 = h["b"]["half"]
	r["b"] = {
		"faces": [
			{"side": "south", "o": hb.y, "t0": -hb.x, "t1": hb.x, "parts": [
				{"kind": "trunk/tiers", "piers": [-11.0, 11.0], "heights": [100.0, 120.0, 110.0]}]},
			{"side": "east", "o": hb.x, "t0": -hb.y, "t1": hb.y, "parts": [
				{"kind": "trunk/tiers", "piers": [-25.0, 0.0, 25.0], "heights": [100.0, 120.0, 110.0], "ext1": wrap},
				{"kind": "slits", "t": 12.5, "y0": -80.0, "y1": -30.0, "o": hb.x + 0.3, "panel": false}]},
		],
	}
	# c: the default foot of a plain box (cheap)
	var hc: Vector2 = h["c"]["half"]
	r["c"] = Trunk.box_spec(Rect2(-hc.x, -hc.y, hc.x * 2.0, hc.y * 2.0), ["south", "west", "east"], 7, h["c"]["pal"], l1)
	return r
