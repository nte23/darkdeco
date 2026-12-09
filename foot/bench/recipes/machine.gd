extends RefCounted
## Bench recipe "machine" (scene footbench, --bench=machine): THE MACHINE OF A SERVICE FACE
## (foot/parts/machine.gd) on the three plain hosts, no walk (the machine is judged alone):
##   a  (square 100 x 100)  south: the FAN DRUM at L1..L2 (with its gantry and door)
##                          east:  the LOUVRE lower on the trunk (y -124..-74, its ledge and door)
##                          west:  the DUCT ORGAN (band at L1 - 60, ducts into the haze)
##                          north: the LOUVRE at L1..L2 (the default numbers)
##   b  (60 x 100)          south (the narrow face): the DUCT ORGAN at L1..L2, four ducts
##                          east: the FAN DRUM low on the trunk, three vanes, no plate
##   c  (cheap, generated)  south: the FAN DRUM; east: the LOUVRE (flat tones, no gantries)
## specs(h) -> {"a": spec, "b": spec, "c": spec}; h[key]["half"] = Vector2(half x, half d).

const OpenPlan = preload("res://openworld/plan.gd")


func specs(h: Dictionary) -> Dictionary:
	var l1 := OpenPlan.layer_y(0)
	var r := {}
	var ha: Vector2 = h["a"]["half"]
	r["a"] = {"faces": [
		{"side": "south", "o": ha.y, "t0": -ha.x, "t1": ha.x, "parts": [{"kind": "fan", "t": 0.0, "y": l1 + 40.0}]},
		{"side": "east", "o": ha.x, "t0": -ha.y, "t1": ha.y, "parts": [{"kind": "louvre", "t": -4.0, "y0": -124.0, "y1": -74.0, "w": 32.0, "blades": 5}]},
		{"side": "west", "o": ha.x, "t0": -ha.y, "t1": ha.y, "parts": [{"kind": "duct_organ", "t": 0.0, "band_y": l1 - 60.0}]},
		{"side": "north", "o": ha.y, "t0": -ha.x, "t1": ha.x, "parts": [{"kind": "louvre", "t": 0.0}]},
	]}
	var hb: Vector2 = h["b"]["half"]
	r["b"] = {"faces": [
		{"side": "south", "o": hb.y, "t0": -hb.x, "t1": hb.x, "parts": [{"kind": "duct_organ", "t": 0.0, "band_y": l1 + 6.0,
			"size": 6.5, "pitch": 10.0, "tops": [30.0, 52.0, 40.0, 18.0], "door_at": 2}]},
		{"side": "east", "o": hb.x, "t0": -hb.y, "t1": hb.y, "parts": [{"kind": "fan", "t": 8.0, "y": -110.0, "r": 12.0,
			"vanes": 3, "plate": 0.0, "door": -1.0}]},
	]}
	var hc: Vector2 = h["c"]["half"]
	r["c"] = {"faces": [
		{"side": "south", "o": hc.y, "t0": -hc.x, "t1": hc.x, "parts": [{"kind": "fan", "t": 0.0, "y": l1 + 40.0}]},
		{"side": "east", "o": hc.x, "t0": -hc.y, "t1": hc.y, "parts": [{"kind": "louvre", "t": 0.0}]},
	]}
	return r
