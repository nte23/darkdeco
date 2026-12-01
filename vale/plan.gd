extends RefCounted
## A private collection below, a winter garden and supper club above, the owner's
## lantern suite at the summit. Dimensions in city metres. South faces world +Z.
const City = preload("res://openworld/plan.gd")
const FACES := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
const UPPER_DEPTH := 21.0
const BALLROOM_DEPTH := 30.0

static func ground() -> float:
	return City.ground_y()

static func vault() -> float:
	return lerpf(ground(), City.layer_y(0), 0.18)

static func gallery() -> float:
	return lerpf(ground(), City.layer_y(0), 0.58)

static func lobby() -> float:
	return City.layer_y(0)

static func library_floor() -> float:
	return City.layer_y(2)

static func loggia() -> float:
	return City.layer_y(4)

static func ballroom() -> float:
	return City.layer_y(6)

static func garden() -> float:
	return City.layer_y(7)

static func penthouse() -> float:
	return garden() + 41.0

static func summit() -> float:
	return penthouse() + 78.0

## South terraces end flush with the doors. The first and last point are against
## the back wall. The intervening edges are precisely the exposed perimeter.
static func terrace_edge(upper: bool) -> PackedVector3Array:
	var surface := garden() if upper else ballroom()
	var face := UPPER_DEPTH if upper else BALLROOM_DEPTH
	var half_width := 19.0 if upper else 28.0
	var depth := 8.0 if upper else 10.0
	var path := PackedVector3Array()
	for q in [Vector2(-half_width, 0), Vector2(-half_width, depth - 3),
			Vector2(-half_width + 3, depth), Vector2(half_width - 3, depth),
			Vector2(half_width, depth - 3), Vector2(half_width, 0)]:
		path.append(Vector3(q.x, surface, face + q.y))
	return path
