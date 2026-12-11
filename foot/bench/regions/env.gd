extends RefCounted
## Environment of scene "footbench": the OPEN WORLD's sky and fog, not the design scenes' fog-free
## look. It takes tower/haze.gd's city-haze path (the one --tw-fog=1 previews): the fog globals from
## openworld/look_params.gd FOG and openworld/gen/haze.gd (banks, the haze below the viewer, depth
## flats, the open world's sky), and the open world's ground plane (gen/city_gen.gd: Kit.GROUND at
## ground_y()). The scene's LOOK is openworld/look_params.gd, so the builders pre-compensate against
## the same fog. --inside-check paints back faces magenta (tower/regions/env.gd).

const OpenPlan = preload("res://openworld/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const TowerHaze = preload("res://tower/haze.gd")
const TowerEnv = preload("res://tower/regions/env.gd")

const GROUND_HALF := 15000.0


func build(b) -> void:
	OpenPlan.init_once()
	var gy := OpenPlan.ground_y()
	b.fog = 1.0
	var h := GROUND_HALF
	b.quad(Vector3(-h, gy, h), Vector3(h, gy, h), Vector3(h, gy, -h), Vector3(-h, gy, -h), Kit.GROUND, Vector3.UP)
	var opts := TowerEnv.parse_args()
	TowerHaze.fog_on = true
	TowerHaze.apply(b.root, opts)
	if opts.has("inside-check") and b.root.is_inside_tree():
		var world: Node = b.root.get_parent()
		b.root.get_tree().process_frame.connect(func(): TowerEnv._inside_check(world), CONNECT_ONE_SHOT)
