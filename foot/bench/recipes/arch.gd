extends RefCounted
## Bench recipe "arch" (scene footbench, --bench=arch): THE GREAT ARCH (foot/parts/arch.gd) in its
## variants, no walk, so the arches are judged alone in the fog:
##   (every surround here runs down as a buttress, key "base": to the ground, or onto the block below;
##   flat heads by default)
##   a south: three sizes side by side and below: 24 m (gantry), 32 m (pipes; flat heads: the reel pile and round niches were rejected) with sills at y 30,
##            40 m (a parked machine's nose, a loading lip with its car gap) with its sill at y -50
##   b south: HOST MODE: a plain round-headed opening (the host's masonry, drawn here by the same part
##            with one reveal and no glow), lit at the back by an "arch/host" part (gantry);
##            below it an arch with its sill at y -120 going down into the haze (pipes, lip)
##   b east:  an arch low on the trunk, its sill at L1, a flat head (nose, lip with a car gap)
##   c south: cheap mode (a generated tower): 32 m, pipes
## specs(h) -> {"a", "b", "c"}; h[key]["half"] = Vector2(half x, half d).

const OpenPlan = preload("res://openworld/plan.gd")


func specs(h: Dictionary) -> Dictionary:
	var l1 := OpenPlan.layer_y(0)
	var gy := OpenPlan.ground_y()   # fix round 2: every surround runs down as a buttress ("base"), so no
	var r := {}                     # arch reads as a framed niche (the lead's "picture frame")
	var ha: Vector2 = h["a"]["half"]
	r["a"] = {"faces": [{"side": "south", "o": ha.y, "t0": -ha.x, "t1": ha.x, "parts": [
		{"kind": "arch", "t": -26.0, "w": 24.0, "sill": l1 + 30.0, "inside": "gantry", "head": "flat", "base": l1 + 16.0},
		{"kind": "arch", "t": 22.0, "w": 32.0, "sill": l1 + 30.0, "inside": "pipes", "head": "flat", "base": l1 + 16.0},
		{"kind": "arch", "t": 0.0, "w": 40.0, "sill": l1 - 50.0, "inside": "nose", "lip": 6.0, "base": gy},
	]}]}
	var hb: Vector2 = h["b"]["half"]
	var hw := 15.0
	var sill_h := l1 + 10.0
	var hh := 42.0
	r["b"] = {"faces": [
		{"side": "south", "o": hb.y, "t0": -hb.x, "t1": hb.x, "parts": [
			# the host's own opening (stands in for the casino's arcade bay): masonry only
			{"kind": "arch", "t": 0.0, "w": hw * 2.0, "h": hh, "sill": sill_h, "reveals": 1, "glow": 0.0, "proud": 6.0, "plinth": 0.0},
			# host mode: the lit back, the lit reveals, a silhouette, inside the opening's rectangle
			{"kind": "arch/host", "rect": [-hw, hw, sill_h, sill_h + hh], "head": "round", "front": hb.y + 6.0,
				"back": hb.y + 0.4, "inside": "gantry"},
			{"kind": "arch", "t": 0.0, "w": 32.0, "sill": -120.0, "inside": "pipes", "lip": 6.0},
		]},
		{"side": "east", "o": hb.x, "t0": -hb.y, "t1": hb.y, "parts": [
			{"kind": "arch", "t": 0.0, "w": 34.0, "h": 30.0, "head": "flat", "sill": l1, "inside": "nose", "lip": 8.0, "gap": [4.0, 9.0]},
		]},
	]}
	var hc: Vector2 = h["c"]["half"]
	r["c"] = {"faces": [{"side": "south", "o": hc.y, "t0": -hc.x, "t1": hc.x, "parts": [
		{"kind": "arch", "t": 0.0, "w": 32.0, "sill": l1 + 10.0, "inside": "pipes", "head": "flat", "base": gy},
	]}]}
	return r
