extends Node3D
## Walking counterpart of the seated driver. Both use the same full-size detective rig.
## The vehicle owns when this walker is shown; the normal player owns gait and collisions.

const WalkingRig = preload("res://scripts/actors/npc_rig.gd")
const Sim = preload("res://scripts/sim.gd")


class JettyWalker extends "res://scripts/actors/player.gd":

	func _input_vector() -> Vector2:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or get_tree().paused:
			return Vector2.ZERO
		return super._input_vector()


	func _running() -> bool:
		return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused and super._running()


	func reset_motion() -> void:
		velocity = Vector3.ZERO
		_vel_v = Vector3.ZERO
		_yaw_v = 0.0
		_prev_hv = Vector3.ZERO
		_lean = 0.0
		_bank = 0.0
		_hem = Vector2.ZERO
		_hem_v = Vector2.ZERO
		_arms = 0.0
		phase = 0.25
		gait = 0.0
		_apply_pose(0.0)


var walker: JettyWalker
var active := false


func setup(world, fog_weight := 0.0) -> void:
	walker = JettyWalker.new()
	walker.name = "Walker"
	walker.add_to_group("player")
	add_child(walker)
	var rig := WalkingRig.new()
	rig.name = "Rig"
	rig.setup_detective(world, {
		"coat": "#16191c", "hat": "#18140f", "skin": WalkingRig.DETECTIVE_SKIN, "hand": "#4b4140",
		"hair": "#16120e", "sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"fog": fog_weight, "rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0,
		"key": Vector3(-0.4, 0.8, 0.4),
		"stride": 0.92, "arm_swing": 9.0, "toe_off": 20.0,
	})
	walker.stride_world = 0.92
	walker.setup_player(rig, {"pos": Vector3.ZERO, "yaw": 0.0, "phase": 0.25}, "")
	hide_pilot()


func show_at(world_position: Vector3, yaw: float) -> void:
	if walker == null:
		return
	active = true
	visible = true
	walker.visible = true
	walker.global_position = world_position
	walker.yaw = yaw
	# Player's fall fallback is expressed in its parent frame.
	walker.concept_pose = {"pos": walker.position, "yaw": yaw, "phase": 0.25}
	walker.reset_motion()
	walker.collision_layer = 2
	walker.collision_mask = 5  # World (1) and the parked vehicle (4).
	walker._active = not Sim.shot_mode
	walker.set_physics_process(true)


func hide_pilot() -> void:
	active = false
	visible = false
	if walker == null:
		return
	walker._active = false
	walker.set_physics_process(false)
	walker.collision_layer = 0
	walker.collision_mask = 0
	walker.visible = false
	walker.reset_motion()


func get_focus() -> Vector3:
	if walker == null:
		return global_position
	return walker.global_position + Vector3.UP * 1.05
