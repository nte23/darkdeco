extends RefCounted
## CASINO design study in scene "blank", at the open world's actual metre scale.
## DESIGN: a single broad-shouldered shaft, tapering into a vaulted lantern crown.
## Signatures: long uninterrupted piers, a nested guest arch, a fluted service-door
## surround on the east side, and a stone sunburst below the amber lantern.
## Guest threshold at L7; service threshold at L2. Both are facade studies:
## no balconies, exterior walkways, routes, railings or dock platforms in this pass.
## Light: the two entrances, the lantern, and a few grouped narrow window strips.
## Parts: foot ground..L1, body L1..L8, crown L8..mast; front owns the door surrounds.
## Front = south (+world z), x = east, d = north (-world z). A 120 m city lot.
## Heights follow OpenPlan; defaults: ground -450, guest 480, crown 568, mast 750 m.
const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0
const HALF_FOOT := 58.0
const HALF_A := 52.0
const HALF_C := 36.0
const HALF_TOP := 26.0
const FOOT_DEPTH := 54.0
const GUEST_HALF := 36.0
const GUEST_DEPTH := 32.0
const GUEST_LAYER := 6
const SERVICE_LAYER := 1
const TOP_LAYER := 7
const ARCH_W := 44.0
const ARCH_H := 72.0
const SERVICE_FACE := HALF_A

const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const GLASS := Color("#131f27")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const EDGE := Color("#6f8b93")

static func ground_y() -> float:
	return OpenPlan.ground_y()

static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)

static func body_y0() -> float:
	return layer_y(0)

static func guest_y() -> float:
	return layer_y(GUEST_LAYER)

static func service_y() -> float:
	return layer_y(SERVICE_LAYER)

static func top_y0() -> float:
	return layer_y(TOP_LAYER)

static func fan_y() -> float:
	return top_y0() + 94.0

static func lantern_y() -> float:
	return fan_y() + 42.0

static func mast_y() -> float:
	return top_y0() + 182.0

## [bottom, top, half width, half depth]. Broad ribs visually join the setbacks.
static func body_tiers() -> Array:
	return [[body_y0(), layer_y(3), HALF_A, 48.0],
		[layer_y(3), layer_y(5), 43.0, 39.0],
		[layer_y(5), top_y0(), GUEST_HALF, GUEST_DEPTH]]

static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [top_y0(), 0.7], [mast_y(), 0.9]]

static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)

static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
