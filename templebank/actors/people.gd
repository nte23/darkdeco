extends Node3D
## The existing coat-and-hat rig, with warm rims from the bank's doors.
const Plan = preload("res://templebank/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const LOOK := {"coat":"#1b2125","hat":"#121416","skin":"#4a382c","hand":"#4a382c","hair":"#0e0c0b",
	"trousers":"#15191c","shoes":"#0c0b0a","hat_on":true,"detail":1}
func setup(world,opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var i := 0
	for feet: Vector3 in Plan.figures():
		var rig: Node3D = PersonRig.new()
		rig.setup(world,PersonRig.detective_look(LOOK.duplicate()))
		rig.position = feet
		rig.rotation.y = [0.2,0.9,-1.7,-1.1,0.7,-0.5][i%6]
		add_child(rig)
		var shared = PersonRig.person_material(world)
		var mat: ShaderMaterial = shared.duplicate()
		var wall_normal := Vector3.BACK
		if feet.y<Plan.street_y():
			wall_normal = Vector3.RIGHT*signf(feet.x) if absf(feet.x)/Plan.BASE_HALF_X>absf(feet.z)/Plan.BASE_HALF_Z else Vector3.BACK*signf(feet.z)
		var tangent := Vector3(wall_normal.z,0,-wall_normal.x)
		var light_dir := (-wall_normal+Vector3.UP*0.3-tangent*0.2).normalized()
		mat.set_shader_parameter("key_dir",light_dir)
		mat.set_shader_parameter("key_edge",0.25)
		mat.set_shader_parameter("lit_mul",Vector3(2.3,1.7,1.15))
		mat.set_shader_parameter("lit_add",Vector3(0.26,0.14,0.04))
		mat.set_shader_parameter("shadow_mul",Vector3(0.8,0.82,0.86))
		for child in rig.find_children("*","MeshInstance3D",true,false):
			if child.material_override == shared:
				child.material_override = mat
		i += 1
	print("[templebank] %d figures" % i)
