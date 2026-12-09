extends RefCounted
## Camera math of the getaway (getaway/DESIGN.md section 5). A POSE is a Dictionary:
##   {space: "hall"|"world"|"win"|"car", origin: Vector3, basis: Basis, f: float, pp: Vector2}
## origin / basis place the camera in its space (basis: -Z looks forward, +Y up, any roll in it);
## f = focal length in frame px, pp = principal point (the frame px the optical axis goes
## through), both in the 1672 x 941 frame (W, H). A pose with f and pp is an off-axis pinhole:
## Cam.apply() turns it into a FRUSTUM camera exactly as casino/camera_rail.gd apply_pose() and
## scripts/look.gd make_camera() do, so every lens of the game is one of these.
## Spaces: "hall" = hall-local (the casino's coordinates), "world", "win" = the window frame of
## the set on screen (origin on the glass, at the middle of the window's foot line, +Y up, -Z
## the way the car goes OUT), "car" = the car's pivot frame (-Z nose, +Y up), "carh" = the
## car's pivot with its heading only (heading_xf: +Y world up). Cam.to_world()
## resolves them (the director does it with the frame context).
##
## Constructors, each matching an existing tool's format exactly:
##   Cam.hall(x, y, z, yaw, pitch, f, ppu, ppv, roll = 0)   casino --pose (yaw RIGHT, pitch DOWN, deg)
##   Cam.hall_arr([x, y, z, yaw, pitch, f, ppu, ppv(, roll)])  the same from an array
##   Cam.style(x, y, z, yaw, pitch = 0)    open world --pose (style lens: F 1000, pp (530, 440);
##                                          pitch DOWN in deg becomes a vertical lens shift,
##                                          verticals stay vertical; shift capped at 1.3 frames)
##   Cam.free_cam(x, y, z, yaw, pitch, vfov = 55, roll = 0)   main.gd --cam (yaw 0 = north, +90 = west,
##                                          pitch UP, deg; a centred perspective lens)
##   Cam.look(from, at, f = 1000, at_px = centre, pitch = 0, space = "world", roll = 0)
##                                          yaw toward `at`, the given pitch DOWN (0 = verticals
##                                          stay vertical), pp solved so `at` lands on at_px
##   Cam.mix(a, b, u)     origin lerp, basis slerp, f in log space, pp lerp (same space; if the
##                        spaces differ it returns a for u < 0.5, else b)
##   Cam.shake(pose, t, amp)   a deterministic wobble (sum of sines of t, no random state);
##                        amp in degrees of rotation, plus amp * 0.02 m of translation
##   Cam.chase(car_xf)    the speeder's chase pose for a car pivot frame (world): EXACTLY what
##                        speeder/camera.gd shows after the hand-over (see the function)
##   Cam.from_camera(camera)   the pose a Camera3D shows now; Cam.diff(a, b) -> {pos, ang, lens}
##   Cam.apply(camera, pose)   set a Camera3D from a WORLD pose (FRUSTUM projection)
##   Cam.to_world(pose, hall_xf, win_xf, car_xf)   resolve the space
##   Cam.project(pose, p) -> Vector2   frame px of point p (same space as the pose), INF if behind
##   Cam.parse(spec)      the --gw-cam string ("hall:...", "win:...", "car:...", "carh:..." (all eight
##                        numbers as hall:, in their space), "style:...", "free:...") -> pose or {}

const W := 1672.0
const H := 941.0
const STYLE_F := 1000.0          ## scripts/builder.gd F, U0, V0 (the game's style lens)
const STYLE_U0 := 530.0
const STYLE_V0 := 440.0
const LENS_MAX := 1.3            ## openworld/fly_cam.gd: max style lens shift, frame heights
const CHASE_BACK := 10.8         ## speeder/camera.gd: chase camera behind the pivot ...
const CHASE_UP := 3.1            ## ... and above it, along the flight frame's axes
const CHASE_F := 1000.0


static func pose(space: String, origin: Vector3, basis: Basis, f: float, pp: Vector2) -> Dictionary:
	return {"space": space, "origin": origin, "basis": basis.orthonormalized(), "f": f, "pp": pp}


## yaw RIGHT, pitch DOWN, roll (clockwise on screen), all degrees -> basis (Godot YXZ euler)
static func ypr(yaw_right: float, pitch_down: float, roll: float = 0.0) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(-pitch_down), deg_to_rad(-yaw_right), deg_to_rad(-roll)))


static func hall(x: float, y: float, z: float, yaw: float, pitch: float, f: float, ppu: float, ppv: float, roll: float = 0.0) -> Dictionary:
	return pose("hall", Vector3(x, y, z), ypr(yaw, pitch, roll), f, Vector2(ppu, ppv))


static func hall_arr(a: Array) -> Dictionary:
	return hall(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], float(a[8]) if a.size() > 8 else 0.0)


static func style(x: float, y: float, z: float, yaw: float, pitch: float = 0.0) -> Dictionary:
	var sh := clampf(tan(deg_to_rad(-pitch)) * STYLE_F / H, -LENS_MAX, LENS_MAX)   # frame heights, + = up
	return pose("world", Vector3(x, y, z), ypr(yaw, 0.0), STYLE_F, Vector2(STYLE_U0, STYLE_V0 + sh * H))


static func free_cam(x: float, y: float, z: float, yaw: float, pitch: float, vfov: float = 55.0, roll: float = 0.0) -> Dictionary:
	# main.gd --cam: rotation = (pitch, yaw) in Godot's sense (yaw + = left, pitch + = up)
	var bs := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(-roll)))
	var f := (H * 0.5) / tan(deg_to_rad(clampf(vfov, 1.0, 179.0)) * 0.5)
	return pose("world", Vector3(x, y, z), bs, f, Vector2(W * 0.5, H * 0.5))


static func look(from: Vector3, at: Vector3, f: float = 1000.0, at_px: Vector2 = Vector2(W * 0.5, H * 0.5), pitch: float = 0.0, space: String = "world", roll: float = 0.0) -> Dictionary:
	var to := at - from
	var yaw := 0.0
	if Vector2(to.x, to.z).length() > 1e-4:
		yaw = rad_to_deg(atan2(to.x, -to.z))
	var bs := ypr(yaw, pitch, 0.0)
	var q := to * bs   # into camera space (no roll yet)
	var pp := at_px
	if -q.z > 1e-4:
		pp = Vector2(at_px.x - f * q.x / -q.z, at_px.y + f * q.y / -q.z)
	if roll != 0.0:
		bs = bs * Basis(Vector3(0, 0, 1), deg_to_rad(-roll))
	return pose(space, from, bs, f, pp)


static func mix(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	if String(a.get("space", "world")) != String(b.get("space", "world")):
		return a if u < 0.5 else b
	u = clampf(u, 0.0, 1.0)
	var qa := Quaternion((a["basis"] as Basis).orthonormalized())
	var qb := Quaternion((b["basis"] as Basis).orthonormalized())
	var f := exp(lerpf(log(float(a["f"])), log(float(b["f"])), u))
	return pose(String(a["space"]), (a["origin"] as Vector3).lerp(b["origin"], u), Basis(qa.slerp(qb, u)), f, (a["pp"] as Vector2).lerp(b["pp"], u))


## smoothstep-eased mix (the common camera move)
static func ease_mix(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	u = clampf(u, 0.0, 1.0)
	return mix(a, b, u * u * (3.0 - 2.0 * u))


static func shake(p: Dictionary, t: float, amp: float) -> Dictionary:
	if amp == 0.0:
		return p
	var yaw := amp * (0.55 * sin(t * 17.3) + 0.3 * sin(t * 29.1 + 1.3) + 0.15 * sin(t * 47.9 + 0.4))
	var pit := amp * (0.55 * sin(t * 19.7 + 2.1) + 0.3 * sin(t * 31.3 + 0.7) + 0.15 * sin(t * 53.1 + 2.9))
	var rol := amp * 0.4 * (0.6 * sin(t * 13.1 + 0.9) + 0.4 * sin(t * 37.7 + 1.7))
	var bs: Basis = (p["basis"] as Basis) * Basis.from_euler(Vector3(deg_to_rad(pit), deg_to_rad(yaw), deg_to_rad(rol)))
	var tr := Vector3(sin(t * 23.3 + 0.5), sin(t * 27.9 + 1.1), 0.0) * amp * 0.02
	var out := p.duplicate()
	out["basis"] = bs
	out["origin"] = (p["origin"] as Vector3) + (p["basis"] as Basis) * tr
	return out


## The speeder's chase pose for the car's pivot frame car_xf (world, -Z nose), EXACTLY what
## speeder/camera.gd _update_view(0, true) shows for a vehicle in flight whose pivot frame is
## car_xf, with no roll, no bank, no free look and nothing in the boom's way:
##   basis = the flight frame F (view_frame = F * roll 0 * look identity),
##   origin = pivot + F.z * FLIGHT_DISTANCE 10.8 + F.y * 3.1,
##   lens: FRUSTUM, size = H * near / F 1000 (the scene-1 lens), frustum_offset = the pivot's
##   camera-space (x, y) * near / depth, i.e. the pivot lands on the frame centre:
##   f 1000, pp = (W / 2, H / 2 - 1000 * 3.1 / 10.8) = (836, 183.46).
## Not modelled (the director's hand-over check measures them): the boom's sphere sweep against
## the flight colliders (it pulls the camera in when a wall is within 10.8 m behind the car) and
## the floor clamp y >= ground + hover (never near the route).
static func chase(car_xf: Transform3D) -> Dictionary:
	var fb := car_xf.basis.orthonormalized()
	var org := car_xf.origin + fb.z * CHASE_BACK + fb.y * CHASE_UP
	var q := (car_xf.origin - org) * fb
	var pp := Vector2(W * 0.5, H * 0.5)
	if -q.z > 1e-4:
		pp = Vector2(W * 0.5 - CHASE_F * q.x / -q.z, H * 0.5 + CHASE_F * q.y / -q.z)
	return pose("world", org, fb, CHASE_F, pp)


## The pose a Camera3D shows now (world), in the same terms (f, pp in the 1672 x 941 frame).
## FRUSTUM: f = H * near / size, pp from frustum_offset; PERSPECTIVE: a centred lens from fov.
static func from_camera(camera: Camera3D) -> Dictionary:
	if camera == null:
		return {}
	var xf := camera.global_transform
	if camera.projection == Camera3D.PROJECTION_FRUSTUM and camera.size > 0.0:
		var f := H * camera.near / camera.size
		var s := camera.near / f
		var off := camera.frustum_offset
		return pose("world", xf.origin, xf.basis, f, Vector2(W * 0.5 - off.x / s, H * 0.5 + off.y / s))
	var fp := (H * 0.5) / tan(deg_to_rad(clampf(camera.fov, 1.0, 179.0)) * 0.5)
	return pose("world", xf.origin, xf.basis, fp, Vector2(W * 0.5, H * 0.5))


## How far apart two WORLD poses are: {pos (m), ang (deg), lens (px: the larger of the pp shift
## and the image-scale change f at the frame's half height)}.
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.is_empty() or b.is_empty():
		return {"pos": INF, "ang": INF, "lens": INF}
	var qa := Quaternion((a["basis"] as Basis).orthonormalized())
	var qb := Quaternion((b["basis"] as Basis).orthonormalized())
	var df := absf(float(a["f"]) - float(b["f"])) / maxf(float(a["f"]), 1.0) * H * 0.5
	return {
		"pos": (a["origin"] as Vector3).distance_to(b["origin"]),
		"ang": rad_to_deg(qa.angle_to(qb)),
		"lens": maxf((a["pp"] as Vector2).distance_to(b["pp"]), df),
	}


## Resolve a pose into world space. hall_xf: hall-local -> world; win_xf: the window frame of
## the set on screen -> world; car_xf: the car's pivot frame in world.
static func to_world(p: Dictionary, hall_xf: Transform3D, win_xf: Transform3D, car_xf: Transform3D) -> Dictionary:
	var sp := String(p.get("space", "world"))
	var xf := Transform3D.IDENTITY
	match sp:
		"hall": xf = hall_xf
		"win": xf = win_xf
		"car": xf = car_xf
		"carh": xf = heading_xf(car_xf)
		_: return p
	var out := p.duplicate()
	out["space"] = "world"
	out["origin"] = xf * (p["origin"] as Vector3)
	out["basis"] = (xf.basis * (p["basis"] as Basis)).orthonormalized()
	return out


## The car's pivot with its HEADING only (+Y world up, -Z the nose's direction in plan; with the
## nose straight down, the roof's direction in plan stands in for it): the "carh" space.
static func heading_xf(car_xf: Transform3D) -> Transform3D:
	var fwd := -car_xf.basis.z
	fwd.y = 0.0
	if fwd.length() < 1e-3:
		fwd = car_xf.basis.y
		fwd.y = 0.0
	if fwd.length() < 1e-6:
		return Transform3D(Basis.IDENTITY, car_xf.origin)
	return Transform3D(Basis(Vector3.UP, atan2(-fwd.x, -fwd.z)), car_xf.origin)


## Set a camera from a WORLD pose: FRUSTUM projection, size and frustum_offset from f and pp
## (casino/camera_rail.gd apply_pose), transform from origin / basis.
static func apply(camera: Camera3D, p: Dictionary) -> void:
	if camera == null or p.is_empty():
		return
	var f: float = maxf(float(p.get("f", STYLE_F)), 1.0)
	var pp: Vector2 = p.get("pp", Vector2(STYLE_U0, STYLE_V0))
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var s: float = camera.near / f
	camera.size = H * s
	camera.frustum_offset = Vector2((W * 0.5 - pp.x) * s, (pp.y - H * 0.5) * s)
	camera.global_transform = Transform3D((p["basis"] as Basis).orthonormalized(), p["origin"])


static func project(p: Dictionary, pt: Vector3) -> Vector2:
	var q: Vector3 = (pt - (p["origin"] as Vector3)) * (p["basis"] as Basis)
	if -q.z < 0.05:
		return Vector2.INF
	var f: float = p["f"]
	var pp: Vector2 = p["pp"]
	return Vector2(pp.x + f * q.x / -q.z, pp.y - f * q.y / -q.z)


## --gw-cam=hall:x,y,z,yaw,pitch,f,ppu,ppv[,roll] | style:x,y,z,yaw[,pitch] | free:x,y,z,yaw,pitch[,vfov[,roll]]
static func parse(spec: String) -> Dictionary:
	var kv := spec.split(":", true, 1)
	if kv.size() != 2:
		return {}
	var v: Array = Array(kv[1].split(",")).map(func(s): return float(s))
	match kv[0]:
		"hall":
			if v.size() >= 8:
				return hall_arr(v)
		"style":
			if v.size() >= 4:
				return style(v[0], v[1], v[2], v[3], float(v[4]) if v.size() > 4 else 0.0)
		"win", "car", "carh":
			if v.size() >= 8:
				var p := hall_arr(v)
				p["space"] = kv[0]
				return p
		"free":
			if v.size() >= 5:
				return free_cam(v[0], v[1], v[2], v[3], v[4], float(v[5]) if v.size() > 5 else 55.0, float(v[6]) if v.size() > 6 else 0.0)
	return {}


## A short text of a pose, for logs.
static func fmt(p: Dictionary) -> String:
	if p.is_empty():
		return "{}"
	var o: Vector3 = p["origin"]
	var e: Vector3 = (p["basis"] as Basis).get_euler()
	return "%s (%.2f, %.2f, %.2f) yawR %.1f pitchD %.1f roll %.1f f %.0f pp (%.0f, %.0f)" % [
		p.get("space", "?"), o.x, o.y, o.z, -rad_to_deg(e.y), -rad_to_deg(e.x), -rad_to_deg(e.z), p["f"], (p["pp"] as Vector2).x, (p["pp"] as Vector2).y]
