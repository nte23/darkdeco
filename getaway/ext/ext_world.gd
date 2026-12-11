extends RefCounted
## EXT WORLD: what the getaway adds to the city for good (owner: outside; module ext,
## getaway/ext/ext.gd builds it once under d.stage.city, so it shows and hides with the city and
## stays after the hand-over: the player can turn round and fly to it).
##
##   build(d, parent)   the teeth and the foot, painted with the city's own materials (the
##                      DecoBuilder, fogged like the city), colliders for the bridges
##
## THE TEETH: the two pier heads the car dodges (the casino tower's centre pier, x -84.5..-65.5;
## ring 1 head 400 with its front at d 55.7, ring 2 head 304 at d 45.9; tower/regions/shaft.gd
## makes them as rounded cushion heads). Each gets a stepped deco cornice under its crest (two
## flat bands, the lower one less deep) and a lantern on a short post on both front corners of the
## cornice, lit with a tight halo and a small painted fan on the stone below it. Amber only in the
## lanterns and their light. The car passes the head's middle; the lanterns stand 8.6 m to the
## sides, so a miss scrapes stone, not a lamp.
##
## THE FOOT: four slim bridges across the main canyon (d 45.9 at the tower's ring-2 piers into the
## south row, d -45 and beyond), at y 236 / 196 / 150 / 100, east, west and right under the fall
## line, so that the shots looking down the fall see them as thin dark bands across the slot,
## one under the other, each further down and paler in the haze. Every bridge lands on a ring-2
## pier front (below its head) and has a solid parapet on both sides (no rails over the void at
## these distances: 1-2 px lines). The highest one (x -64.4..-55.6) carries the ONE warm place at
## the foot of the fall: a lit doorway in the pier at its north end throwing a crisp fan of light
## onto the deck, a lantern on the east parapet, and a small kiosk whose roof is one lit skylight
## (the warm patch the down shots see grow). The pull-out passes over it about 26 m up (x -60,
## y 262; notes/path.md section 4), the lowest point (-25.8, 247, d 23.6) lies east of it.

const Paint = preload("res://getaway/ext/ext_paint.gd")

const DEEP := Color("#10181d")
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const AMBER := Color("#d08e4d")
const HOT := Color("#f6c27a")

## the teeth: [crest top y, front d, x0, x1]; the head (cushion) springs HEAD_R under the crest
const HEADS := [[400.0, 55.7, -84.5, -65.5], [304.0, 45.9, -84.5, -65.5]]
const HEAD_R := 4.41
## the cornice under the crest: [height below the springing (top, bottom), out from the face]
const CORNICE := [[0.0, 1.05, 0.75], [1.05, 1.95, 0.38]]
const LAMP_IN := 0.65        ## the lanterns' centres, in from the cornice's ends (m)
const POST_H := 1.05
const POST_W := 0.2
const LANTERN := Vector2(0.46, 0.56)   ## width, height
## the bridges: [deck top y, x0, x1]; north end at the ring-2 face, south end in the south wall
## [deck top y, x0, x1, d of the south end]. Each lands on a ring-2 pier below its head (centre
## pier x -84.5..-65.5 head 304; i = 1 x -94.5..-85.5 / -64.5..-55.5 head 276; i = 3 x -114.5..
## -105.5 head 200). The south ends go into the south row and stop short of the viaduct, which runs
## WSW through row 3 west of x -25 (its back face at d about -57 at x -56, -80 at x -90, -70 at x -75)
const BRIDGES := [[236.0, -64.4, -55.6, -55.0], [196.0, -94.0, -89.0, -75.0], [150.0, -113.0, -108.0, -75.0], [100.0, -78.0, -72.0, -66.0]]
const BR_D_N := 46.1         ## 0.2 m into the ring-2 pier fronts (d 45.9)

const DECK_T := 1.3
const BR_FOG := 0.7          ## the bridges' fog weight
const KEEL := Vector2(2.2, 1.6)        ## the girder under the deck: width, depth
const PARAPET := Vector2(0.32, 1.1)    ## width, height
## the warm place on the highest bridge: the doorway (x0, x1, height) in the pier at its north end
const DOOR := [1.4, 3.4]     ## half width, height; centred on the bridge
const DOOR_FAN := 5.0        ## how far the door's light reaches along the deck (m)
## the kiosk on the warm bridge: x half width, d north and south ends, wall height; its roof is one
## lit glass light (a skylight with one dark bar), the warm patch the shots looking down see grow
const KIOSK := [2.2, 39.8, 29.8, 2.5]

const LAYER_WALK := 1
const LAYER_FLIGHT := 1 << 3


static func build(d, parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "ExtWorld"
	parent.add_child(root)
	var b = d.world.new_builder(root, "getaway_ext")
	for h in HEADS:
		_tooth(b, root, float(h[0]), float(h[1]), float(h[2]), float(h[3]))
	var first := true
	for br in BRIDGES:
		_bridge(b, root, float(br[0]), float(br[1]), float(br[2]), float(br[3]), first)
		first = false
	b.commit()
	return root


# ---------------------------------------------------------------------------------------------

## one face colour per direction: fronts and sides stone, everything that looks up or down DEEP
static func _stone(front: Color, side: Color, fog: float = 1.0) -> Dictionary:
	return {"all": front, "front": front, "back": front, "left": side, "right": side, "top": DEEP, "bottom": DEEP, "fog": fog}


## a stepped cornice and two lanterns on a pier head (crest top y, front d, x0..x1)
static func _tooth(b, root: Node3D, crest: float, fd: float, x0: float, x1: float) -> void:
	var ys := crest - HEAD_R
	# the bands: the upper one deeper and longer (it carries the lanterns), lit a step lighter
	# than the pier (the sky light on the step), the lower one in the pier's own tone
	var lit := PIER.lightened(0.16)
	var k := 0
	for c in CORNICE:
		var y_top: float = ys - float(c[0])
		var y_bot: float = ys - float(c[1])
		var out: float = c[2]
		var over: float = 0.42 if k == 0 else 0.2
		var sh := _stone(lit if k == 0 else PIER.lightened(0.06), WALL_X.lightened(0.1))
		b.box(Vector3(x0 - over, y_bot, -(fd - out)), Vector3(x1 + over, y_top, -(fd + 0.3)), sh)
		k += 1
	# the lanterns on the front corners of the upper band
	var out0: float = CORNICE[0][2]
	var dz := -(fd - out0 * 0.5)
	for x in [x0 - 0.42 + LAMP_IN, x1 + 0.42 - LAMP_IN]:
		_lantern(b, root, Vector3(x, ys, dz), fd)


## a lantern on a short post standing on base (world), with its tight halo; on a tooth (fd: the
## pier's front d) its light also falls on the cornice's two band fronts and the pier face under
## them, a short crisp fan ending 3.4 m down, and as a thin warm line along the band's front edge
static func _lantern(b, root: Node3D, base: Vector3, fd: float) -> void:
	var post := {"all": DEEP, "front": WALL, "back": WALL, "left": WALL_X, "right": WALL_X, "top": DEEP, "bottom": DEEP}
	b.box(base + Vector3(-POST_W * 0.5, 0.0, -POST_W * 0.5), base + Vector3(POST_W * 0.5, POST_H, POST_W * 0.5), post)
	var lw := LANTERN.x * 0.5
	var y0 := base.y + POST_H
	var y1 := y0 + LANTERN.y
	# the glass: hot, barely hazed (a light source); a dark cap over it
	var glass := {"all": HOT, "top": DEEP, "bottom": AMBER, "fog": 0.35, "light": 0.0}
	b.box(Vector3(base.x - lw, y0, base.z - lw), Vector3(base.x + lw, y1, base.z + lw), glass)
	b.box(Vector3(base.x - lw - 0.07, y1, base.z - lw - 0.07), Vector3(base.x + lw + 0.07, y1 + 0.12, base.z + lw + 0.07), post)
	Paint.lamp_halo(root, "LampHalo", Vector3(base.x, (y0 + y1) * 0.5, base.z), 1.5)
	if fd <= 0.0:
		return
	# the fan: [top below the lantern's foot, bottom, d of the face it lies on]
	var ys := base.y
	var rows := [[0.0, float(CORNICE[0][1]), fd - float(CORNICE[0][2])],
		[float(CORNICE[1][0]), float(CORNICE[1][1]), fd - float(CORNICE[1][2])],
		[float(CORNICE[1][1]), 3.4, fd]]
	for r in rows:
		var u0: float = float(r[0]) / 3.4
		var u1: float = float(r[1]) / 3.4
		var zf: float = -(float(r[2]) - 0.04)
		var w0: float = lerpf(0.35, 1.25, u0)
		var w1: float = lerpf(0.35, 1.25, u1)
		var c0 := AMBER
		c0.a = 0.42 * (1.0 - u0)
		var c1 := AMBER
		c1.a = 0.42 * (1.0 - u1)
		b.glow_poly(PackedVector3Array([Vector3(base.x - w0, ys - float(r[0]), zf), Vector3(base.x + w0, ys - float(r[0]), zf),
			Vector3(base.x + w1, ys - float(r[1]), zf), Vector3(base.x - w1, ys - float(r[1]), zf)]), [c0, c0, c1, c1], 1.0, 1.0)
	# a thin warm line on the band's top along its front edge, either side of the post
	var front_d: float = fd - float(CORNICE[0][2])
	var l0 := AMBER
	l0.a = 0.5
	var l1 := AMBER
	l1.a = 0.0
	var zt := -(front_d + 0.02)
	var yt := ys + 0.03
	b.glow_poly(PackedVector3Array([Vector3(base.x - 1.6, yt, zt), Vector3(base.x, yt, zt), Vector3(base.x, yt, zt - 0.18), Vector3(base.x - 1.6, yt, zt - 0.18)]), [l1, l0, l0, l1], 1.0, 1.0)
	b.glow_poly(PackedVector3Array([Vector3(base.x, yt, zt), Vector3(base.x + 1.6, yt, zt), Vector3(base.x + 1.6, yt, zt - 0.18), Vector3(base.x, yt, zt - 0.18)]), [l0, l1, l1, l0], 1.0, 1.0)


## a slim bridge across the main canyon: deck, girder, two parapets, a collider; the first one
## gets the lit doorway and the lantern
static func _bridge(b, root: Node3D, y: float, x0: float, x1: float, d_s: float, warm: bool) -> void:
	var zn := -BR_D_N
	var zs := -d_s
	# a little less hazed than the city round them: each bridge stays a darker band than what lies
	# below it (the painting's near layers are the dark ones)
	var deck := _stone(WALL, WALL_X, BR_FOG)
	b.box(Vector3(x0, y - DECK_T, zn), Vector3(x1, y, zs), deck)
	var xc := (x0 + x1) * 0.5
	b.box(Vector3(xc - KEEL.x * 0.5, y - DECK_T - KEEL.y, zn), Vector3(xc + KEEL.x * 0.5, y - DECK_T, zs), _stone(DEEP.lightened(0.04), WALL, BR_FOG))
	var par := _stone(WALL, PIER, BR_FOG)
	b.box(Vector3(x0, y, zn), Vector3(x0 + PARAPET.x, y + PARAPET.y, zs), par)
	b.box(Vector3(x1 - PARAPET.x, y, zn), Vector3(x1, y + PARAPET.y, zs), par)
	var body: StaticBody3D = b.solid_between(Vector3(x0, y - DECK_T - KEEL.y, zn), Vector3(x1, y + PARAPET.y, zs))
	body.name = "BridgeSolid"
	body.collision_layer = LAYER_WALK | LAYER_FLIGHT
	body.collision_mask = 0
	if not warm:
		return
	# THE WARM PLACE: a doorway in the pier front (a stone frame standing 0.35 m proud, the opening
	# lit from inside), its light thrown out onto the deck as a crisp fan, and a lantern on a post at
	# the deck's north-east corner
	var dx0: float = xc - float(DOOR[0])
	var dx1: float = xc + float(DOOR[0])
	var dh: float = DOOR[1]
	var zf := -45.9
	var frame := _stone(PIER.lightened(0.1), WALL_X.lightened(0.08))
	b.box(Vector3(dx0 - 0.45, y, zf - 0.05), Vector3(dx0, y + dh + 0.5, zf + 0.35), frame)
	b.box(Vector3(dx1, y, zf - 0.05), Vector3(dx1 + 0.45, y + dh + 0.5, zf + 0.35), frame)
	b.box(Vector3(dx0 - 0.45, y + dh, zf - 0.05), Vector3(dx1 + 0.45, y + dh + 0.5, zf + 0.35), frame)
	b.quad(Vector3(dx0, y, zf + 0.06), Vector3(dx1, y, zf + 0.06), Vector3(dx1, y + dh, zf + 0.06), Vector3(dx0, y + dh, zf + 0.06),
		{"all": AMBER, "fog": 0.4, "light": 0.0}, Vector3(0, 0, 1))
	# the fan on the deck: as wide as the door at the sill, wider and fading toward the south
	var f0 := AMBER
	f0.a = 0.5
	var f1 := AMBER
	f1.a = 0.0
	var yd := y + 0.03
	var zfan := zf + DOOR_FAN
	b.glow_poly(PackedVector3Array([Vector3(dx0, yd, zf + 0.1), Vector3(dx1, yd, zf + 0.1),
		Vector3(minf(dx1 + 1.0, x1 - PARAPET.x), yd, zfan), Vector3(maxf(dx0 - 1.0, x0 + PARAPET.x), yd, zfan)]), [f0, f0, f1, f1], 1.0, 1.0)
	# the lantern on the east parapet, 2 m out from the pier
	_lantern(b, root, Vector3(x1 - PARAPET.x * 0.5, y + PARAPET.y, zf + 2.0), 0.0)
	# the kiosk: dark stone walls, a lit band window on each long side, a lit skylight in a dark rim
	var kx0: float = xc - float(KIOSK[0])
	var kx1: float = xc + float(KIOSK[0])
	var kzn: float = -float(KIOSK[1])
	var kzs: float = -float(KIOSK[2])
	var kh: float = KIOSK[3]
	b.box(Vector3(kx0, y, kzn), Vector3(kx1, y + kh, kzs), _stone(WALL, WALL_X))
	var rim := 0.35
	b.box(Vector3(kx0 - 0.15, y + kh, kzn - 0.15), Vector3(kx1 + 0.15, y + kh + 0.3, kzs + 0.15), {"all": DEEP, "front": WALL, "back": WALL, "left": WALL_X, "right": WALL_X})
	var yr := y + kh + 0.31
	var glass := {"all": AMBER.lerp(HOT, 0.35), "fog": 0.3, "light": 0.0}
	var zm := (kzn + kzs) * 0.5
	b.quad(Vector3(kx0 + rim, yr, kzn + rim), Vector3(kx1 - rim, yr, kzn + rim), Vector3(kx1 - rim, yr, zm - 0.12), Vector3(kx0 + rim, yr, zm - 0.12), glass, Vector3.UP)
	b.quad(Vector3(kx0 + rim, yr, zm + 0.12), Vector3(kx1 - rim, yr, zm + 0.12), Vector3(kx1 - rim, yr, kzs - rim), Vector3(kx0 + rim, yr, kzs - rim), glass, Vector3.UP)
	var band := {"all": AMBER, "fog": 0.45, "light": 0.0}
	for sx in [-1.0, 1.0]:
		var xw: float = (kx1 + 0.03) if sx > 0.0 else (kx0 - 0.03)
		b.quad(Vector3(xw, y + 1.1, kzn + 0.6), Vector3(xw, y + 1.1, kzs - 0.6), Vector3(xw, y + 1.75, kzs - 0.6), Vector3(xw, y + 1.75, kzn + 0.6), band, Vector3(sx, 0.0, 0.0))
	var ks: StaticBody3D = b.solid_between(Vector3(kx0 - 0.15, y, kzn - 0.15), Vector3(kx1 + 0.15, y + kh + 0.3, kzs + 0.15))
	ks.name = "KioskSolid"
	ks.collision_layer = LAYER_WALK | LAYER_FLIGHT
	ks.collision_mask = 0
