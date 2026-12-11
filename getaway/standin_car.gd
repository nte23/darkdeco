extends RefCounted
## PLACEHOLDER by spine: the car owner's hero car (getaway/car/*) replaces it.
## The stand-in car: the open world's limousine (plaza/car.gd, in final colours) drawn in the
## speeder's MODEL SPACE (origin on the car's floor line under its middle, nose at -X, +Y up),
## so it can hang under the director's car mount (d.car_mount) like the hero car will, and be
## placed as a --gw-prop. Prop contract: build(world, parent, look) -> Node3D.
## look: "hall" | "city" | "studio" (unused: the car's colours are final; the city's fog
## takes it like every other surface, the hall and the studio have none).

const Car = preload("res://plaza/car.gd")

## the side the car catches light from, in model space: from behind and above (+X is the tail),
## so the flanks stay the dark body tone (a flank facing KEY turns the limousine's light grey)
const KEY := Vector3(1.0, 0.35, 0.0)


static func build(world, parent: Node3D, _look: String = "") -> Node3D:
	var node := Node3D.new()
	node.name = "StandinCar"
	parent.add_child(node)
	var b = world.new_builder(node, "standin_car")
	b.fog = 1.0
	b.light = 0.0
	b.view_origin = Vector3(-20.0, 4.0, 12.0)
	Car.build(b, Vector3.ZERO, -PI * 0.5, 0, 1.0, KEY, 0.25, true)
	b.commit()
	return node
