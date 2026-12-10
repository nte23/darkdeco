extends RefCounted
## HALL SET (getaway): THE POKER TABLE in parts. The casino's centerpiece (casino/regions/
## centerpiece.gd: dais, table, dressing, chairs, chandelier, painted light) is ONE mesh per
## material, so nothing of it can be hidden alone. This region builds the same centerpiece again
## from the same code (an inner subclass, not a copy of the code), split into nodes, and hides
## the casino's own node (the casino scene itself is untouched):
##   base        dais, table, chairs (the dressing left out)
##   chandelier  the chandelier alone, its node's origin on the stem's head (meta "pivot"): the
##               cards module sways it after the car has passed under it
##   light       the painted light as the casino draws it: the chair shadows and the two frontal
##               sheets of the cone of haze
##   shadows     the chair shadows alone
##   dress_keep  the dressing on the felt that never flies (cards, chips, glasses)
##   dress_h / dress_m / dress_hm   the items that fly in the T1 hit / the miss / both: the cards
##               module (getaway/fx/cards.gd, pick_keys) names them, and hides each group from
##               the first birth of its case, so the board never doubles
## The cone of haze is two flat sheets facing the entry camera: from the side (S11, the hop in
## profile) they stand edge-on and read as one thin warm vertical line under the chandelier. A
## small node (haze_switch) shows "light" while the camera looks at the sheets and "shadows"
## alone while it looks along them: a pure function of this frame's camera.
## Built only when the casino's centerpiece is (--hide / --only honoured); without the cards
## module all four dressing groups stay shown, so the table reads as the casino's.

const Builder = preload("res://scripts/builder.gd")
const CP = preload("res://casino/regions/centerpiece.gd")
const Cards = preload("res://getaway/fx/cards.gd")

const EDGE_ON := 0.45   ## |cos| between the view and the sheets' normal under which the haze hides
const GROUPS := ["keep", "h", "m", "hm"]


class Copy extends "res://casino/regions/centerpiece.gd":
	var part := "base"
	var group := ""
	var groups: Dictionary = {}     ## dressing key -> group

	func build(b) -> void:
		K.begin(b)
		match part:
			"base":
				_dais(b)
				_table(b)
				_chairs(b)
			"chandelier":
				_chandelier(b)
			"light":
				_light(b)
			"shadows":
				_shadows(b)
			"dress":
				_dress(b)

	## the table's own call: the dressing is built in its groups instead
	func _dressing(_b) -> void:
		pass

	func _want(key: String) -> bool:
		return String(groups.get(key, "keep")) == group

	## centerpiece.gd _dressing, item by item, each item only in its group (same calls, same order)
	func _dress(b) -> void:
		var c := Vector3(CX, FELT_Y, -CD)
		var po: Vector3 = chair_xform(PLAYER_CHAIR).origin
		var up := Vector3(c.x - po.x, 0.0, c.z - po.z).normalized()
		var across := Vector3(-up.z, 0.0, up.x)
		var marks: Array = [[1, true], [3, false], [2, true], [1, false], [3, true]]
		for k in 5:
			if _want("board%d" % k):
				_card_up(b, c + across * (float(k) - 2.0) * (CARD_W + 0.03), up, int(marks[k][0]), bool(marks[k][1]))
		var dk: Vector3 = c + across * 0.62 + up * 0.10
		if _want("deck"):
			var deck: Array = []
			for sg in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var q: Vector3 = dk + up * (CARD_L * 0.5 * sg[0]) + across * (CARD_W * 0.5 * sg[1])
				deck.append(Vector2(q.x, -q.z))
			b.prism_y(deck, FELT_Y, FELT_Y + 0.035, K.SF("#b8956a", "#9c7d58", CREAM))
			_card_down(b, dk + Vector3(0.0, 0.035, 0.0), up)
		var pot: Array = [[-0.24, 0.26, 2], [-0.11, 0.31, 1], [0.03, 0.27, 3], [0.15, 0.33, 0], [0.26, 0.26, 2]]
		for mi in pot.size():
			var m: Array = pot[mi]
			if _want("pot%d" % mi):
				_stack(b, c + across * float(m[0]) - up * float(m[1]), 1, int(m[2]))
		for i in CHAIRS.size():
			var t: Transform3D = chair_xform(i)
			var f: Vector3 = -t.basis.z
			var sd: Vector3 = t.basis.x
			var edge: Vector3 = Vector3(t.origin.x, FELT_Y, t.origin.z) + f * (CHAIR_OFF + RAIL_W)
			if i == PLAYER_CHAIR or HANDS.has(i):
				if _want("sc%d_0" % i):
					_card_down(b, edge + f * 0.20 - sd * 0.035, (f + sd * 0.25).normalized())
				if _want("sc%d_1" % i):
					_card_down(b, edge + f * 0.21 + sd * 0.05 + Vector3(0.0, 0.002, 0.0), (f - sd * 0.2).normalized())
			if not HANDS.has(i):
				continue
			if _want("sx%d" % i):
				var cnt: int = 2 + (i * 7) % 3
				for k in cnt:
					var pos: Vector3 = edge + f * (0.44 + 0.07 * float(k % 2)) + sd * (-0.13 + 0.09 * float(k))
					_stack(b, pos, 2 + (i * 5 + k * 3) % 5, (i + k) % 4)
			if GLASSES.has(i) and _want("gl%d" % i):
				var away: float = -1.0 if (chair_xform(PLAYER_CHAIR).origin - t.origin).dot(sd) > 0.0 else 1.0
				_glass(b, edge + f * 0.17 + sd * 0.34 * away)


## shows the cone of haze or the chair shadows alone, by this frame's camera (runs after the
## camera is placed, as casino/actors/reflection.gd does)
class HazeSwitch extends Node:
	var light: Node3D
	var shadows: Node3D

	func _ready() -> void:
		process_priority = 1001

	func _process(_dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null or light == null or shadows == null:
			return
		var fwd: Vector3 = -cam.global_transform.basis.z.normalized()
		var nrm: Vector3 = light.global_transform.basis.z.normalized()
		var on: bool = absf(fwd.dot(nrm)) >= EDGE_ON
		light.visible = on
		shadows.visible = not on


func build(b) -> void:
	var hr: Node = b.root.get_parent()
	var cp := hr.get_node_or_null("centerpiece") as Node3D
	if cp == null:
		return
	var keys := {}
	for k in Cards.pick_keys(false):
		keys[k] = "h"
	for k in Cards.pick_keys(true):
		keys[k] = "hm" if keys.has(k) else "m"
	_part(b, "base", "base", "", keys)
	var ch := _part(b, "chandelier", "chandelier", "", keys)
	ch.set_meta("pivot", Vector3(CP.CX, CP.STEM_TOP, -CP.CD))
	var light := _part(b, "light", "light", "", keys)
	var shadows := _part(b, "shadows", "shadows", "", keys)
	shadows.visible = false
	for g in GROUPS:
		_part(b, "dress_" + String(g), "dress", String(g), keys)
	cp.visible = false
	var sw := HazeSwitch.new()
	sw.name = "haze_switch"
	sw.light = light
	sw.shadows = shadows
	b.root.add_child(sw)


func _part(b, nm: String, part: String, group: String, keys: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.name = nm
	b.root.add_child(node)
	var pb = Builder.new(node, String(b.region) + "_" + nm, b.mats, b.registry)
	var cpy := Copy.new()
	cpy.part = part
	cpy.group = group
	cpy.groups = keys
	cpy.build(pb)
	pb.commit()
	return node
