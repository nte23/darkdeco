extends RefCounted
## CAST POSES (owner: cast). New poses for the game's one figure rig
## (scripts/actors/person_rig.gd, not edited), as static functions on a rig: base pose from the
## rig's own pose_walk / pose_sit (or casino/actors/players.gd sit), then joint overrides.
## Everything is a pure function of its arguments: no state on the rig beyond the joints.
##
## Rig frame: feet at the origin, +Y up, the figure faces +Z, his right is -X. Arms: index 0 =
## right, 1 = left. Angles in radians unless a name says _deg.
##
## Helpers:
##   snap(rig) / mix(rig, a, b, w)       joint snapshots and their blend (legs through _set_leg)
##   hem_hang / hem_seat / hem_crouch / hem_mix    coat hems for rig._update_skirt
##   reach_w(rig, i, target, out, w)     players.gd reach, blended in by w
##   point_at(rig, i, target, w)         a straight arm toward a point (rig frame)
##   look_at(rig, target, w, max_yaw)    the head toward a point (rig frame), clamped
## Poses:
##   stand, run, crouch, dive_body, tuck, plant

const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Players = preload("res://casino/actors/players.gd")


# =====================================================================================
# snapshots
# =====================================================================================

static func snap(rig) -> Dictionary:
	var legs: Array = []
	var sh: Array = []
	var el: Array = []
	var hz: Array = []
	for i in 2:
		var th: float = -(rig.hips[i] as Node3D).rotation.x
		var kn: float = (rig.knees[i] as Node3D).rotation.x
		var ft: float = (rig.ankles[i] as Node3D).rotation.x - th + kn
		legs.append(Vector3(th, kn, ft))
		sh.append((rig.shoulders[i] as Node3D).basis.orthonormalized().get_rotation_quaternion())
		el.append((rig.elbows[i] as Node3D).rotation)
		hz.append((rig.hips[i] as Node3D).position.z)
	return {"pp": rig.pelvis.position, "pr": rig.pelvis.rotation, "tr": rig.torso.rotation,
		"nr": rig.neck.rotation, "legs": legs, "sh": sh, "el": el, "hz": hz}


## write a .. b at w into the rig (the skirt is the caller's: call a hem after this)
static func mix(rig, a: Dictionary, b: Dictionary, w: float) -> void:
	rig.pelvis.position = (a["pp"] as Vector3).lerp(b["pp"], w)
	rig.pelvis.rotation = (a["pr"] as Vector3).lerp(b["pr"], w)
	rig.torso.rotation = (a["tr"] as Vector3).lerp(b["tr"], w)
	rig.neck.rotation = (a["nr"] as Vector3).lerp(b["nr"], w)
	for i in 2:
		var qa: Quaternion = a["sh"][i]
		var qb: Quaternion = b["sh"][i]
		(rig.shoulders[i] as Node3D).basis = Basis(qa.slerp(qb, w))
		(rig.elbows[i] as Node3D).rotation = (a["el"][i] as Vector3).lerp(b["el"][i], w)
		var hzv: float = lerpf(float(a["hz"][i]), float(b["hz"][i]), w)
		(rig.hips[i] as Node3D).position.z = hzv
		rig._hip_z[i] = hzv
		var l: Vector3 = (a["legs"][i] as Vector3).lerp(b["legs"][i], w)
		rig._set_leg(i, l.x, l.y, l.z)


# =====================================================================================
# coat hems (pelvis local, PersonRig.SKIRT_N points)
# =====================================================================================

## hanging straight, the walker at rest
static func hem_hang(cfg: Dictionary) -> PackedVector3Array:
	var hem := PackedVector3Array()
	var n: int = PersonRig.SKIRT_N
	for i in n:
		var a: float = TAU * float(i) / float(n)
		var c: float = cos(a)
		hem.append(Vector3(float(cfg.get("hem_side", 0.245)) * sin(a), PersonRig.HEM_Y,
			(float(cfg.get("hem_front", 0.19)) if c >= 0.0 else float(cfg.get("hem_back", 0.22))) * c - 0.01))
	return hem


## laid over a seat (casino/actors/players.gd seat_hem)
static func hem_seat(cfg: Dictionary) -> PackedVector3Array:
	return Players.seat_hem(cfg)


## crouched: over the thighs in front, the back just clear of the floor (pelvis height py)
static func hem_crouch(py: float) -> PackedVector3Array:
	var hem := PackedVector3Array()
	var n: int = PersonRig.SKIRT_N
	var low: float = maxf(PersonRig.HEM_Y, -(py - 0.07))
	for i in n:
		var a: float = TAU * float(i) / float(n)
		var c: float = cos(a)
		var y: float = lerpf(low, -0.06, smoothstep(-0.2, 1.0, c))
		hem.append(Vector3(0.27 * sin(a), y, (0.46 if c >= 0.0 else 0.26) * c))
	return hem


static func hem_mix(a: PackedVector3Array, b: PackedVector3Array, w: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in a.size():
		out.append(a[i].lerp(b[i], w))
	return out


# =====================================================================================
# arms and head
# =====================================================================================

## players.gd reach (palm on a point in the rig's frame), blended in from the arm's current pose
static func reach_w(rig, i: int, target: Vector3, elbow_out: float, w: float) -> void:
	if w <= 0.0:
		return
	var sh: Node3D = rig.shoulders[i]
	var el: Node3D = rig.elbows[i]
	var q0: Quaternion = sh.basis.orthonormalized().get_rotation_quaternion()
	var e0: Vector3 = el.rotation
	Players.reach(rig, i, target, elbow_out)
	if w >= 1.0:
		return
	var q1: Quaternion = sh.basis.orthonormalized().get_rotation_quaternion()
	sh.basis = Basis(q0.slerp(q1, w))
	el.rotation = e0.lerp(el.rotation, w)


## a nearly straight arm toward `target` (rig frame), blended in by w
static func point_at(rig, i: int, target: Vector3, w: float, elbow: float = 0.08) -> void:
	if w <= 0.0:
		return
	var frame: Transform3D = rig.pelvis.transform * rig.torso.transform
	var sh: Node3D = rig.shoulders[i]
	var d: Vector3 = frame.affine_inverse() * target - sh.position
	if d.length() < 0.05:
		return
	var q0: Quaternion = sh.basis.orthonormalized().get_rotation_quaternion()
	var q1 := Quaternion(Vector3.DOWN, d.normalized())
	sh.basis = Basis(q0.slerp(q1, w))
	var el: Node3D = rig.elbows[i]
	el.rotation = el.rotation.lerp(Vector3(-elbow, 0.0, 0.0), w)


## where the neck joint is, in the rig's frame
static func neck_xf(rig) -> Transform3D:
	return rig.pelvis.transform * rig.torso.transform * rig.neck.transform


## the head toward `target` (rig frame), yaw clamped to max_yaw; what the neck cannot turn,
## the torso takes up to `twist` of. w blends it in.
static func look_at(rig, target: Vector3, w: float, max_yaw: float = deg_to_rad(75.0), twist: float = 0.0) -> void:
	if w <= 0.0:
		return
	var tf: Transform3D = rig.pelvis.transform * rig.torso.transform
	var np: Vector3 = tf * rig.neck.position
	var d: Vector3 = tf.basis.inverse() * (target - np)
	var yaw: float = atan2(d.x, d.z)
	var pitch: float = -atan2(d.y, Vector2(d.x, d.z).length())
	if twist > 0.0:
		var tw: float = clampf(yaw * 0.35, -twist, twist)
		rig.torso.rotation.y += tw * w
		yaw -= tw
	yaw = clampf(yaw, -max_yaw, max_yaw)
	pitch = clampf(pitch, deg_to_rad(-40.0), deg_to_rad(45.0))
	var cur: Vector3 = rig.neck.rotation
	rig.neck.rotation = Vector3(lerpf(cur.x, pitch, w), lerpf(cur.y, yaw, w), cur.z * (1.0 - w))


# =====================================================================================
# body poses
# =====================================================================================

## standing at rest (the rig's own pose_walk at amount 0)
static func stand(rig, breath: float = 0.0) -> void:
	rig.pose_walk(0.25, 0.0, 0.0, {"breath": breath})


## walking (amount 1) .. running (1.3); with cfg.mocap the CMU clips
static func run(rig, phase: float, amount: float, lean_deg: float = 0.0) -> void:
	rig.pose_walk(phase, amount, 1.0, {"lean": lean_deg})


## a crouch: pelvis down to py (m above the feet), the feet a little apart in depth, the body
## bowed forward by lean; hands on the hat by `cover` (0..1), else forearms toward the knees.
static func crouch(rig, py: float, lean_deg: float, cover: float, head_up_deg: float = 10.0) -> void:
	rig.pelvis.position = Vector3(0.0, py, 0.0)
	rig.pelvis.rotation = Vector3.ZERO
	var feet := [0.20, -0.02]
	for i in 2:
		(rig.hips[i] as Node3D).position.z = 0.0
		rig._hip_z[i] = 0.0
		var ik: Vector2 = PersonRig.leg_ik(PersonRig.ANKLE_H - py, float(feet[i]))
		rig._set_leg(i, ik.x, ik.y, 0.0)
	var lean: float = deg_to_rad(lean_deg)
	rig.torso.rotation = Vector3(lean, 0.0, 0.0)
	rig.neck.rotation = Vector3(-lean * 0.75 - deg_to_rad(head_up_deg) * (1.0 - cover) + deg_to_rad(25.0) * cover, 0.0, 0.0)
	for i in 2:
		rig._set_arm(i, lean + deg_to_rad(55.0), deg_to_rad(70.0), deg_to_rad(12.0))
	if cover > 0.0:
		var nx: Transform3D = neck_xf(rig)
		for i in 2:
			var side: float = -1.0 if i == 0 else 1.0
			reach_w(rig, i, nx * Vector3(0.07 * side, 0.2, 0.06), 70.0, cover)
	rig._update_skirt(hem_crouch(py))


## the body of a dive (the caller pitches the whole rig about the pelvis): arms flung forward
## and up, one leg trailing; land (0..1) brings the forearms down onto the floor
static func dive_body(rig, land: float) -> void:
	rig.pose_walk(0.25, 0.0, 0.0)
	rig.pelvis.rotation = Vector3.ZERO
	rig.torso.rotation = Vector3(deg_to_rad(8.0), 0.0, 0.0)
	rig.neck.rotation = Vector3(deg_to_rad(-55.0), 0.0, 0.0)
	for i in 2:
		var sw: float = lerpf(deg_to_rad(165.0), deg_to_rad(120.0), land)
		var el: float = lerpf(deg_to_rad(18.0), deg_to_rad(75.0), land)
		rig._set_arm(i, sw + (0.12 if i == 0 else -0.05), el, deg_to_rad(16.0))
	(rig.hips[0] as Node3D).position.z = 0.0
	(rig.hips[1] as Node3D).position.z = 0.0
	rig._hip_z[0] = 0.0
	rig._hip_z[1] = 0.0
	rig._set_leg(0, deg_to_rad(-12.0), deg_to_rad(lerpf(35.0, 15.0, land)), deg_to_rad(40.0))
	rig._set_leg(1, deg_to_rad(lerpf(28.0, 8.0, land)), deg_to_rad(lerpf(55.0, 20.0, land)), deg_to_rad(30.0))
	rig._skirt_walk(0.0, 0.0)


## the tuck of a vault: hips up at standing height, both knees drawn up
static func tuck(rig) -> void:
	rig.pose_walk(0.25, 0.0, 0.0)
	rig.pelvis.position = Vector3(0.0, PersonRig.HIP_Y, 0.0)
	rig.pelvis.rotation = Vector3(0.0, 0.0, deg_to_rad(-8.0))
	for i in 2:
		(rig.hips[i] as Node3D).position.z = 0.0
		rig._hip_z[i] = 0.0
		rig._set_leg(i, deg_to_rad(95.0 if i == 1 else 82.0), deg_to_rad(118.0 if i == 1 else 105.0), deg_to_rad(10.0))
	## the body bowed over the planted hands (the weight on the arms), the head up
	rig.torso.rotation = Vector3(deg_to_rad(32.0), 0.0, deg_to_rad(6.0))
	rig.neck.rotation = Vector3(deg_to_rad(-14.0), 0.0, 0.0)


## the plant before a vault: knees bent, the body bowed over the hands
static func plant(rig) -> void:
	rig.pose_walk(0.25, 0.0, 0.0)
	var py: float = PersonRig.HIP_Y - 0.16
	rig.pelvis.position = Vector3(0.0, py, 0.0)
	var feet := [0.06, -0.12]
	for i in 2:
		(rig.hips[i] as Node3D).position.z = 0.0
		rig._hip_z[i] = 0.0
		var ik: Vector2 = PersonRig.leg_ik(PersonRig.ANKLE_H - py, float(feet[i]))
		rig._set_leg(i, ik.x, ik.y, deg_to_rad(10.0) if i == 1 else 0.0)
	rig.torso.rotation = Vector3(deg_to_rad(30.0), 0.0, 0.0)
	rig.neck.rotation = Vector3(deg_to_rad(-12.0), 0.0, 0.0)


## the rig's transform for a whole-body pitch about the pelvis (dives, falls): root = the
## ground point the figure stands over, yaw its facing, pitch forward (radians)
static func body_xf(root: Vector3, yaw: float, pitch: float, scl: float = 1.0) -> Transform3D:
	var pel := Vector3(0.0, PersonRig.HIP_Y * scl, 0.0)
	var b := Basis(Vector3.UP, yaw)
	var t := Transform3D(b, root) * Transform3D(Basis.IDENTITY, pel) * Transform3D(Basis(Vector3.RIGHT, pitch), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pel)
	return t.scaled_local(Vector3.ONE * scl)
