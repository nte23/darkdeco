extends "res://speeder/actors/roadster.gd"
## A different body around the exact same controller, controls, cockpit and detective.
const Session = preload("res://speeder/variants/session.gd")
var variant_index := 0


func setup(world, opts: Dictionary) -> void:
	var local_opts := Session.options(opts)
	variant_index = Session.selected
	super.setup(world, local_opts)
	if is_instance_valid(assembly) and variant_index != 2:
		var envelope := model_envelope()
		if is_instance_valid(hull_shape):
			var cylinder := hull_shape.shape as CylinderShape3D
			cylinder.height = envelope.x
			cylinder.radius = envelope.y
		if is_instance_valid(_shadow_node):
			_shadow_node.scale.x *= envelope.x / 6.7


func _build_model(world, geometry: Node3D) -> void:
	if variant_index == 2:
		super._build_model(world, geometry)
		return
	var body_script = load("res://speeder/variants/%s.gd" % Session.IDS[variant_index])
	rear_lights = body_script.build(world, geometry)
	driver = Driver.build(world, assembly, geometry, 0.0)


## Fit a roll-safe cylinder to actual scaled vertices, keeping the proven pivot.
func model_envelope() -> Vector2:
	var half_length := 0.0
	var radius := 0.0
	for child in assembly.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var relative := assembly.global_transform.affine_inverse() * mesh_node.global_transform
		for surface in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface)
			for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				var p := relative * vertex - BODY_PIVOT
				half_length = maxf(half_length, absf(p.x))
				radius = maxf(radius, Vector2(p.y, p.z).length())
	return Vector2((half_length + 0.06) * 2.0, radius + 0.06)
