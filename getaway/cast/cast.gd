extends Node
## CAST (owner: cast; getaway/DESIGN.md sections 4, 5, 7 rule 10, 8): the people of the getaway.
## Every figure is the game's one rig (scripts/actors/person_rig.gd), posed by
## getaway/cast/poses.gd. Everything is a pure function of (c.s, c.idle, c.q) plus Sim.t (which
## the director sets to SIM_T0 + s): no state that builds up from frame to frame.
##
## The director calls update(c) at its own priority (-100, before the casino's actors). This
## module is a Node with process_priority 500, so it poses in its own _process AFTER every
## casino / tower actor has run, from the context of the frame (`_c`, re-read every frame).
##
## WHO, WHEN (story seconds; EV = Path.EVENTS when path.gd exports it, else EV_DEFAULT below;
## G1 / G2 = the story time of the gates in timeline QTES):
##   the detective   the casino's own detective (people.gd player, its rig and its floor shadow)
##                   seated at chair 2 with two cards from s 0; head up to the stairs 3.2-3.65;
##                   cards down 4.4-5.0; rises 5.4-5.9 kicking the chair back; runs (mocap) to the
##                   car's left door 5.85-10.7; vaults in 10.7-11.6. Then a second rig under
##                   d.car_mount (hall look; a city-look twin in the city set) takes over in the
##                   same pose: the speeder driver's rest pose (speeder/driver.gd). Hand to the
##                   starter before G1, idle at the gates (c.idle), leans with the path's
##                   acceleration, ducks at EV.glass, hangs in the straps nose down, and is back in
##                   the exact rest pose by EV.handover - 0.4. release(d) hides it.
##   two house men   own rigs on the staircase landing from 1.4; A points 4.5-6.3; they walk
##                   down 6.2 .. G1 - 0.2 and stop at the foot; at EV.launch + 1.1 / 1.25 they
##                   throw themselves aside onto the bottom steps.
##   five players    the casino's own (players.gd), taken over from 5.3: heads follow him; at
##                   ignite + 0.25 (+0.08 each) they rise, run off the table's middle and crouch at
##                   the dais' rim, hands over their hats from EV.takeoff - 0.6 to EV.landing + 0.5.
##   gambler         people.gd's: turns to the running man from 6.9, then to the car.
##   watchers        people.gd's two balcony figures: heads turn from 5.8.
##   terrace         tower/actors/terrace_people.gd's four (terrace_figure_0..3, found under
##                   d.stage.city): from EV.glass - 0.1 the doorway pair throws itself aside, the
##                   two rail men duck as the car comes over the rail.
## TAKE-OVER: people.gd and players.gd are switched off (set_process(false)) exactly while posed
## here, and their own pose functions are called as the base (so a still before the take-over
## and a restart show their own motion); the terrace figures get their rest transform and
## standing pose back whenever s is before the take-over, and at release.
##
## Studio (--gw-set=studio): a lineup of the new poses at x -15..15, z 0 (see _build_studio).
## --gw-cast-check  prints the highest head / hand of the players and house men near the hall's
##                  axis (decision 8: nothing above y 1.9 within 2.5 m during the hop).

const Sim = preload("res://scripts/sim.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Players = preload("res://casino/actors/players.gd")
const CP = preload("res://casino/regions/centerpiece.gd")
const K = preload("res://casino/regions/kit.gd")
const Stairs = preload("res://casino/regions/stairs.gd")
const Poses = preload("res://getaway/cast/poses.gd")
## the director may set this module up before the city set exists (real play's opening); the
## city's part (the terrace figures) comes in city_ready(d)
const EARLY := true

## the path's events (getaway/notes/path.md) until path.gd exports EVENTS; keys normalized
## (lower case, no spaces / dashes / underscores)
const EV_DEFAULT := {
	"ignite": 12.2, "launch": 15.4, "takeoff": 18.45, "apex": 19.2167, "landing": 20.0833,
	"glass": 24.5957, "rail": 25.3859, "tip": 25.8059, "dodge1": 27.8704, "dodge2": 29.8749,
	"lowest": 32.9944, "viaduct": 34.4968, "handover": 38.3468,
}
## screen times of the gates if the timeline has none
const GATE_T_DEFAULT := {"G1": 12.8, "G2": 15.3}

# ---- the detective at the table and on the run (story s) ----
const S_LOOK := [3.2, 3.65]
const S_CARDS := [4.4, 5.0]
const S_RISE := [5.4, 5.9]
const S_KICK := [5.5, 5.95]
const S_RUN0 := 5.85
const S_VAULT := [10.7, 11.6]
const S_STARTER := [12.0, 12.5]
const FOOT_FWD := 0.46          ## seated feet ahead of the hips (players.gd SIT)

# ---- the car's model space (= d.car_mount: nose -X, +Y up, origin on the floor line) ----
## speeder/driver.gd: rig at (1.09 + SEAT_SHIFT.x * 0.8, FLOOR * 0.8, 0.55 * 0.8), turned -90 deg
const DRV_POS := Vector3(1.17, 0.368, 0.44)
const DRV_SEAT_H := 0.388       ## (0.50 + SEAT_SHIFT.y) * 0.8 + 0.02
const DRV_FEET := Vector2(-0.3738, 0.474)   ## leg_ik(0.484 * 0.8 + ANKLE_H - hip_y, 1.17 - 0.87 * 0.8)
const GRIPS := [Vector3(0.784, 1.216, 0.216), Vector3(0.784, 1.216, 0.664)]   ## driver.gd GRIPS * 0.8
## the final roadster's hard points (getaway/notes/car.md)
const DOOR_Z := 0.80            ## the left flank's outer face at the seat (y 0.62)
const DOOR_TOP := 0.85          ## the left door sill (the cockpit rim) above the floor line
const SILL_Z := 0.62            ## where the hands go on the sill in the vault
const STARTER := Vector3(0.55, 1.03, 0.12)   ## on the dash top just behind the windscreen's foot
const PLINTH := [2.6, 5.4, 23.0, 30.0, 0.30]  ## x0, x1, d0, d1, top (path notes; used only if the hall set built one)

# ---- house men ----
const MEN_W := [3.6, 5.1]       ## across the flight (stairs.gd frame)
const MEN_R_LAND := [5.75, 5.72]
const MEN_R_FOOT := -0.9
const S_APPEAR := 1.4
const MEN_DOWN0 := [6.2, 6.45]
const MEN_DIVE := [1.1, 1.25]   ## after EV.launch
const MAN_CFG := {"coat": "#0f161c", "hat": "#0c1216", "skin": "#26221f", "hand": "#2a2420", "hair": "#0c1114",
	"trousers": "#0d1318", "shoes": "#0a0e12", "lean": 2.0, "head_pitch": 6.0, "mocap": true,
	"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0}

# ---- players: where each runs to (players.gd CAST order: Lady, Silver, Trench, Specs, Dinner) ----
const FLEE_TO := [Vector3(-3.9, 0.0, -46.6), Vector3(-3.5, 0.0, -51.6), Vector3(2.6, 0.0, -52.6),
	Vector3(3.9, 0.0, -50.0), Vector3(4.0, 0.0, -46.4)]

## the hall detective's colours (casino/actors/people.gd _make_player), for the car's hall-look rig
const DET_HALL := {"coat": "#10191f", "hat": "#0e1519", "skin": "#1b2127", "hand": "#171d23", "hair": "#0f151a",
	"trousers": "#0b1115", "shoes": "#120d0a", "sweater": "#35242a", "shirt": "#2b3138", "tie": "#4d1b1d",
	"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0}
## speeder/driver.gd's colours (the player palette of scripts/actors/people.gd)
const DET_CITY := {"coat": "#16191c", "hat": "#18140f", "skin": "#8a8076", "hand": "#4b4140",
	"hair": "#16120e", "sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
	"trousers": "#1a1512", "shoes": "#120d0a"}

var d                          ## the director
var _c                         ## the frame context (the director's, re-read every frame)
var ev: Dictionary = {}
var gate_s: Dictionary = {}
var tap_s: Dictionary = {}     ## tap id -> Vector2(story s of its window's open, close)
var s_ignite := 12.8
var s_launch := 15.4
var mount := Transform3D.IDENTITY     ## pivot frame -> model space (d.car_mount.transform)

var people: Node
var players: Node
var player: Node3D
var det: Node3D                ## the casino detective's rig
var walk_cfg: Dictionary = {}
var sit_cfg: Dictionary = {}
var root: Node3D               ## hall-local node for the cast's own hall things
var chair: Node3D
var cards: Node3D
var men: Array = []
var players_rest: Array = []   ## holder transforms
var players_cfg: Array = []    ## their own (seated) cfgs
var players_walk: Array = []
var car_rigs: Dictionary = {}  ## "hall" / "city" -> rig under d.car_mount
var drv_cfgs: Dictionary = {}
var terrace: Array = []        ## [{rig, rest}]
var _terrace_looked := false
var studio_figs: Array = []    ## [{rig, kind, arg, x}]
var has_plinth := false
var check := false
var _checked := 0
var _det_head := Vector3.ZERO  ## this frame's head of the detective (hall-local), for looks
var _tint_shaders: Dictionary = {}   ## base shader id -> its tinted copy
var _tint_mats: Dictionary = {}      ## "material id|band" -> tinted ShaderMaterial
var _speeder_undo: Array = []        ## [mesh, surface (-1 = override), material before]
var _keep_undo: Array = []           ## the cast's own rigs (never undone)

# ---- the dark face (DESIGN.md 13: the detective is faceless, a near-black silhouette) ----
## A tint band (x, y, z, w): a vertex colour with luma above x is scaled by y, else above z by w,
## else kept. Applied in the shader (a copy of the rig's own with COLOR.rgb passed through it),
## so the cast's driver and the speeder's own driver (same palette, same material) go dark the
## same way, and the hand-over frame does not change.
## city (speeder/driver.gd palette): skin #8a8076 (0.51) and shirt #7d7a74 (0.48) and their
## tones (>= 0.265) -> x 0.19 (= the coat's 0.093); the hands #4b4140 (0.26) -> x 0.44 (0.115,
## one step lighter), their shirt cuff -> 0.19.
## The sweater and tie (0.16) also go down a step (x 0.75, above the lapels' 0.136), and every
## tinted colour keeps only TINT_SAT of its colour: no maroon V under the hat (red only in the sky).
const TINT_SAT := 0.35
const TINT_CITY_BODY := Vector4(0.20, 0.19, 0.15, 0.75)
const TINT_CITY_HAND := Vector4(0.37, 0.19, 0.0, 0.44)
## hall (casino people.gd palette, flat, no tailoring): skin #1b2127 (0.125), shirt, sweater and
## tie (0.16..0.18) -> x 0.75 (the face 0.094 = the coat's 0.09); the hands #171d23 (0.107) stay,
## one small step lighter than the face.
const TINT_HALL_BODY := Vector4(0.115, 0.75, 9.0, 1.0)
const TINT_HALL_HAND := Vector4(9.0, 1.0, 9.0, 1.0)


func setup(p_d) -> void:
	d = p_d
	process_priority = 500
	check = d.opts.has("gw-cast-check")
	mount = d.car_mount.transform if d.car_mount != null else Transform3D.IDENTITY
	_read_events()
	var st = d.stage
	if st.hall != null:
		_setup_hall(st)
	_setup_car()
	if st.studio != null:
		_build_studio()
	print("[cast] ready: ignite s %.2f launch s %.2f gates %s hall %s studio %s" % [s_ignite, s_launch, gate_s, st.hall != null, st.studio != null])


## the city set exists (the director calls it once, also in a one-step build): the terrace figures
func city_ready(_d) -> void:
	_find_terrace()


func update(c) -> void:
	_c = c


## the hand-over: the cast's driver goes, the speeder's own seated driver takes his place; that
## rig is darkened exactly as the cast's city driver (the same tinted material), undone in restart
func release(_d) -> void:
	for k in car_rigs:
		(car_rigs[k] as Node3D).visible = false
	if people != null and is_instance_valid(people):
		people.set_process(true)
	if players != null and is_instance_valid(players):
		players.set_process(true)
	for t in terrace:
		_terrace_rest(t)
	_untint(_speeder_undo)
	if d != null and d.vehicle != null and is_instance_valid(d.vehicle):
		var drv = d.vehicle.get("driver")
		if drv is Node3D:
			_tint_rig(drv, TINT_CITY_BODY, TINT_CITY_HAND, _speeder_undo)


func restart(_d) -> void:
	_untint(_speeder_undo)


func _process(_delta: float) -> void:
	if _c == null:
		return
	var c = _c
	if c.free_flight or String(c.phase) != "script":
		for k in car_rigs:
			(car_rigs[k] as Node3D).visible = false
		return
	var s: float = c.s
	match String(c.set_id):
		"studio":
			_pose_studio()
		"hall":
			_hall(c, s)
		"city":
			_terrace(c, s)
	_driver(c, s)


# =====================================================================================
# setup
# =====================================================================================

func _read_events() -> void:
	ev = EV_DEFAULT.duplicate()
	if d.path_scr != null:
		var m: Dictionary = d.path_scr.get_script_constant_map()
		if m.has("EVENTS"):
			var e = m["EVENTS"]
			if e is Dictionary:
				for k in e:
					_set_ev(String(k), e[k])
			elif e is Array:
				for item in e:
					if item is Array and item.size() >= 2:
						_set_ev(String(item[0]), item[1])
	for k in GATE_T_DEFAULT:
		gate_s[k] = d.clock.s_of(float(GATE_T_DEFAULT[k]))
	var qtes: Array = d.timeline.get("QTES", [])
	var any := false
	for qe in qtes:
		if String(qe[1]) == "gate":
			if not any:
				gate_s.clear()
				any = true
			gate_s[String(qe[0])] = d.clock.s_of(float(qe[3]))
		else:
			tap_s[String(qe[0])] = Vector2(d.clock.s_of(float(qe[3])), d.clock.s_of(float(qe[4])))
	s_ignite = maxf(float(ev["ignite"]), float(gate_s.get("G1", 0.0)))
	s_launch = maxf(float(ev["launch"]), float(gate_s.get("G2", 0.0)))


func _set_ev(key: String, v) -> void:
	var k := key.to_lower().replace(" ", "").replace("-", "").replace("_", "")
	var val := NAN
	if v is float or v is int:
		val = float(v)
	elif v is Dictionary and (v as Dictionary).has("s"):
		val = float(v["s"])
	elif v is Array and (v as Array).size() > 0:
		val = float(v[0])
	if not is_nan(val):
		ev[k] = val


func _setup_hall(st) -> void:
	root = Node3D.new()
	root.name = "cast"
	st.fx_hall.add_child(root)
	has_plinth = false
	for n in st.hall_regions.get_children():
		if String(n.name).to_lower().contains("plinth"):
			has_plinth = true
	people = st.hall_people
	if people != null:
		player = people.player
		if player != null:
			det = player.rig
			_tint_rig(det, TINT_HALL_BODY, TINT_HALL_HAND, _keep_undo)
			walk_cfg = det.cfg
			sit_cfg = walk_cfg.duplicate()
			for key in ["thigh_fwd", "knee_flex", "hem_front"]:
				sit_cfg[key] = Players.SIT[key]
			sit_cfg["seat_h"] = Players.SEAT_TOP + Players.HIP_UP - 0.07
			sit_cfg["lean"] = 6.0
			sit_cfg["head_pitch"] = 12.0
			sit_cfg["hem_back"] = Players.SIT["hem_back"]
			sit_cfg["hem_side"] = 0.25
			cards = _make_cards(det)
	for n in st.hall_actors.get_children():
		if n.has_method("_pose_all"):
			players = n
	if players != null:
		for f in players.figures:
			var rig: Node3D = f["rig"]
			players_rest.append(rig.get_parent().transform)
			players_cfg.append(rig.cfg)
			var wc: Dictionary = (rig.cfg as Dictionary).duplicate()
			wc["mocap"] = true
			wc["hem_front"] = 0.19
			wc["hem_back"] = 0.22
			wc["hem_side"] = 0.245
			wc["lean"] = 3.0
			wc["head_pitch"] = 4.0
			players_walk.append(wc)
	# the detective's chair (casino/actors/seat.gd builds it in the casino; not built here)
	chair = _make_chair(root, "DetectiveChair")
	# two house men
	for j in 2:
		var cfg: Dictionary = MAN_CFG.duplicate()
		if j == 1:
			cfg["torso_w"] = 1.08
			cfg["coat"] = "#111920"
		var r: Node3D = PersonRig.new()
		r.name = "HouseMan%d" % j
		r.setup(d.world, cfg)
		root.add_child(r)
		r.visible = false
		men.append(r)


func _make_chair(parent: Node3D, nm: String) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	parent.add_child(n)
	var b = d.world.new_builder(n, "cast_chair")
	b.view_origin = Vector3(0.0, 4.0, 1000.0)
	b.fog = 0.0
	b.light = 0.0
	CP.build_chair(b)
	var pts := PackedVector3Array()
	var cols: Array = []
	for i in 20:
		var t: float = TAU * float(i) / 20.0
		pts.append(Vector3(sin(t) * 0.34, 0.004, 0.22 + cos(t) * 0.52))
		cols.append(Color(Color("#12181c"), 0.5))
	b.overlay_poly(pts, cols, 1.0, 0.0)
	b.commit()
	n.transform = CP.chair_xform(CP.PLAYER_CHAIR)
	return n


## two cards held in the right hand (on the forearm joint, past the palm)
func _make_cards(rig) -> Node3D:
	var n := Node3D.new()
	n.name = "Cards"
	(rig.elbows[0] as Node3D).add_child(n)
	n.position = Vector3(0.0, -PersonRig.FOREARM - 0.06, 0.03)
	var b = d.world.new_builder(n, "cast_cards")
	b.fog = 0.0
	b.light = 0.0
	var face := K.S("#d2ad78")
	var back := K.S("#7a3628")
	for k in 2:
		var a: float = deg_to_rad(-14.0 + 22.0 * float(k))
		var bs := Basis(Vector3.FORWARD, a)
		var o := Vector3(0.012 * float(k), 0.0, 0.004 * float(k))
		var p0: Vector3 = o + bs * Vector3(-0.032, 0.0, 0.0)
		var p1: Vector3 = o + bs * Vector3(0.032, 0.0, 0.0)
		var p2: Vector3 = o + bs * Vector3(0.032, -0.09, 0.0)
		var p3: Vector3 = o + bs * Vector3(-0.032, -0.09, 0.0)
		b.quad(p0, p1, p2, p3, face, Vector3.BACK)
		b.quad(p3, p2, p1, p0, back, Vector3.FORWARD)
	b.commit()
	return n


func _drv_cfg(colors: Dictionary, city: bool) -> Dictionary:
	var cfg: Dictionary = colors.duplicate()
	cfg["seat_h"] = DRV_SEAT_H
	var legs: Vector2 = PersonRig.leg_ik(DRV_FEET.x, DRV_FEET.y)
	cfg["thigh_fwd"] = rad_to_deg(legs.x)
	cfg["knee_flex"] = rad_to_deg(legs.y)
	cfg["lean"] = -18.0
	cfg["head_pitch"] = 8.0
	cfg["head_yaw"] = 0.0
	cfg["hem_front"] = 0.40
	cfg["hem_back"] = 0.17
	cfg["hem_side"] = 0.235
	if city:
		cfg["fog"] = 1.0
		cfg["rx_coat"] = 0.0
		cfg["rx_hat"] = 0.0
		cfg["rx_skin"] = 0.0
		cfg["rx_legs"] = 0.0
		cfg["key"] = Vector3(-0.4, 0.8, 0.4)
		cfg = PersonRig.detective_look(cfg)
	return cfg


func _setup_car() -> void:
	if d.car_mount == null:
		return
	drv_cfgs["hall"] = _drv_cfg(DET_HALL, false)
	drv_cfgs["city"] = _drv_cfg(DET_CITY, true)
	for k in ["hall", "city"]:
		var r: Node3D = PersonRig.new()
		r.name = "CastDriver_" + k
		r.setup(d.world, drv_cfgs[k])
		d.car_mount.add_child(r)
		r.position = DRV_POS
		r.rotation.y = -PI * 0.5
		r.visible = false
		car_rigs[k] = r
		if k == "city":
			_tint_rig(r, TINT_CITY_BODY, TINT_CITY_HAND, _keep_undo)
		else:
			_tint_rig(r, TINT_HALL_BODY, TINT_HALL_HAND, _keep_undo)


# =====================================================================================
# the dark face: a tinted copy of the rig's own material
# =====================================================================================

func _tint_rig(rig: Node, body: Vector4, hand: Vector4, undo: Array) -> void:
	for n in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var band: Vector4 = hand if _in_hand(mi, rig) else body
		if band.x > 8.0 and band.z > 8.0:
			continue
		if mi.material_override is ShaderMaterial:
			var tm: ShaderMaterial = _tint_mat(mi.material_override, band)
			if tm != null:
				undo.append([mi, -1, mi.material_override])
				mi.material_override = tm
			continue
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is ShaderMaterial:
				var tm2: ShaderMaterial = _tint_mat(m, band)
				if tm2 != null:
					undo.append([mi, i, mi.get_surface_override_material(i)])
					mi.set_surface_override_material(i, tm2)


static func _in_hand(n: Node, rig: Node) -> bool:
	var p: Node = n
	while p != null and p != rig:
		if String(p.name) == "hand":
			return true
		p = p.get_parent()
	return false


func _untint(undo: Array) -> void:
	for i in range(undo.size() - 1, -1, -1):
		var u: Array = undo[i]
		var mi = u[0]
		if mi == null or not is_instance_valid(mi):
			continue
		if int(u[1]) < 0:
			(mi as MeshInstance3D).material_override = u[2]
		else:
			(mi as MeshInstance3D).set_surface_override_material(int(u[1]), u[2])
	undo.clear()


func _tint_mat(base: ShaderMaterial, band: Vector4) -> ShaderMaterial:
	if base.shader == null:
		return null
	var key := "%d|%s" % [base.get_instance_id(), band]
	if _tint_mats.has(key):
		return _tint_mats[key]
	var sh: Shader = _tint_shader(base.shader)
	if sh == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = base.render_priority
	for u in base.shader.get_shader_uniform_list():
		var nm: String = String(u["name"])
		var v = base.get_shader_parameter(nm)
		if v != null:
			m.set_shader_parameter(nm, v)
	m.set_shader_parameter("cast_tint", band)
	m.set_shader_parameter("cast_sat", TINT_SAT)
	_tint_mats[key] = m
	return m


func _tint_shader(base: Shader) -> Shader:
	var id: int = base.get_instance_id()
	if _tint_shaders.has(id):
		return _tint_shaders[id]
	var code: String = base.code
	var fi: int = code.find("void fragment()")
	if fi < 0 or not code.substr(fi).contains("COLOR.rgb"):
		_tint_shaders[id] = null
		return null
	var inject := "uniform vec4 cast_tint = vec4(9.0, 1.0, 9.0, 1.0);\n" \
		+ "uniform float cast_sat = 1.0;\n" \
		+ "vec3 cast_tone(vec3 c) {\n" \
		+ "\tfloat l = dot(c, vec3(0.299, 0.587, 0.114));\n" \
		+ "\tfloat k = l > cast_tint.x ? cast_tint.y : (l > cast_tint.z ? cast_tint.w : 1.0);\n" \
		+ "\treturn k == 1.0 ? c : mix(vec3(l), c, cast_sat) * k;\n}\n\n"
	var sh := Shader.new()
	sh.code = code.substr(0, fi) + inject + code.substr(fi).replace("COLOR.rgb", "cast_tone(COLOR.rgb)")
	_tint_shaders[id] = sh
	return sh


# =====================================================================================
# small math
# =====================================================================================

static func ease_in_out(u: float) -> float:
	return smoothstep(0.0, 1.0, u)


## trapezoid velocity profile: travelled share of the way at u (0..1), ramps of share a
static func trap(u: float, a: float) -> float:
	u = clampf(u, 0.0, 1.0)
	var vm: float = 1.0 / (1.0 - a)
	if u < a:
		return vm * u * u / (2.0 * a)
	if u < 1.0 - a:
		return vm * (u - a * 0.5)
	return 1.0 - vm * (1.0 - u) * (1.0 - u) / (2.0 * a)


static func trap_v(u: float, a: float) -> float:   ## speed share (1 = cruise)
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return minf(1.0, minf(u / a, (1.0 - u) / a))


## 1 at the gate (s held there), 0 half a second either side (DESIGN.md section 4)
func gate_w(s: float, id: String) -> float:
	if not gate_s.has(id):
		return 0.0
	var g: float = gate_s[id]
	return smoothstep(g - 0.5, g, s) * (1.0 - smoothstep(g, g + 0.5, s))


func E(k: String) -> float:
	return float(ev.get(k, EV_DEFAULT.get(k, 0.0)))


static func yaw_of(v: Vector3) -> float:
	return atan2(v.x, v.z)


## hall floor height under (x, z): the dais (platform 0.6, four steps out to r 5.9), the
## staircase, the plinth if the hall set built one
func ground(x: float, z: float) -> float:
	var r: float = Vector2(x, z + K.D_DAIS).length()
	var y: float = K.DAIS_TOP * clampf((5.9 - r) / 0.9, 0.0, 1.0)
	var dd: float = -z
	if has_plinth:
		var inside: float = minf(minf(x - PLINTH[0], PLINTH[1] - x), minf(dd - PLINTH[2], PLINTH[3] - dd))
		y = maxf(y, float(PLINTH[4]) * clampf(inside / 0.15, 0.0, 1.0))
	var sr: float = -Stairs.TD * (x - Stairs.F0X) + Stairs.TX * (dd - Stairs.F0D)
	var sw: float = -Stairs.TX * (x - Stairs.F0X) - Stairs.TD * (dd - Stairs.F0D)
	if sw > -0.2 and sw < Stairs.W_FOOT and sr > -0.3:
		y = maxf(y, stair_y(sr))
	return y


static func stair_y(r: float) -> float:
	if r <= 0.0:
		return Stairs.RISE * 0.5 * clampf((r + 0.3) / 0.3, 0.0, 1.0)
	return minf(Stairs.RISE * (r / Stairs.RUN + 0.5), Stairs.Y_TOP)


## the car's pivot frame in HALL-local space at story time s (the path, pure)
func car_hall_at(s: float) -> Transform3D:
	if d.path_scr == null:
		return Transform3D.IDENTITY
	var cr: Dictionary = d.path_scr.car(s, d.q)
	var xf: Transform3D = cr.get("xf", Transform3D.IDENTITY)
	if String(cr.get("space", "hall")) != "hall":
		xf = d.stage.hall_xf.affine_inverse() * xf
	return xf


## acceleration (pivot frame, m/s2) and the pivot basis at s, from the path
func car_accel(s: float) -> Array:
	if d.path_scr == null:
		return [Vector3.ZERO, Basis.IDENTITY]
	var h := 0.06
	var a: Dictionary = d.path_scr.car(s - h, d.q)
	var b: Dictionary = d.path_scr.car(s + h, d.q)
	var m: Dictionary = d.path_scr.car(s, d.q)
	var bs: Basis = (m.get("xf", Transform3D.IDENTITY) as Transform3D).basis
	if String(a.get("space", "")) != String(b.get("space", "")):
		return [Vector3.ZERO, bs]
	var acc: Vector3 = ((b.get("v", Vector3.ZERO) as Vector3) - (a.get("v", Vector3.ZERO) as Vector3)) / (2.0 * h)
	return [bs.inverse() * acc, bs]


# =====================================================================================
# the hall
# =====================================================================================

func _hall(c, s: float) -> void:
	if people != null:
		people.set_process(false)
		people._pose_npcs(Sim.t)
	_detective(c, s)
	_men(c, s)
	_players(c, s)
	_onlookers(c, s)
	if people != null and player != null:
		people._place_shadow()
		if s >= S_VAULT[1] and people.shadow != null:
			people.shadow.visible = false
	if check:
		_check(c, s)


## where the detective's interest is now: him until he is in the car, then the car
func _focus(c) -> Vector3:
	if float(c.s) < S_VAULT[1]:
		return _det_head
	return (c.hall_xf.affine_inverse() * c.car).origin + Vector3(0.0, 0.3, 0.0)


func _detective(c, s: float) -> void:
	if player == null:
		return
	var rig = det
	var seat_xf: Transform3D = Players.sit_xform(CP.PLAYER_CHAIR)
	var fwd: Vector3 = seat_xf.basis.z
	var yaw_table: float = yaw_of(fwd)
	var men_head: Vector3 = (men[0] as Node3D).position + Vector3(0.0, 1.65, 0.0) if men.size() > 0 else Vector3(-14.0, 5.2, -47.0)
	# the chair: kicked back and aside as he rises
	var kk: float = smoothstep(S_KICK[0], S_KICK[1], s)
	chair.transform = CP.chair_xform(CP.PLAYER_CHAIR) * Transform3D(Basis(Vector3.UP, deg_to_rad(-38.0) * kk), Vector3(-0.38 * kk, 0.0, 0.7 * kk))
	cards.visible = s < S_CARDS[1] - 0.06
	if s >= S_VAULT[1]:
		player.visible = false
		_det_head = (c.hall_xf.affine_inverse() * c.car).origin + Vector3(0.0, 0.7, 0.0)
		return
	player.visible = true
	if s < S_RISE[0]:
		player.position = seat_xf.origin
		rig.transform = Transform3D(seat_xf.basis, Vector3.ZERO)
		_seated_table(rig, s, men_head)
	elif s < S_RUN0:
		var k: float = smoothstep(S_RISE[0], S_RISE[1], s)
		player.position = seat_xf.origin
		rig.transform = Transform3D(seat_xf.basis, Vector3.ZERO)
		_seated_table(rig, s, men_head)
		var a: Dictionary = Poses.snap(rig)
		rig.cfg = walk_cfg
		Poses.stand(rig)
		var b: Dictionary = Poses.snap(rig)
		Poses.mix(rig, a, b, k)
		rig.torso.rotation.x += deg_to_rad(22.0) * sin(PI * k)
		rig.neck.rotation.x -= deg_to_rad(14.0) * sin(PI * k)
		player.position = seat_xf.origin + fwd * FOOT_FWD * k
		Poses.look_at(rig, _to_rig(player.position, rig, men_head), 1.0, deg_to_rad(80.0), deg_to_rad(25.0))
		rig._update_skirt(Poses.hem_mix(Poses.hem_seat(sit_cfg), Poses.hem_hang(walk_cfg), k))
	else:
		var run := _run_plan(s)
		if s < S_VAULT[0]:
			var p: Vector3 = run["pos"]
			player.position = Vector3(p.x, ground(p.x, p.z), p.z)
			var yw: float = lerp_angle(yaw_table, float(run["yaw"]), smoothstep(S_RUN0, S_RUN0 + 0.4, s))
			rig.transform = Transform3D(Basis(Vector3.UP, yw), Vector3.ZERO)
			rig.cfg = walk_cfg
			Poses.run(rig, float(run["phase"]), float(run["amount"]), 6.0 * float(run["amount"]))
			var back: float = 1.0 - smoothstep(S_RUN0, S_RUN0 + 0.9, s)
			Poses.look_at(rig, _to_rig(player.position, rig, men_head), back, deg_to_rad(80.0))
		else:
			var u: float = (s - S_VAULT[0]) / (S_VAULT[1] - S_VAULT[0])
			var car_m: Transform3D = car_hall_at(S_VAULT[0]) * mount
			var app_h: Vector3 = car_m * Vector3(DRV_POS.x + 0.15, 0.0, DOOR_Z + 0.55)
			var gm: float = (car_m.affine_inverse() * Vector3(app_h.x, ground(app_h.x, app_h.z), app_h.z)).y
			var dir_h: Vector3 = Basis(Vector3.UP, float(run["yaw"])) * Vector3.BACK
			var xf: Transform3D = _vault(rig, u, car_m, gm, dir_h, float(run["phase"]), walk_cfg, drv_cfgs.get("hall", sit_cfg))
			player.position = xf.origin
			rig.transform = Transform3D(xf.basis, Vector3.ZERO)
	_det_head = player.position + Vector3(0.0, 1.55 if s < S_RISE[1] else 1.75, 0.0)


## a world/hall point into the rig's own frame (the rig sits at `at` with its transform)
func _to_rig(at: Vector3, rig, p: Vector3) -> Vector3:
	return (Transform3D(Basis.IDENTITY, at) * (rig.transform as Transform3D)).affine_inverse() * p


## seated at the table: cards held up, looking at them; the look up at the stairs; the cards laid down
func _seated_table(rig, s: float, men_head: Vector3) -> void:
	rig.cfg = sit_cfg
	Players.sit(rig, Sim.t)
	var look: float = smoothstep(S_LOOK[0], S_LOOK[1], s)
	rig.neck.rotation.x += deg_to_rad(16.0) * (1.0 - look)
	rig.neck.rotation.y = deg_to_rad(Players.head_turn(Sim.t, 9.0, 8.0, 5)) * (1.0 - look)
	var at: Vector3 = player.position
	Poses.look_at(rig, _to_rig(at, rig, men_head), look, deg_to_rad(80.0), deg_to_rad(28.0))
	var wd: float = smoothstep(S_CARDS[0], S_CARDS[1], s)
	var edge: float = Players.edge_dist(CP.PLAYER_CHAIR)
	var hold := [Vector3(-0.07, 1.04, 0.31), Vector3(0.09, 1.0, 0.29)]
	for i in 2:
		var rest: Vector3 = Players.hand_rest(i, edge)
		var p: Vector3 = (hold[i] as Vector3).lerp(rest, wd) + Vector3(0.0, 0.06, 0.03) * sin(PI * wd)
		Players.reach(rig, i, p, lerpf(22.0, 42.0, wd))


## the run from his place to the car's left door: [pos, yaw, phase, amount, dist, length]
func _run_plan(s: float) -> Dictionary:
	var seat_xf: Transform3D = Players.sit_xform(CP.PLAYER_CHAIR)
	var fwd: Vector3 = seat_xf.basis.z
	var right: Vector3 = -seat_xf.basis.x
	var p0: Vector3 = seat_xf.origin + fwd * FOOT_FWD
	var car_m: Transform3D = car_hall_at(S_VAULT[0]) * mount
	var goal: Vector3 = car_m * Vector3(DRV_POS.x + 0.15, 0.0, DOOR_Z + 0.55)
	var pts: Array = [p0, p0 + right * 0.9 - fwd * 0.6]
	pts.append_array(_round_car(pts[1], goal, car_hall_at(S_VAULT[0])))
	pts.append(goal)
	var lens := [0.0]
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1]
		var b: Vector3 = pts[i]
		lens.append(float(lens[i - 1]) + Vector2(b.x - a.x, b.z - a.z).length())
	var total: float = lens[lens.size() - 1]
	var span: float = S_VAULT[0] - S_RUN0
	var u: float = clampf((s - S_RUN0) / span, 0.0, 1.0)
	var dist: float = total * trap(u, 0.12)
	var vmax: float = total / (span * (1.0 - 0.06))
	var spd: float = vmax * minf(1.0, u / 0.12)
	var pos := _along(pts, lens, dist)
	var dv: Vector3 = _along(pts, lens, minf(dist + 0.7, total)) - _along(pts, lens, maxf(dist - 0.7, 0.0))
	var stride: float = det.stride_m(1.3) if det != null else 2.4
	return {"pos": pos, "yaw": yaw_of(dv) if dv.length() > 0.01 else 0.0, "phase": dist / stride,
		"amount": 1.3 * clampf(spd / maxf(vmax, 0.1), 0.0, 1.0), "dist": dist, "length": total}


static func _along(pts: Array, lens: Array, dist: float) -> Vector3:
	for i in range(1, pts.size()):
		if dist <= float(lens[i]) or i == pts.size() - 1:
			var seg: float = maxf(float(lens[i]) - float(lens[i - 1]), 1e-4)
			var t: float = clampf((dist - float(lens[i - 1])) / seg, 0.0, 1.0)
			var p: Vector3 = (pts[i - 1] as Vector3).lerp(pts[i], t)
			return Vector3(p.x, 0.0, p.z)
	return pts[0]


## waypoints round the car (its pivot frame car_xf) from a to the left-door point g
static func _round_car(a: Vector3, g: Vector3, car_xf: Transform3D) -> Array:
	var inv: Transform3D = car_xf.affine_inverse()
	var ac: Vector3 = inv * a
	var gc: Vector3 = inv * g
	var out: Array = []
	var hw := 2.1
	var hl := 4.3
	if ac.x <= -hw:
		return out
	var side: float
	if absf(ac.z) > hl:
		side = signf(ac.z)
	else:
		side = 1.0 if (absf(ac.z - hl) + absf(gc.z - hl)) < (absf(ac.z + hl) + absf(gc.z + hl)) else -1.0
	if ac.x >= hw and absf(ac.z) <= hl:
		out.append(car_xf * Vector3(hw, 0.0, side * hl))
	out.append(car_xf * Vector3(-hw, 0.0, side * hl))
	return out


## The vault over the left door into the seat, u 0..1, in the frame of car_m (model -> parent).
## gm = the ground's height in model space; dir_p = his running direction (parent frame);
## run_phase = the run's phase at arrival. Poses the rig and returns its transform in the
## parent frame. At u = 1 the pose is exactly the speeder driver's rest pose.
func _vault(rig, u: float, car_m: Transform3D, gm: float, dir_p: Vector3, run_phase: float, wcfg: Dictionary, dcfg: Dictionary) -> Transform3D:
	# the root (feet point) in model space
	var A := Vector3(DRV_POS.x + 0.15, gm, DOOR_Z + 0.55)
	var P := Vector3(DRV_POS.x + 0.05, gm, DOOR_Z + 0.36)
	var S: Vector3 = DRV_POS
	var h: Vector3
	if u < 0.25:
		h = A.lerp(P, smoothstep(0.0, 0.25, u))
	else:
		h = P.lerp(S, smoothstep(0.25, 0.85, u))
	var base_y: float = lerpf(gm, S.y, smoothstep(0.25, 0.95, u))
	var hump: float = (DOOR_TOP + 0.38 - PersonRig.HIP_Y - lerpf(gm, S.y, 0.5)) * sin(PI * clampf((u - 0.25) / 0.6, 0.0, 1.0))
	h.y = base_y + maxf(hump, 0.0)
	# facing, model space
	var dm: Vector3 = car_m.basis.inverse() * dir_p
	var a0: float = atan2(dm.x, dm.z)
	var a: float = lerp_angle(a0, PI, smoothstep(0.0, 0.2, u))
	a = lerpf(PI + wrapf(a - PI, -PI, PI), 1.5 * PI, smoothstep(0.3, 0.8, u))
	var rig_m := Transform3D(Basis(Vector3.UP, a), h)
	# the pose
	rig.cfg = wcfg
	Poses.run(rig, run_phase, 1.3, 7.0)
	var k_run: Dictionary = Poses.snap(rig)
	Poses.plant(rig)
	var k_plant: Dictionary = Poses.snap(rig)
	Poses.tuck(rig)
	var k_tuck: Dictionary = Poses.snap(rig)
	rig.cfg = dcfg
	Players.sit(rig, 0.0)
	var k_seat: Dictionary = Poses.snap(rig)
	if u < 0.25:
		Poses.mix(rig, k_run, k_plant, smoothstep(0.0, 0.25, u))
	elif u < 0.6:
		Poses.mix(rig, k_plant, k_tuck, smoothstep(0.25, 0.55, u))
	else:
		Poses.mix(rig, k_tuck, k_seat, smoothstep(0.6, 0.95, u))
	if u < 0.25:
		rig.cfg = wcfg
		rig._skirt_walk(1.3 * (1.0 - smoothstep(0.0, 0.25, u)), 1.0)
	else:
		rig._update_skirt(Poses.hem_mix(Poses.hem_hang(wcfg), Poses.hem_seat(dcfg), smoothstep(0.25, 0.7, u)))
	rig.cfg = dcfg
	# hands: on the door top, then to the grips
	var inv: Transform3D = rig_m.affine_inverse()
	var w_door: float = smoothstep(0.06, 0.22, u) * (1.0 - smoothstep(0.7, 0.88, u))
	var w_grip: float = smoothstep(0.78, 1.0, u)
	for i in 2:
		var door := Vector3(DRV_POS.x + (0.3 if i == 0 else -0.3), DOOR_TOP + 0.03, SILL_Z)
		Poses.reach_w(rig, i, inv * door, 35.0, w_door)
		Poses.reach_w(rig, i, inv * (GRIPS[i] as Vector3), 20.0, w_grip)
	return car_m * rig_m


# ---- the house men ----

func _men(c, s: float) -> void:
	var car_h: Transform3D = c.hall_xf.affine_inverse() * c.car
	var g1: float = float(gate_s.get("G1", s_ignite))
	for j in men.size():
		var rig: Node3D = men[j]
		if s < S_APPEAR:
			rig.visible = false
			continue
		rig.visible = true
		var w: float = MEN_W[j]
		var r: float
		var amount := 0.0
		var phase := 0.0
		var facing: Vector3
		var down0: float = MEN_DOWN0[j]
		var down1: float = g1 - 0.2 - 0.15 * float(j)
		var stride: float = rig.stride_m(1.0)
		if s < S_APPEAR + 1.2:
			var u: float = (s - S_APPEAR) / 1.2
			r = lerpf(6.1, MEN_R_LAND[j], trap(u, 0.3))
			amount = 0.75 * trap_v(u, 0.3)
			phase = absf(6.1 - r) / stride
			facing = Stairs.NF
		elif s < down0:
			r = MEN_R_LAND[j]
			facing = _det_head - Stairs.sp(r, w)
		elif s < down1:
			var u2: float = (s - down0) / (down1 - down0)
			var tr: float = trap(u2, 0.12)
			r = lerpf(MEN_R_LAND[j], MEN_R_FOOT, tr)
			amount = trap_v(u2, 0.12)
			phase = 0.4 + absf(MEN_R_LAND[j] - r) * 1.2 / stride
			facing = Stairs.NF
		else:
			r = MEN_R_FOOT
			facing = car_h.origin - Stairs.sp(r, w)
		var foot: Vector3 = Stairs.sp(r, w)
		foot.y = ground(foot.x, foot.z)
		var yaw: float = yaw_of(Vector3(facing.x, 0.0, facing.z))
		var dive_s: float = s_launch + float(MEN_DIVE[j])
		if s >= dive_s:
			var ud: float = clampf((s - dive_s) / 0.8, 0.0, 1.0)
			# up the bottom steps and apart: the first man (nearer the car's line) across the
			# flight one way, the second the other way, so they never land on one another
			var up_f: Vector3 = Stairs.sp(1.0, w) - Stairs.sp(0.0, w)
			var across: Vector3 = Stairs.sp(0.0, w + 1.0) - Stairs.sp(0.0, w)
			up_f.y = 0.0
			across.y = 0.0
			var dir: Vector3 = (up_f.normalized() * 0.85 + across.normalized() * (-0.55 if j == 0 else 0.55)).normalized()
			var dyaw: float = yaw_of(dir)
			var p: Vector3 = foot + dir * 1.9 * smoothstep(0.0, 0.7, ud)
			var gy: float = ground(p.x, p.z)
			p.y = gy + 0.35 * sin(PI * clampf(ud / 0.55, 0.0, 1.0)) - (PersonRig.HIP_Y - 0.22) * smoothstep(0.4, 0.75, ud)
			# the push-off: from standing into the dive's flung arms over the first fifth
			Poses.stand(rig)
			var k_st: Dictionary = Poses.snap(rig)
			Poses.dive_body(rig, smoothstep(0.55, 0.95, ud))
			Poses.mix(rig, k_st, Poses.snap(rig), smoothstep(0.04, 0.34, ud))
			rig.transform = Poses.body_xf(p, lerp_angle(yaw, dyaw, smoothstep(0.0, 0.2, ud)), deg_to_rad(80.0) * smoothstep(0.0, 0.5, ud))
			continue
		rig.transform = Transform3D(Basis(Vector3.UP, yaw), foot)
		var gw: float = gate_w(s, "G1") + gate_w(s, "G2")
		if amount > 0.01:
			Poses.run(rig, phase, amount, 0.0)
		else:
			Poses.stand(rig, sin(TAU * float(c.idle) / 4.3 + float(j)) * gw)
		var inv: Transform3D = rig.transform.affine_inverse()
		var tgt: Vector3 = _focus(c)
		Poses.look_at(rig, inv * tgt, 1.0, deg_to_rad(70.0))
		if j == 0:
			var wp: float = smoothstep(4.5, 4.9, s) * (1.0 - smoothstep(6.0, 6.4, s))
			Poses.point_at(rig, 0, inv * _det_head, wp)


# ---- the five players ----

func _players(c, s: float) -> void:
	if players == null:
		return
	if s < 5.3:
		# theirs: the casino's own idle
		if not players.is_processing():
			for i in players.figures.size():
				var rg: Node3D = players.figures[i]["rig"]
				rg.get_parent().transform = players_rest[i]
				rg.cfg = players_cfg[i]
			players.set_process(true)
			players._pose_all(Sim.t)
		return
	players.set_process(false)
	var car_h: Transform3D = c.hall_xf.affine_inverse() * c.car
	var cover: float = smoothstep(E("takeoff") - 0.7, E("takeoff") - 0.25, s) * (1.0 - smoothstep(E("landing") + 0.5, E("landing") + 1.2, s))
	var gw: float = gate_w(s, "G2")
	for i in players.figures.size():
		var f: Dictionary = players.figures[i]
		var rig: Node3D = f["rig"]
		var holder: Node3D = rig.get_parent()
		var rest: Transform3D = players_rest[i]
		var fwd: Vector3 = rest.basis.z
		var t_r: float = s_ignite + 0.25 + 0.08 * float(i)
		var focus: Vector3 = _focus(c)
		if s < t_r:
			holder.transform = rest
			rig.cfg = players_cfg[i]
			players._pose(f, Sim.t)
			var wl: float = smoothstep(5.5, 6.1, s)
			Poses.look_at(rig, (holder.transform * rig.transform).affine_inverse() * focus, wl, deg_to_rad(80.0))
			continue
		var p0: Vector3 = rest.origin + fwd * 0.3
		var tgt: Vector3 = FLEE_TO[i]
		tgt.y = ground(tgt.x, tgt.z)
		var run_d: float = Vector2(tgt.x - p0.x, tgt.z - p0.z).length()
		var t_run: float = t_r + 0.4
		var dur: float = clampf(run_d / 3.0, 0.6, 1.1)
		var t_end: float = t_run + dur
		var run_yaw: float = yaw_of(tgt - p0)
		var table_yaw: float = yaw_of(fwd)
		if s < t_run:
			var k: float = smoothstep(t_r, t_run, s)
			holder.transform = rest
			rig.cfg = players_cfg[i]
			players._pose(f, Sim.t)
			var a: Dictionary = Poses.snap(rig)
			rig.cfg = players_walk[i]
			Poses.stand(rig)
			var b: Dictionary = Poses.snap(rig)
			Poses.mix(rig, a, b, k)
			rig.torso.rotation.x += deg_to_rad(18.0) * sin(PI * k)
			rig._update_skirt(Poses.hem_mix(Players.seat_hem(players_cfg[i]), Poses.hem_hang(players_walk[i]), k))
			holder.transform = Transform3D(Basis.IDENTITY, rest.origin + fwd * 0.3 * k) * Transform3D(rest.basis, Vector3.ZERO)
			Poses.look_at(rig, (holder.transform * rig.transform).affine_inverse() * car_h.origin, 0.8, deg_to_rad(80.0))
			continue
		rig.cfg = players_walk[i]
		if s < t_end:
			var u: float = (s - t_run) / dur
			var dist: float = run_d * trap(u, 0.2)
			var p: Vector3 = p0.lerp(tgt, dist / maxf(run_d, 0.01))
			p.y = ground(p.x, p.z)
			var yw: float = lerp_angle(table_yaw, run_yaw, smoothstep(0.0, 0.3, u))
			holder.transform = Transform3D(Basis(Vector3.UP, yw), p)
			Poses.run(rig, dist / rig.stride_m(1.15), 1.15 * trap_v(u, 0.2), 8.0)
			continue
		# crouched at the dais' rim, facing the car; hands over the hat while it flies over
		var kc: float = smoothstep(t_end, t_end + 0.35, s)
		var face: float = lerp_angle(run_yaw, yaw_of(car_h.origin - tgt), smoothstep(t_end, t_end + 0.5, s))
		holder.transform = Transform3D(Basis(Vector3.UP, face), tgt)
		var py: float = lerpf(PersonRig.HIP_Y, 0.4, kc) + 0.012 * sin(TAU * float(c.idle) / 3.1 + float(i)) * gw
		Poses.crouch(rig, py, 48.0 * kc, cover)
		Poses.look_at(rig, (holder.transform * rig.transform).affine_inverse() * (car_h.origin + Vector3(0.0, 0.5, 0.0)), 0.85 * (1.0 - cover), deg_to_rad(70.0))


# ---- the gambler and the balcony watchers (people.gd posed them from Sim.t already) ----

func _onlookers(c, s: float) -> void:
	if people == null:
		return
	var focus: Vector3 = _focus(c)
	var g: Node3D = people.gambler_rig
	if g != null:
		var w: float = smoothstep(6.9, 7.5, s)
		if w > 0.0:
			var sw0: float = -(g.shoulders[0] as Node3D).rotation.x
			g._set_arm(0, lerpf(sw0, deg_to_rad(14.0), w), deg_to_rad(lerpf(30.0, 22.0, w)), deg_to_rad(6.0))
			var inv: Transform3D = (people.gambler.transform * g.transform).affine_inverse()
			Poses.look_at(g, inv * focus, w, deg_to_rad(80.0), deg_to_rad(30.0))
	for wt in people.watchers:
		var rig: Node3D = wt[0]
		var ww: float = smoothstep(5.8, 6.8, s)
		var inv2: Transform3D = (rig.get_parent().transform * rig.transform).affine_inverse()
		Poses.look_at(rig, inv2 * focus, ww, deg_to_rad(65.0))


func _check(c, s: float) -> void:
	if _checked >= 3:
		return
	_checked += 1
	var worst := -INF
	var who := ""
	var rigs: Array = []
	if players != null:
		for f in players.figures:
			rigs.append(f["rig"])
	rigs.append_array(men)
	for rig in rigs:
		var g: Transform3D = (rig as Node3D).global_transform
		var pts := [Poses.neck_xf(rig) * Vector3(0.0, 0.22, 0.0)]
		for i in 2:
			pts.append((rig.elbows[i] as Node3D).global_transform * Vector3(0.0, -PersonRig.FOREARM - 0.08, 0.0))
		for k in pts.size():
			var p: Vector3 = (g * (pts[k] as Vector3)) if k == 0 else (pts[k] as Vector3)
			var ph: Vector3 = c.hall_xf.affine_inverse() * p
			if absf(ph.x) < 2.5 and ph.y > worst:
				worst = ph.y
				who = "%s %s" % [(rig as Node3D).get_parent().name, ["head", "hand R", "hand L"][k]]
	print("[cast] check s %.3f: highest head/hand within 2.5 m of the axis: y %.2f (%s)" % [s, worst, who])
	if player != null:
		print("[cast] check s %.3f: detective at %s visible %s, car (hall) %s, plinth %s" % [s, player.position, player.visible, (c.hall_xf.affine_inverse() * c.car).origin, has_plinth])


# =====================================================================================
# the driver in the car (both sets)
# =====================================================================================

func _driver(c, s: float) -> void:
	if car_rigs.is_empty():
		return
	var on: bool = s >= S_VAULT[1] and String(c.set_id) != "studio" and String(c.phase) == "script"
	var look_k := "city" if String(c.set_id) == "city" else "hall"
	for k in car_rigs:
		(car_rigs[k] as Node3D).visible = on and k == look_k
	if not on:
		return
	var rig: Node3D = car_rigs[look_k]
	var acc: Array = car_accel(s)
	var a_l: Vector3 = acc[0]
	var g_l: Vector3 = (acc[1] as Basis).inverse() * Vector3.DOWN
	var men_h: Vector3 = (men[0] as Node3D).position + Vector3(0.0, 1.6, 0.0) if men.size() > 0 else Vector3(-9.0, 1.6, -45.0)
	var car_h: Transform3D = c.hall_xf.affine_inverse() * c.car
	var men_rig: Vector3 = (car_h * mount * rig.transform).affine_inverse() * men_h
	_drive_pose(rig, s, float(c.idle), a_l, clampf(-g_l.z, 0.0, 1.0), men_rig, c.q)


## The seated driver: speeder/driver.gd's rest pose (players.gd sit at t 0, hands on the grips
## with the elbows out 20 deg), plus everything the ride adds, faded out before the hand-over.
func _drive_pose(rig, s: float, idle: float, a_l: Vector3, hang: float, glance_at: Vector3, q: Dictionary = {}) -> void:
	Players.sit(rig, 0.0)
	var live: float = 1.0 - smoothstep(E("handover") - 1.6, E("handover") - 0.4, s)
	var dz: Dictionary = dive_moves(s, q)
	var wdg: float = float(dz["dodge"])
	var w1: float = gate_w(s, "G1")
	var w2: float = gate_w(s, "G2")
	# breath: always a little, more while waiting
	var br: float = sin(TAU * s / 4.2) * 0.6 + sin(TAU * idle / 3.6) * (w1 + w2)
	rig.torso.rotation.x += deg_to_rad(1.2) * br * live
	# the ride: thrown sideways and back by the path's acceleration, hanging in the straps nose down
	var lat: float = clampf(a_l.x / 9.8, -1.5, 1.5)
	var lon: float = clampf(a_l.z / 9.8, -1.5, 1.5)
	rig.torso.rotation.z += deg_to_rad(-9.0) * lat * live * (1.0 - 0.85 * wdg)
	rig.torso.rotation.x += (deg_to_rad(8.0) * lon + deg_to_rad(20.0) * hang) * live
	rig.pelvis.position.z += 0.05 * hang * live
	rig.neck.rotation.x -= (deg_to_rad(5.0) * lon + deg_to_rad(28.0) * hang) * live
	rig.neck.rotation.z += deg_to_rad(5.0) * lat * live
	# the duck at the glass
	var g0: float = E("glass")
	var wd: float = smoothstep(g0 - 0.35, g0 - 0.08, s) * (1.0 - smoothstep(g0 + 0.45, g0 + 0.95, s))
	rig.torso.rotation.x += deg_to_rad(30.0) * wd
	rig.pelvis.position.y -= 0.05 * wd
	rig.neck.rotation.x += deg_to_rad(18.0) * wd
	# glances: at the stairs while waiting for F, back at the house men while waiting for W
	var gl: float = (0.5 - 0.5 * cos(TAU * idle / 6.5)) * w1 + (0.5 - 0.5 * cos(TAU * (idle + 2.0) / 5.5)) * w2
	gl = maxf(gl, 0.6 * smoothstep(S_VAULT[1] + 0.2, S_VAULT[1] + 0.6, s) * (1.0 - smoothstep(S_STARTER[0] - 0.2, S_STARTER[0] + 0.2, s)))
	Poses.look_at(rig, glance_at, gl, deg_to_rad(80.0), deg_to_rad(15.0))
	# the dive: the lean and the look toward the open side before each D, the pull at E, the jolt
	# of a missed tap (dive_moves)
	var wp: float = float(dz["pull"])
	var jl: float = float(dz["jolt_side"])
	var jf: float = float(dz["jolt_fwd"])
	rig.torso.rotation.z += deg_to_rad(27.0) * wdg + deg_to_rad(-16.0) * jl
	rig.torso.rotation.x += deg_to_rad(8.0) * wdg - deg_to_rad(16.0) * wp + deg_to_rad(16.0) * absf(jl) + deg_to_rad(18.0) * jf
	rig.torso.rotation.y += deg_to_rad(-10.0) * wdg
	rig.pelvis.position.y -= 0.035 * wp
	rig.pelvis.position.x += -0.03 * wdg + 0.04 * jl
	rig.neck.rotation.y = lerpf(rig.neck.rotation.y, deg_to_rad(-48.0), wdg)
	rig.neck.rotation.z += deg_to_rad(10.0) * wdg + deg_to_rad(14.0) * jl
	rig.neck.rotation.x += deg_to_rad(-6.0) * wdg + deg_to_rad(12.0) * wp - deg_to_rad(14.0) * jf + deg_to_rad(10.0) * absf(jl)
	# hands: the grips (the wheel turned by phi, pulled back at E); the right hand at the starter
	# before the engine; the left up at the glass
	var inv: Transform3D = (rig.transform as Transform3D).affine_inverse()
	var phi: float = float(dz["wheel"])
	for i in 2:
		Players.reach(rig, i, inv * grip_at(i, phi, wp), lerpf(20.0, 26.0, maxf(wp, wdg)))
	var g1: float = float(gate_s.get("G1", s_ignite))
	var ws: float = smoothstep(S_STARTER[0], S_STARTER[1], s) * (1.0 - smoothstep(g1 + 0.15, g1 + 0.6, s))
	if ws > 0.0:
		var press: float = 0.035 * smoothstep(g1, g1 + 0.08, s) * (1.0 - smoothstep(g1 + 0.12, g1 + 0.3, s))
		var tap: float = 0.012 * sin(TAU * idle / 0.8) * w1
		Poses.reach_w(rig, 0, inv * (STARTER + Vector3(-press - tap, 0.0, 0.0)), 18.0, ws)
	if wd > 0.0:
		Poses.reach_w(rig, 1, Poses.neck_xf(rig) * Vector3(0.06, 0.1, 0.24), 45.0, wd)


## the wheel (car.md: centre (0.784, 1.216, 0.44), r 0.224, tilted 28 deg, its top toward the
## driver): grip i (0 right, 1 left) with the wheel turned by phi (radians, + = to the right,
## clockwise as he sees it), pulled back toward him by pull (0..1) at the pull-out
const WHEEL_C := Vector3(0.784, 1.216, 0.44)
const WHEEL_R := 0.224
const WHEEL_UP := Vector3(0.4695, 0.8829, 0.0)

static func grip_at(i: int, phi: float, pull: float = 0.0) -> Vector3:
	var th: float = (PI if i == 0 else 0.0) + phi
	return WHEEL_C + WHEEL_R * (cos(th) * Vector3.BACK + sin(th) * WHEEL_UP) + Vector3(0.07, -0.03, 0.0) * pull


## The driver's moves in the dive, closed form in story s (q: the tap results):
##   dodge  0..1  the lean and the look toward the open side (his right, the car's +X): it builds
##                from the tap window's open to the dodge's start, holds through the slide, and
##                lets go 0.6 s after it is done (dodge 1 and dodge 2)
##   wheel  rad   the wheel turned right: a little with the lean, hard in the slide, back after
##   pull   0..1  E: from T4's window over the pull-out to the lowest point, the arms pulling back
##                and the body pressed into the seat
##   jolt_side / jolt_fwd   a missed tap's scrape: a shove that rings out in about a second
##                (T2 / T3 sideways at the pier heads, T4 forward at the soffit)
func dive_moves(s: float, q: Dictionary) -> Dictionary:
	var dodge := 0.0
	var wheel := 0.0
	for k in [["T2", "dodge1", "dodge1done"], ["T3", "dodge2", "dodge2done"]]:
		var d0: float = E(k[1])
		var d1: float = E(k[2])
		if d0 <= 0.0 or d1 <= d0:
			continue
		var tw: Vector2 = tap_s.get(k[0], Vector2(d0 - 0.6, d0 - 0.05))
		var s0: float = minf(tw.x, d0 - 0.25)
		var up: float = smoothstep(s0, d0, s)
		var down: float = 1.0 - smoothstep(d1, d1 + 0.6, s)
		var w: float = up * down
		dodge = maxf(dodge, w)
		var slide: float = sin(PI * clampf((s - d0) / (d1 - d0), 0.0, 1.0))
		wheel = maxf(wheel, deg_to_rad(18.0) * w + deg_to_rad(55.0) * slide)
	var pull := 0.0
	var p0: float = E("pullout")
	var lo: float = E("lowest")
	if p0 > 0.0:
		var t4: Vector2 = tap_s.get("T4", Vector2(p0 - 0.6, p0 - 0.05))
		pull = smoothstep(minf(t4.y, p0 - 0.15), p0 + 0.25, s) * (1.0 - smoothstep(lo, lo + 0.8, s))
	var js := 0.0
	var jf := 0.0
	for id in ["T2", "T3", "T4"]:
		var r = q.get(id, null)
		if not (r is Dictionary) or String((r as Dictionary).get("state", "")) != "miss":
			continue
		var sc: float = E("scrape" + String(id).to_lower())
		var u: float = s - sc
		if sc <= 0.0 or u < 0.0 or u > 1.4:
			continue
		var j: float = exp(-4.0 * u) * cos(TAU * 2.4 * u) * smoothstep(0.0, 0.04, u)
		if id == "T4":
			jf += j
		else:
			js += j
	return {"dodge": dodge, "wheel": wheel, "pull": pull, "jolt_side": js, "jolt_fwd": jf}


# =====================================================================================
# the terrace (city): tower/actors/terrace_people.gd's four figures
# =====================================================================================

func _find_terrace() -> void:
	if _terrace_looked or d.stage.city == null:
		return
	_terrace_looked = true
	for n in d.stage.city.find_children("terrace_figure_*", "", true, false):
		if n is Node3D and n.has_method("pose_walk"):
			terrace.append({"rig": n, "rest": (n as Node3D).transform})
	terrace.sort_custom(func(a, b): return String(a["rig"].name) < String(b["rig"].name))
	print("[cast] terrace figures found: %d" % terrace.size())


func _terrace_rest(t: Dictionary) -> void:
	var rig: Node3D = t["rig"]
	rig.transform = t["rest"]
	rig.pose_walk(0.0, 0.0, 0.0)


func _terrace(c, s: float) -> void:
	_find_terrace()
	if terrace.is_empty():
		return
	var g0: float = E("glass")
	for i in terrace.size():
		var t: Dictionary = terrace[i]
		var rig: Node3D = t["rig"]
		var rest: Transform3D = t["rest"]
		if s < g0 - 0.1:
			_terrace_rest(t)
			continue
		var par: Node3D = rig.get_parent()
		var car_l: Vector3 = par.global_transform.affine_inverse() * c.car.origin
		var yaw0: float = rest.basis.get_euler().y
		if i < 2:
			# the doorway pair throws itself aside, away from the car's line
			var u: float = clampf((s - (g0 - 0.02)) / 0.9, 0.0, 1.0)
			var side: float = signf(rest.origin.x) if absf(rest.origin.x) > 0.01 else (1.0 if i == 1 else -1.0)
			var dir := Vector3(side, 0.0, 0.35).normalized()
			if u <= 0.0:
				rig.transform = rest
				Poses.stand(rig)
				Poses.look_at(rig, rest.affine_inverse() * car_l, smoothstep(g0 - 0.1, g0 - 0.02, s), deg_to_rad(70.0))
				continue
			var p: Vector3 = rest.origin + dir * 1.3 * smoothstep(0.0, 0.7, u)
			p.y = rest.origin.y + 0.3 * sin(PI * clampf(u / 0.55, 0.0, 1.0)) - (PersonRig.HIP_Y - 0.22) * smoothstep(0.4, 0.75, u)
			Poses.dive_body(rig, smoothstep(0.55, 0.95, u))
			rig.transform = Poses.body_xf(p, lerp_angle(yaw0, yaw_of(dir), smoothstep(0.0, 0.2, u)), deg_to_rad(82.0) * smoothstep(0.08, 0.62, u))
		else:
			# the rail men turn to the burst, then duck as the car comes over the rail
			rig.transform = rest
			## the car passes over the doors 0.1 .. 0.4 story s after the glass (strip_terrace2): duck then
			var kd: float = smoothstep(g0 + 0.02, g0 + 0.22, s)
			if kd <= 0.0:
				Poses.stand(rig)
				Poses.look_at(rig, rest.affine_inverse() * car_l, smoothstep(g0 - 0.1, g0 + 0.15, s), deg_to_rad(80.0), deg_to_rad(25.0))
			else:
				var cover: float = smoothstep(g0 + 0.08, g0 + 0.3, s) * (1.0 - 0.5 * smoothstep(E("tip"), E("tip") + 0.6, s))
				Poses.crouch(rig, lerpf(PersonRig.HIP_Y, 0.44, kd), 50.0 * kd, cover)


# =====================================================================================
# the studio lineup (--gw-set=studio): the new poses side by side, x -15 .. 15 at z 0
# =====================================================================================
## index: pose
##  0 seated with cards   1 seated, looking up at the stairs   2 rising, chair kicked back
##  3..5 the run at phase 0 / 0.33 / 0.66   6..8 the vault at u 0.15 / 0.45 / 0.8 (door stand-in)
##  9 at the wheel (the speeder's rest pose)   10 leaning (1.2 g sideways, braking)   11 ducking at the glass
##  12 house man pointing   13 player diving aside (mid-air)   14 player crouched, hands on the hat
##  15 a terrace figure lying where she fell
const STUDIO_X0 := -15.0
const STUDIO_DX := 2.0

func _build_studio() -> void:
	var st: Node3D = d.stage.studio
	var hall_walk: Dictionary = DET_HALL.duplicate()
	hall_walk["mocap"] = true
	hall_walk["stride"] = 0.92
	hall_walk["arm_swing"] = 9.0
	hall_walk["lean"] = 3.0
	hall_walk["toe_off"] = 20.0
	hall_walk["head_pitch"] = 16.0
	var hall_sit: Dictionary = hall_walk.duplicate()
	for key in ["thigh_fwd", "knee_flex", "hem_front"]:
		hall_sit[key] = Players.SIT[key]
	hall_sit["seat_h"] = Players.SEAT_TOP + Players.HIP_UP - 0.07
	hall_sit["lean"] = 6.0
	hall_sit["head_pitch"] = 12.0
	hall_sit["hem_back"] = Players.SIT["hem_back"]
	hall_sit["hem_side"] = 0.25
	var drv: Dictionary = _drv_cfg(DET_HALL, false)
	var player_walk: Dictionary = (Players.CAST[1]["cfg"] as Dictionary).duplicate()
	for k in ["rx_coat", "rx_hat", "rx_skin", "rx_legs", "fog"]:
		player_walk[k] = 0.0
	player_walk["mocap"] = true
	player_walk["hat_on"] = false
	var woman: Dictionary = {"coat": "#17141a", "trousers": "#17141a", "shoes": "#0c0b0a", "skin": "#3a312c", "hand": "#3a312c",
		"hair": "#0d0a09", "hat_on": false, "legs_w": 1.0, "torso_w": 0.86, "torso_f": 0.92,
		"hem_front": 0.24, "hem_back": 0.26, "hem_side": 0.27, "rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0}
	for k in 16:
		var cfg: Dictionary
		if k <= 2:
			cfg = hall_sit.duplicate() if k < 2 else hall_walk.duplicate()
		elif k <= 8:
			cfg = hall_walk.duplicate()
		elif k <= 11:
			cfg = drv.duplicate()
		elif k == 12:
			cfg = MAN_CFG.duplicate()
		elif k <= 14:
			cfg = player_walk.duplicate()
		else:
			cfg = woman.duplicate()
		var rig: Node3D = PersonRig.new()
		rig.name = "Lineup%02d" % k
		rig.setup(d.world, cfg)
		st.add_child(rig)
		var x: float = STUDIO_X0 + STUDIO_DX * float(k)
		var fig := {"rig": rig, "k": k, "x": x, "walk": hall_walk, "sit": hall_sit, "drv": drv}
		if k <= 2:
			var holder := Transform3D(Basis(Vector3.UP, deg_to_rad(35.0)), Vector3(x, 0.0, 0.0))
			var off := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, Players.HIP_BACK))
			var ch := _make_chair(st, "LineupChair%d" % k)
			var kk: float = 1.0 if k == 2 else 0.0
			ch.transform = holder * off.affine_inverse() * Transform3D(Basis(Vector3.UP, deg_to_rad(-38.0) * kk), Vector3(-0.38 * kk, 0.0, 0.7 * kk))
			fig["holder"] = holder
			if k == 0:
				_make_cards(rig)
		if k >= 6 and k <= 11:
			var car_m := Transform3D(Basis(Vector3.UP, deg_to_rad(-30.0)), Vector3(x - 1.17 * cos(deg_to_rad(30.0)), 0.12, -0.6))
			if k <= 8:
				car_m = Transform3D(Basis(Vector3.UP, deg_to_rad(70.0)), Vector3(x - 1.0, 0.12, 0.4))
			fig["car_m"] = car_m
			_make_car_bits(st, car_m, "LineupCar%d" % k, k >= 9)
		studio_figs.append(fig)
	_pose_studio()
	print("[cast] studio lineup: %d figures at x %.0f .. %.0f" % [studio_figs.size(), STUDIO_X0, STUDIO_X0 + STUDIO_DX * 15.0])


## stand-ins for the car's door, seat and wheel rim in model space (until the hero car)
func _make_car_bits(parent: Node3D, car_m: Transform3D, nm: String, seat: bool) -> void:
	var n := Node3D.new()
	n.name = nm
	parent.add_child(n)
	n.transform = car_m
	var b = d.world.new_builder(n, "cast_carbits")
	b.fog = 0.0
	b.light = 0.0
	b.view_origin = Vector3(4.0, 3.0, 14.0)
	var body := K.SF("#142528", "#101617", "#344d53", "#0d141a")
	b.box(Vector3(DRV_POS.x - 1.1, -0.12, DOOR_Z - 0.08), Vector3(DRV_POS.x + 0.9, DOOR_TOP, DOOR_Z), body)
	b.box(Vector3(DRV_POS.x - 1.1, DOOR_TOP - 0.03, DOOR_Z - 0.09), Vector3(DRV_POS.x + 0.9, DOOR_TOP, DOOR_Z + 0.01), K.S("#c58557"))
	if seat:
		b.box(Vector3(DRV_POS.x - 0.15, 0.3, DRV_POS.z - 0.26), Vector3(DRV_POS.x + 0.35, 0.45, DRV_POS.z + 0.26), K.S("#19252d"))
		b.box(Vector3(DRV_POS.x + 0.3, 0.3, DRV_POS.z - 0.26), Vector3(DRV_POS.x + 0.45, 1.15, DRV_POS.z + 0.26), K.S("#19252d"))
		b.box(Vector3(0.74, 1.17, 0.12), Vector3(0.8, 1.24, 0.76), K.S("#283840"))
	b.commit()


func _pose_studio() -> void:
	for fig in studio_figs:
		var rig: Node3D = fig["rig"]
		var k: int = fig["k"]
		var x: float = fig["x"]
		match k:
			0, 1:
				var holder: Transform3D = fig["holder"]
				rig.transform = holder
				rig.cfg = fig["sit"]
				Players.sit(rig, 0.0)
				var look: float = 1.0 if k == 1 else 0.0
				rig.neck.rotation.x += deg_to_rad(16.0) * (1.0 - look)
				Poses.look_at(rig, holder.affine_inverse() * Vector3(x - 8.0, 5.2, 3.0), look, deg_to_rad(80.0), deg_to_rad(28.0))
				var edge: float = Players.edge_dist(CP.PLAYER_CHAIR)
				var hold := [Vector3(-0.07, 1.04, 0.31), Vector3(0.09, 1.0, 0.29)]
				for i in 2:
					var p: Vector3 = hold[i] if k == 0 else Players.hand_rest(i, edge)
					Players.reach(rig, i, p, 22.0 if k == 0 else 42.0)
			2:
				var holder2: Transform3D = fig["holder"]
				rig.cfg = fig["sit"]
				Players.sit(rig, 0.0)
				var a: Dictionary = Poses.snap(rig)
				rig.cfg = fig["walk"]
				Poses.stand(rig)
				var b: Dictionary = Poses.snap(rig)
				var kk := 0.55
				Poses.mix(rig, a, b, kk)
				rig.torso.rotation.x += deg_to_rad(22.0) * sin(PI * kk)
				rig._update_skirt(Poses.hem_mix(Poses.hem_seat(fig["sit"]), Poses.hem_hang(fig["walk"]), kk))
				rig.transform = Transform3D(holder2.basis, holder2.origin + holder2.basis.z * FOOT_FWD * kk)
			3, 4, 5:
				rig.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(80.0)), Vector3(x, 0.0, 0.0))
				Poses.run(rig, [0.0, 0.33, 0.66][k - 3], 1.3, 7.8)
			6, 7, 8:
				var car_m: Transform3D = fig["car_m"]
				var dir := Vector3(-1.0, 0.0, -0.4).normalized()
				rig.transform = _vault(rig, [0.15, 0.45, 0.8][k - 6], car_m, -0.12, dir, 0.4, fig["walk"], fig["drv"])
			9, 10, 11:
				var car_m2: Transform3D = fig["car_m"]
				rig.transform = car_m2 * Transform3D(Basis(Vector3.UP, -PI * 0.5), DRV_POS)
				var acc := Vector3(11.0, 0.0, 6.0) if k == 10 else Vector3.ZERO
				var s_at: float = E("glass") if k == 11 else 14.0
				_drive_pose(rig, s_at, 0.0, acc, 0.0, Vector3(0.0, 1.6, 4.0))
			12:
				var bx := Transform3D(Basis(Vector3.UP, deg_to_rad(-60.0)), Vector3(x, 0.0, 0.0))
				rig.transform = bx
				Poses.stand(rig)
				var tgt: Vector3 = bx.affine_inverse() * Vector3(x - 6.0, 0.6, 5.0)
				Poses.look_at(rig, tgt, 1.0)
				Poses.point_at(rig, 0, tgt, 1.0)
			13:
				Poses.dive_body(rig, 0.0)
				rig.transform = Poses.body_xf(Vector3(x, 0.35, 0.0), deg_to_rad(-90.0), deg_to_rad(55.0))
			14:
				rig.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), Vector3(x, 0.0, 0.0))
				Poses.crouch(rig, 0.4, 48.0, 1.0)
			15:
				Poses.dive_body(rig, 1.0)
				rig.transform = Poses.body_xf(Vector3(x, -(PersonRig.HIP_Y - 0.22), 0.0), deg_to_rad(-80.0), deg_to_rad(82.0))
