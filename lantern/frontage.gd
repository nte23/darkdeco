extends RefCounted
## Re-space solid wall bays in the house's own coordinates. Each axis is
## mirrored about the centre. Protected ranges translate as rigid units,
## including the reveals, jambs and stonework sharing each glass interval.
const Store = preload("res://station/plan.gd")
const Press = preload("res://press/plan.gd")
const Tower = preload("res://tower/plan.gd")
const Valmont = preload("res://valmont/plan.gd")
const Opera = preload("res://opera/plan.gd")
const Auction = preload("res://auction/plan.gd")
const Hotel = preload("res://hotel/plan.gd")
const HotelBlock = preload("res://hotel/regions/block.gd")
const ARCADE_HALF := 45.0


class Axis:
	var limit: float
	var target: float
	var rigid: Array[Vector2] = []
	var gaps: Array[Vector2] = []
	var shrink := 0.0
	var mapped := {}

	func _init(edge: float, width: float, core: float) -> void:
		limit = edge
		target = width
		keep(0.0, core)

	func keep(a: float, b: float) -> void:
		var left := 0.0 if a <= 0.0 and b >= 0.0 else minf(absf(a), absf(b))
		var right := minf(limit, maxf(absf(a), absf(b)))
		if right > left:
			rigid.append(Vector2(left, right))

	func finish() -> void:
		rigid.sort()
		var cursor := 0.0
		var free := 0.0
		for span in rigid:
			if span.x > cursor:
				gaps.append(Vector2(cursor, span.x))
				free += span.x - cursor
			cursor = maxf(cursor, span.y)
		if cursor < limit:
			gaps.append(Vector2(cursor, limit))
			free += limit - cursor
		# Reserve a positive thickness even if a future region adds more glazing.
		shrink = minf(0.84, (limit - target) / maxf(free, 0.001))

	func at(u: float) -> float:
		if mapped.has(u):
			return mapped[u]
		var distance := absf(u)
		var removable := 0.0
		for gap in gaps:
			if distance <= gap.x:
				break
			removable += minf(distance, gap.y) - gap.x
		var result := signf(u) * (distance - shrink * removable)
		mapped[u] = result
		return result


var x: Axis
var z: Axis


func _init(name: String) -> void:
	# Reference edge, new edge, half-width of the rigid centre. Beyond the
	# reference edge, decks and entrance recesses retain their full depth.
	match name:
		"station":
			# The 38 m MERIDIAN nameplate also covers the centre arch.
			x = Axis.new(Store.HALF_X + Store.TOWER_OUT, ARCADE_HALF, 19.0)
			for c in Store.SHOW_C:
				x.keep(c - Store.SHOW_HW, c + Store.SHOW_HW)
			z = Axis.new(39, 20, 6)
		"press":
			x = Axis.new(Press.HALF_BODY_A, 30, Press.MARQUEE_W * 0.5)
			z = x
		"press_hall":
			x = Axis.new(Press.HALF_HALL, 36, 6)
			z = x
		"press_top":
			x = Axis.new(Press.HALF_TOP, 24, Press.HALF_DRUM)
			z = x
		"tower":
			x = Axis.new(49.5, 32, 7)
			z = Axis.new(Tower.HALF_SHAFT_A, 36, Tower.ENTRY_ARCH_HW)
		"tower_crown":
			x = Axis.new(Tower.HALF_SHOULDER, 22, 16)
			z = x
		"valmont":
			var gate := absf(Valmont.ENTRY_PYLONS[0].x) + Valmont.ENTRY_PYLON_HALF.x
			x = Axis.new(Valmont.FP_PODIUM[1], 33, gate)
			z = Axis.new(46, 29, 1)
		"lysandre":
			x = Axis.new(56, 35, 21)
			z = Axis.new(56, 35, 21)
		"club":
			# Uniform fit preserves the round gate and the Q medallion.
			x = Axis.new(0, 0, 0)
			z = x
		"hotel":
			x = Axis.new(Hotel.HALF_BLOCK, 40, 25) # VESPER on the cap.
			x.keep(HotelBlock.WING_CH - Hotel.CHANNEL_W * 0.5, HotelBlock.WING_CH + Hotel.CHANNEL_W * 0.5)
			z = Axis.new(45, 28, 4)
		"opera":
			x = Axis.new(Opera.HALF, 39, Opera.MARQUEE_HALF)
			z = Axis.new(45, 24, 6)
		"exchange":
			x = Axis.new(60, 37, 25)
			z = Axis.new(39, 19, 10)
		"auction":
			# The ribs, slab and glazing of this octagon share diagonal seams.
			x = Axis.new(Auction.HALF_BOX, 35, Auction.PLINTH_HALF)
			z = Axis.new(Auction.HALF_BOX, 44, Auction.PLINTH_HALF + Auction.BODY_DC)
			for axis: Axis in [x, z]:
				axis.keep(Auction.HALF_BOX - Auction.CHAMF_BOX, Auction.HALF_BOX)


## Separate a detail that has its own rhythm from the masonry around it.
static func detail(parent, title: String):
	var node := Node3D.new()
	node.name = title
	parent.root.add_child(node)
	var builder = parent.root.get_parent().new_builder(node, title)
	builder.light = parent.light
	builder.view_origin = parent.view_origin
	return builder


func reserve_glass(points: PackedVector3Array) -> void:
	# The window buffer is a triangle list. Preserve the union of each pane's
	# projections on both axes, including curved and angled facades.
	for i in range(0, points.size(), 3):
		var lo := points[i].min(points[i + 1]).min(points[i + 2])
		var hi := points[i].max(points[i + 1]).max(points[i + 2])
		x.keep(lo.x, hi.x)
		z.keep(lo.z, hi.z)


func finish() -> void:
	x.finish()
	if z != x:
		z.finish()


func apply(builder, street: float, depth: float) -> void:
	var buffers := [builder.surf, builder.win, builder.over, builder.glowbuf]
	for extra in builder._extra:
		buffers.append(extra[0])
	for buffer in buffers:
		var points: PackedVector3Array = buffer.verts
		for i in points.size():
			var p := points[i]
			if p.y < street:
				p.y = street + (p.y - street) * depth
			points[i] = Vector3(x.at(p.x), p.y, z.at(p.z))
		buffer.verts = points
