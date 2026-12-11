extends RefCounted
## THE PLAN of scene "gardens": THE GARDENS, a walkable stepped garden mountain off the city grid.
## Statics only:   const Plan = preload("res://gardens/plan.gd")
##
## THE LOADER (gardens/DESIGN.md section 1.2). The mountain is not worked out here: the concept
## model (gardens/concepts/spiral2_model.py) is the only place where its geometry is made, and
## gardens/tools/export_plan.py writes it to gardens/data/plan_<preset>.json (format:
## gardens/data/README.md). This file is the only GDScript that reads that JSON. Every number of
## the mountain comes from it; nothing here may depend on today's counts, sizes or positions.
##
##   ok()          main thread only: parses the file on the first call and again when its
##                 modification time changed; false (one push_error) when the file is missing,
##                 does not parse, has the wrong format or was made for other layer heights.
##                 Every Gardens region and actor calls it first and builds nothing when false.
##   data()        the cached parse (no file check). Workers get it as ctx.data and use only the
##                 *_d(data, ...) forms below, never the cached statics.
##   frame         P, AR, out_n, walk_n, lv, edge, foot, is_street, rect_pts (+ *_d forms)
##   tables        items, by_id, table, hall, halt, crown (+ *_d forms)
##   game          pieces, owned, light_units, walk_floors, walk_edges, soffits, barriers,
##                 private_ledges, camera_shells: what the key "game" holds (written by
##                 gardens/tools/plan_game.py); a missing table is an empty Array
##   variety       seed(id, salt)
##   rows          rows(key) / rows_d(d, key): a large table as a PackedFloat32Array with a column map
##                 (see "rows" at the end of this file); col, row_f, row_text, code, row (the
##                 Dictionary view of one row), rows_from_items, packed_keys, plan_form
##
## THE PACK (DESIGN.md 15.2, gardens/tools/plan_pack.py). Beside plan_PRESET.json the tool writes
## plan_PRESET.pack.json (everything small) and plan_PRESET.bin (the large tables as float32 rows).
## ok() reads the pack when it is there and fresh, else the full JSON, and its log line says which.
## On a packed plan the old Array forms (items("cells"), barriers(), ...) still work, the slow way:
## built once on the main thread from the rows (logged), on every call in a worker.
## --gardens-data=DIR reads the plan files from DIR instead of gardens/data/.
##
## AXES (the model's, which are the game's): x east, z SOUTH, y world height, origin at the
## plinth centre. Never flip z. A plan rect is [x0, x1, z0, z1]. JSON integers arrive as floats:
## cast with int(). On face f ("S", "W", "N", "E", or 0..3 in that order) a runs along the walking
## direction and r is the distance out from the centre.
##
## Game args: --gardens-preset=compact|mid|broad (default mid), --gardens-railway=0|1 (default:
## the data's railway.default), --gardens-shade=K (the tone factor, see tone()).
##
## TONE (gardens/DESIGN.md 15.1): the Gardens tone their own colours, each ONCE with
## toned(c, tone()) before it is used, once the open world's entry for the Gardens says
## "tone": 1.0 (then building.gd never runs its per-vertex tone loop on them). While the entry
## does not say so, host_tone() is the open world's 0.7 and building.gd tones b.surf itself: a
## region then leaves its b.surf colours alone and tones only its own meshes (the hall skies).
##
## KEPT FOR THE LAB (gardens/lab/, kit.gd, terrace.gd, glasshall.gd, flora.gd) until milestone M6:
## ground_y(), layer_y(), base_y(), summit_y() and the palette constants. gardens/fly_cam.gd sizes
## its home pose from roof_y() and BASE, which follow the loaded plan.

const OpenPlan = preload("res://openworld/plan.gd")

const DATA_DIR := "res://gardens/data/"
const PRESETS := ["compact", "mid", "broad"]
const FORMAT := 1
## The packed form (gardens/tools/plan_pack.py, DESIGN.md 15.2): plan_PRESET.pack.json + plan_PRESET.bin
const PACK_FORMAT := 1
const PACK_MAGIC := "GDNPACK1"   ## the first 8 bytes of the .bin; the next 8 are the header's bin_token
const ROWS_KEY := "_rows"         ## data()[ROWS_KEY]: {table key: row table} of a plan read from the pack
## A text field that also gets a bit-mask column: [its name, the letters in bit order] (plan_pack.py DERIVED)
const DERIVED := {"skip": ["skip_mask", "bnsew"]}
const JSON_DP := 4                ## decimals of the full JSON's floats (gardens/data/README.md)
const LAYER_TOL := 0.01        ## m: the data's layer heights must match OpenPlan.layer_y() this close
const SITE_TOL := 1.0          ## m: the open world's building node stands this close to GARDENS_AT
const FACES := ["S", "W", "N", "E"]   ## face index order of the int form of f (the data's order)
const BASE_LAYER := 1          ## L2 (index into OpenPlan.layer_y): base_y()
const SUMMIT_LAYER := 7        ## L8: summit_y()

## The open world's tone for the Gardens (building.gd's TONE, the other buildings' factor).
const OPEN_WORLD_TONE := 0.70
## building.gd _tone's four constants, copied by value (openworld/lots/buildings/building.gd
## TONE_LO, TONE_HI, WARM_LO, WARM_HI): linear luma below TONE_LO gets the full factor, above
## TONE_HI none; a warm cast (linear r - b) from WARM_LO to WARM_HI keeps its value.
const TONE_LO := 0.06
const TONE_HI := 0.2
const WARM_LO := 0.006
const WARM_HI := 0.03

## The widest side of the plinth (footprint.base_m) once a plan is loaded, else 0. Read by
## gardens/fly_cam.gd for its home pose (a static var, so that it follows the data).
static var BASE := 0.0

# -------------------------------------------------------------------------------------------
# palette, measured on the owner's reference (gardens/concepts/README.md section 5).
# There is NO fog in the stand-alone scene, so these are the colours on screen there.

## warm-grey concrete
const CONC_SHADE := Color("#2c3337")       ## camera-facing concrete in shade (most of the building)
const CONC_SHADE_LO := Color("#21272d")    ## the same, low down / turned away
const CONC_SLATE := Color("#263037")       ## slate, in shade
const CONC_LIT_LO := Color("#454546")      ## lit side, low
const CONC_LIT := Color("#53504f")         ## lit side and battered faces
const CONC_LIT_HI := Color("#5b5754")      ## lit side, high
const CONC_WASH := Color("#6e5e50")        ## concrete washed by lamps
const CONC_WASH_DIM := Color("#5a5049")
const DEEP := Color("#10191e")             ## walls far below the lights; faces looking up / down

## foliage
const LEAF_SHADOW := Color("#252c1f")
const LEAF_SHADOW_2 := Color("#2c3221")
const LEAF_MID := Color("#343924")
const LEAF_UP := Color("#494b27")
const LEAF_UP_2 := Color("#636129")
const LEAF_HI := Color("#867f2d")
const LEAF_BACK := Color("#1f2726")        ## fronds against the light

## warm light (amber only as light)
const WARM_DIM := Color("#825c37")
const WARM_MID := Color("#ab7442")
const WARM := Color("#e59949")
const HOT := Color("#eba04c")
const HOT_CORE := Color("#fcd16f")
const SHOP := Color("#dd873f")
const GLASS_GLOW := Color("#a57844")

## red: never stone
const AWNING := Color("#6a3d39")           ## maroon awnings
const FLOWER := Color("#904846")
const FLOWER_DIM := Color("#553127")

## haze (open world; for reference)
const HAZE_CANYON := Color("#3d5361")
const HAZE_FAR := Color("#21323e")

# -------------------------------------------------------------------------------------------
# the cache (main thread only; a live script reload resets it, and ok() parses again)

static var _data: Dictionary = {}
static var _path := ""
static var _bad := ""          ## why the cached file was refused ("" = parsed and in format)
static var _said := ""         ## the last refusal pushed as an error (each refusal once)
static var _index: Dictionary = {}   ## table key -> {id: item}, built by by_id() on first use
static var _stamp := ""        ## modification times of the full file, the pack header and the rows file
static var _form := ""         ## "pack" or "json": what the cached plan was read from
static var _pack_why := ""     ## why the pack was not used ("" when it was)
static var _mat: Dictionary = {}     ## main thread: packed table key -> its Array of Dictionaries (the slow way)
static var _conv: Dictionary = {}    ## main thread: JSON table key -> its rows (converted on first use)
static var _site_frame := -1   ## process frame of the cached site offset
static var _site := Vector3.ZERO
static var _site_warned := false

# -------------------------------------------------------------------------------------------
# heights (kept for the lab)

static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## L2, the old stand-in's foot (the real plinth top is the data's plinth.y1, also L2).
static func base_y() -> float:
	return OpenPlan.layer_y(BASE_LAYER)


## L8, the summit platform.
static func summit_y() -> float:
	return OpenPlan.layer_y(SUMMIT_LAYER)


## The top of the mountain for fly_cam.gd's home pose: the highest of the guild hall's roof and
## the sign's top in the loaded plan (it loads the plan if needed), else the summit (L8).
static func roof_y() -> float:
	var top := summit_y()
	if not ok():
		return top
	var t = crown().get("temple", null)
	if t is Dictionary and t.get("y1", null) != null:
		top = maxf(top, float(t["y1"]))
	for sg in items("signs"):
		if sg is Dictionary and sg.get("lines", null) is Array:
			for ln in sg["lines"]:
				if ln is Dictionary and ln.get("y", null) is Array and ln["y"].size() == 2:
					top = maxf(top, float(ln["y"][1]))
	return top

# -------------------------------------------------------------------------------------------
# tone (DESIGN.md 15.1)

## The tone factor of every Gardens colour: --gardens-shade=K if given; else OPEN_WORLD_TONE when
## the open world hosts the Gardens (the test site_offset() uses), else 1.0 (stand-alone).
## Main thread only.
static func tone() -> float:
	var a := _arg("gardens-shade", "")
	if a != "" and a.is_valid_float():
		return clampf(float(a), 0.0, 1.0)
	return OPEN_WORLD_TONE if hosted() else 1.0


## True when the scene is built by the open world (a node named "gardens" stands within SITE_TOL
## of OpenPlan.GARDENS_AT). Main thread only.
static func hosted() -> bool:
	return _host() != null


## The factor the open world's building.gd itself applies to the Gardens' mesh "surfaces" (its
## per-vertex loop runs when this is not 1.0): the hosting building node's "tone", 1.0 when not
## hosted. Until the Gardens' entry in openworld/lots/handbuilt.gd says "tone": 1.0 this is the
## open world's 0.7, and a region that fills b.surf must then not tone its colours a second time.
static func host_tone() -> float:
	var n := _host()
	if n == null:
		return 1.0
	var t = n.get("tone")
	return float(t) if t is float or t is int else 1.0


static func _host() -> Node3D:
	var k := (OpenPlan as Script).get_script_constant_map()
	if not k.has("GARDENS_AT"):
		return null
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var n := tree.root.find_child("gardens", true, false) as Node3D
	if n != null and n.is_inside_tree() and n.global_position.distance_to(k["GARDENS_AT"]) <= SITE_TOL:
		return n
	return null


## One colour toned by factor k as building.gd's _tone tones b.surf (in linear light: dark
## colours times k, bright and warm ones kept; alpha, the fog weight, untouched). Pure.
static func toned(c: Color, k: float) -> Color:
	if is_equal_approx(k, 1.0):
		return c
	var l := c.srgb_to_linear()
	var luma := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var warm := smoothstep(WARM_LO, WARM_HI, l.r - l.b)
	var f := lerpf(k, 1.0, maxf(smoothstep(TONE_LO, TONE_HI, luma), warm))
	var o := Color(l.r * f, l.g * f, l.b * f).linear_to_srgb()
	return Color(o.r, o.g, o.b, c.a)

# -------------------------------------------------------------------------------------------
# game args

## --gardens-preset=compact|mid|broad, default "mid" (an unknown name falls back to mid).
static func preset() -> String:
	var p := _arg("gardens-preset", "mid")
	return p if PRESETS.has(p) else "mid"


## --gardens-railway=0|1, else the data's railway.default (false before the data is loaded).
static func railway() -> bool:
	return railway_d(_data)


static func railway_d(d: Dictionary) -> bool:
	var a := _arg("gardens-railway", "")
	if a != "":
		return a != "0"
	return bool(table_d(d, "railway").get("default", false))


static func _arg(key: String, def: String) -> String:
	var pre := "--" + key + "="
	for a in OS.get_cmdline_user_args():
		if a.begins_with(pre):
			return a.substr(pre.length())
	return def


## --gardens-data=DIR: the folder of the plan files, default DATA_DIR (gardens/data/). DIR may be a
## res:// path or an absolute one (tests of a new export pass the export's folder).
static func data_dir() -> String:
	var d := _arg("gardens-data", "").replace("\\", "/")
	if d == "":
		return DATA_DIR
	return d if d.ends_with("/") else d + "/"


## The full file DIR/plan_PRESET.json (the source; the Python checks read it).
static func data_path() -> String:
	return data_dir() + "plan_%s.json" % preset()


## The packed form beside it (gardens/tools/plan_pack.py): the header (everything small) ...
static func pack_path() -> String:
	return data_dir() + "plan_%s.pack.json" % preset()


## ... and the rows of the large tables (little-endian float32).
static func bin_path() -> String:
	return data_dir() + "plan_%s.bin" % preset()

# -------------------------------------------------------------------------------------------
# loading

## Main thread only. True when the plan of preset() is loaded, in format and made for the game's
## layer heights. Loads on the first call and when the modification time of the full file, the pack
## header or the rows file changed: the pack when it is there and fresh (made from the full file as
## it is now), else the full JSON. Prints "[gardens] plan PRESET loaded in N ms (FORM: bytes ...)".
## On a refusal: one push_error per new reason, false, and the Gardens build nothing.
static func ok() -> bool:
	var path := data_path()
	var pj := pack_path()
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(pj):
		_data = {}
		_path = ""
		return _refuse("plan file %s is missing (run python gardens/tools/export_plan.py --preset all --verify)" % path)
	var st := _stamp_of([path, pj, bin_path()])
	if path != _path or st != _stamp:
		_load(path, st)
	if _bad != "":
		return _refuse(_bad)
	var lay := check_layers()
	if not lay.is_empty():
		return _refuse("plan %s was made for other layer heights (%s); re-export it" % [preset(), "; ".join(lay)])
	_said = ""
	return true


static func _stamp_of(paths: Array) -> String:
	var s := ""
	for p in paths:
		s += "%d|" % (int(FileAccess.get_modified_time(p)) if FileAccess.file_exists(p) else -1)
	return s


static func _load(path: String, stamp: String) -> void:
	_path = path
	_stamp = stamp
	_data = {}
	_index = {}
	_mat = {}
	_conv = {}
	_bad = ""
	_form = ""
	_pack_why = "no pack beside it"
	var t0 := Time.get_ticks_usec()
	# us: read and parse of the JSON text(s), rows = cutting the .bin into tables; bytes per file
	var tm := {"read": 0, "parse": 0, "rows": 0, "header": 0, "bin": 0, "full": -1, "tables": 0}
	var d: Dictionary = {}
	if FileAccess.file_exists(pack_path()):
		d = _read_pack(path, tm)
	if not d.is_empty():
		_form = "pack"
	else:
		if not FileAccess.file_exists(path):
			_bad = "plan file %s is missing and its pack is not usable (%s)" % [path, _pack_why]
			return
		d = _read_json(path, tm)
		if d.is_empty():
			return
		_form = "json"
	var fmt := int(table_d(d, "about").get("format", -1))
	if fmt != FORMAT:
		_bad = "plan file %s has format %d, this loader reads format %d" % [path, fmt, FORMAT]
		return
	_data = d
	BASE = 0.0
	var bm = table_d(d, "footprint").get("base_m", null)
	if bm is Array:
		for v in bm:
			BASE = maxf(BASE, float(v))
	var ms := roundi(float(Time.get_ticks_usec() - t0) / 1000.0)
	var what := ""
	if _form == "pack":
		what = "pack: header %d bytes + rows %d bytes, %d tables as rows; full file %s" % [int(tm["header"]), int(tm["bin"]), int(tm["tables"]),
			("%d bytes, not parsed" % int(tm["full"])) if int(tm["full"]) >= 0 else "missing, the pack not checked against it"]
	else:
		what = "full JSON: %d bytes; pack not used: %s" % [int(tm["full"]), _pack_why]
	print("[gardens] plan %s loaded in %d ms (%s)" % [preset(), ms, what])
	print("[gardens] plan %s: read %.1f ms, parse %.1f ms, rows %.1f ms, %d top-level tables, game tables %s, from %s" % [
		preset(), float(tm["read"]) / 1000.0, float(tm["parse"]) / 1000.0, float(tm["rows"]) / 1000.0, d.size(),
		str(table_d(d, "game").keys()), data_dir()])
	if _arg("gardens-rows-test", "") == "1":
		_rows_selftest()


## --gardens-rows-test=1 (a check, off by default; it runs after the load line, so the load time is
## not touched, but the slow-way lists it builds make later items() calls free). For every large
## table one line: form, size, the sum of every finite value (compare with plan_pack.py's numbers),
## the times of rows() and items(), and in how many rows row() equals items(); then one line from a
## worker thread (rows_d, row, items_d, owned_d on data()).
static func _rows_selftest() -> void:
	for k in ["cells", "exposed", "band_pieces", "well_pieces", "barriers"]:
		var t0 := Time.get_ticks_usec()
		var t := rows(k)
		var t1 := Time.get_ticks_usec()
		var n := int(t.get("n", 0))
		if n == 0:
			print("[gardens] rows test %s: no such table" % k)
			continue
		var f: PackedFloat32Array = t["f"]
		var w := int(t["w"])
		var s := 0.0
		for v in f:
			if not is_nan(v):
				s += v
		var t2 := Time.get_ticks_usec()
		var arr := items(k)
		var t3 := Time.get_ticks_usec()
		var same := 0
		var worst := 0.0
		for i in mini(n, arr.size()):
			var dv := _diff(row(t, i), arr[i])
			if dv == 0.0:
				same += 1
			worst = maxf(worst, dv)
		var extra := ""
		var kc := code(t, "kind", "flight")
		if kc >= 0:
			var nf := 0
			var c := col(t, "kind")
			for i in n:
				if f[i * w + c] == float(kc):
					nf += 1
			extra = ", flights %d" % nf
		print("[gardens] rows test %s: form %s, %d rows x %d, sum %.3f%s; rows() %.2f ms, sum %.2f ms, items() %.1f ms (%d items); row() equal to items() in %d of %d rows, largest difference %.7f" % [
			k, String(t["form"]), n, w, s, extra, float(t1 - t0) / 1000.0, float(t2 - t1) / 1000.0, float(t3 - t2) / 1000.0,
			arr.size(), same, n, worst])
	var res := {}
	var task := WorkerThreadPool.add_task(Callable(load("res://gardens/plan.gd"), "_worker_probe").bind(_data, res))
	WorkerThreadPool.wait_for_task_completion(task)
	print("[gardens] rows test in a worker: %s" % str(res))


## The worker half of _rows_selftest: only the *_d forms on the data Dictionary.
static func _worker_probe(d: Dictionary, res: Dictionary) -> void:
	res["main_thread"] = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var t0 := Time.get_ticks_usec()
	var t := rows_d(d, "cells")
	res["cells"] = "%s %d rows, rows_d %.2f ms" % [String(t.get("form", "")), int(t.get("n", 0)), float(Time.get_ticks_usec() - t0) / 1000.0]
	res["cells_row0"] = row(t, 0)
	var t1 := Time.get_ticks_usec()
	var nb := items_d(d, "barriers").size()
	res["barriers"] = "items_d %d in %.1f ms" % [nb, float(Time.get_ticks_usec() - t1) / 1000.0]
	# owned_d on a large table, with a made-up piece owning cells 0, 1 and the last one
	var nc := int(t.get("n", 0))
	if nc > 2:
		var t2 := Time.get_ticks_usec()
		var ow := owned_d(d, {"owns": {"cells": [0, 1, nc - 1]}}, "cells")
		var ms := float(Time.get_ticks_usec() - t2) / 1000.0
		var good := ow.size() == 3 and _diff(ow[0], row(t, 0)) == 0.0 and _diff(ow[2], row(t, nc - 1)) == 0.0
		res["owned"] = "owned_d(cells 0, 1, %d) %d items in %.2f ms, equal to row(): %s" % [nc - 1, ow.size(), ms, good]


## The largest difference between two values of the JSON's kinds (numbers, texts, bools, lists,
## Dictionaries); INF when their structure differs.
static func _diff(a, b) -> float:
	if (a is float or a is int) and (b is float or b is int):
		return absf(float(a) - float(b))
	if a is Array and b is Array:
		if a.size() != b.size():
			return INF
		var m := 0.0
		for i in a.size():
			m = maxf(m, _diff(a[i], b[i]))
		return m
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return INF
		var m := 0.0
		for key in a:
			if not b.has(key):
				return INF
			m = maxf(m, _diff(a[key], b[key]))
		return m
	if typeof(a) != typeof(b):
		return INF
	return 0.0 if a == b else INF


## The full JSON as a Dictionary; {} with _bad set when it cannot be read. Adds its times to tm.
static func _read_json(path: String, tm: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		_bad = "plan file %s could not be opened (%s)" % [path, error_string(FileAccess.get_open_error())]
		return {}
	tm["full"] = fa.get_length()
	var text := fa.get_as_text()
	fa.close()
	var t1 := Time.get_ticks_usec()
	var json := JSON.new()
	var err := json.parse(text)
	var t2 := Time.get_ticks_usec()
	tm["read"] = int(tm["read"]) + (t1 - t0)
	tm["parse"] = int(tm["parse"]) + (t2 - t1)
	if err != OK or not (json.data is Dictionary):
		_bad = "plan file %s does not parse: line %d, %s" % [path, json.get_error_line(), json.get_error_message()]
		return {}
	return json.data


## The pack as the data Dictionary (its header's tables as row tables under ROWS_KEY); {} with
## _pack_why set when it is missing, stale or broken (then the full JSON is read instead).
static func _read_pack(path: String, tm: Dictionary) -> Dictionary:
	_pack_why = ""
	var t0 := Time.get_ticks_usec()
	var fa := FileAccess.open(pack_path(), FileAccess.READ)
	if fa == null:
		_pack_why = "its header could not be opened (%s)" % error_string(FileAccess.get_open_error())
		return {}
	tm["header"] = fa.get_length()
	var text := fa.get_as_text()
	fa.close()
	var t1 := Time.get_ticks_usec()
	var json := JSON.new()
	var err := json.parse(text)
	var t2 := Time.get_ticks_usec()
	tm["read"] = t1 - t0
	tm["parse"] = t2 - t1
	if err != OK or not (json.data is Dictionary):
		_pack_why = "its header does not parse (line %d, %s)" % [json.get_error_line(), json.get_error_message()]
		return {}
	var d: Dictionary = json.data
	var h = d.get("pack", null)
	if not (h is Dictionary) or int(h.get("format", -1)) != PACK_FORMAT:
		_pack_why = "its header is not of pack format %d" % PACK_FORMAT
		return {}
	_pack_why = _source_stale(h, path, tm)
	if _pack_why != "":
		return {}
	var bname := String(h.get("bin", ""))
	var fb := FileAccess.open(data_dir() + bname, FileAccess.READ)
	if fb == null:
		_pack_why = "its rows file %s could not be opened" % bname
		return {}
	var nb := fb.get_length()
	var bytes := fb.get_buffer(nb)
	fb.close()
	tm["bin"] = nb
	if nb != int(h.get("bin_bytes", -1)) or bytes.size() != nb or nb < 16:
		_pack_why = "its rows file has %d bytes, the header says %d" % [nb, int(h.get("bin_bytes", -1))]
		return {}
	if bytes.slice(0, 8).get_string_from_ascii() != String(h.get("magic", PACK_MAGIC)) or bytes.slice(8, 16).hex_encode() != String(h.get("bin_token", "")):
		_pack_why = "its rows file was not written with this header (magic or token differ)"
		return {}
	var rk := {}
	var tabs = h.get("tables", [])
	if tabs is Array:
		for t in tabs:
			if not (t is Dictionary):
				continue
			var key := String(t.get("key", ""))
			var n := int(t.get("rows", 0))
			var w := int(t.get("width", 0))
			var off := int(t.get("offset", 0))
			var tf = t.get("fields", [])
			if key == "" or n < 0 or w <= 0 or off < 16 or off + n * w * 4 > nb or not (tf is Array):
				_pack_why = "table %s lies outside its rows file" % key
				return {}
			rk[key] = _rows_table(key, "pack", bytes.slice(off, off + n * w * 4).to_float32_array(), n, w, tf)
	d[ROWS_KEY] = rk
	tm["rows"] = Time.get_ticks_usec() - t2
	tm["tables"] = rk.size()
	return d


## "" when the pack header h was made from the full file as it is now (same size, the same bytes at
## each of h.source.probes: its "about" and "game.about", which hold the export time, the model's
## sha256 and plan_game's stamp) or when there is no full file; else why not.
static func _source_stale(h: Dictionary, path: String, tm: Dictionary) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var src = h.get("source", null)
	if not (src is Dictionary):
		return "its header names no source"
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return "the full file could not be opened to check it"
	var n := fa.get_length()
	tm["full"] = n
	if n != int(src.get("bytes", -1)):
		fa.close()
		return "the full file has %d bytes, the pack was made from %d (re-run python gardens/tools/plan_pack.py)" % [n, int(src.get("bytes", -1))]
	var probes = src.get("probes", [])
	if probes is Array:
		for pr in probes:
			if not (pr is Dictionary):
				continue
			fa.seek(int(pr.get("at", 0)))
			if fa.get_buffer(int(pr.get("len", 0))).get_string_from_utf8() != String(pr.get("text", "")):
				fa.close()
				return "the full file's bytes at %d differ from the pack's source (re-run python gardens/tools/plan_pack.py)" % int(pr.get("at", 0))
	fa.close()
	return ""


static func _refuse(why: String) -> bool:
	if why != _said:
		_said = why
		push_error("[gardens] " + why + " - the Gardens build nothing")
	return false


## The cached parse ({} before a successful ok()). No file check: safe to hand to workers.
static func data() -> Dictionary:
	return _data


## The data's layer heights (about.layers L1..L8) against OpenPlan.layer_y(0..7), LAYER_TOL m.
## One text per disagreement; empty when they agree.
static func check_layers() -> Array:
	return check_layers_d(_data)


static func check_layers_d(d: Dictionary) -> Array:
	var out: Array = []
	var about := table_d(d, "about")
	if about.get("openworld_layers_match", true) == false:
		out.append("the exporter found openworld/plan.gd's layers different (about.openworld_layers_match false)")
	var lays = about.get("layers", null)
	if not (lays is Dictionary):
		out.append("about.layers missing")
		return out
	for i in OpenPlan.LAYER_COUNT:
		var k := "L%d" % (i + 1)
		if not lays.has(k):
			out.append("%s missing" % k)
			continue
		var want := OpenPlan.layer_y(i)
		if absf(float(lays[k]) - want) > LAYER_TOL:
			out.append("%s data %.2f game %.2f" % [k, float(lays[k]), want])
	return out

# -------------------------------------------------------------------------------------------
# the site

## Where every Gardens root node stands (its `position`). Zero in the stand-alone scene. In the
## open world (a node named "gardens" within SITE_TOL of OpenPlan.GARDENS_AT): the data's
## site.world_centre minus OpenPlan.GARDENS_CENTRE, as (dx, 0, -dd) (z = -d). Prints one line
## per run if the plinth foot then leaves OpenPlan.GARDENS_RECT (the cleared ground). Main thread
## only (it looks for the building node in the scene tree once per frame).
static func site_offset() -> Vector3:
	var fr := Engine.get_process_frames()
	if fr == _site_frame:
		return _site
	_site_frame = fr
	_site = Vector3.ZERO
	var k := (OpenPlan as Script).get_script_constant_map()
	if not (k.has("GARDENS_AT") and k.has("GARDENS_CENTRE")) or _data.is_empty():
		return _site
	var at: Vector3 = k["GARDENS_AT"]
	var g: Vector2 = k["GARDENS_CENTRE"]
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return _site
	var n := tree.root.find_child("gardens", true, false) as Node3D
	if n == null or not n.is_inside_tree() or n.global_position.distance_to(at) > SITE_TOL:
		return _site
	var c := table_d(table_d(_data, "site"), "world_centre")
	var cx := float(c.get("x", g.x))
	var cd := float(c.get("d", g.y))
	# --gardens-site-test=1 (gardens/tools/site_frames.py): the axis stands on GARDENS_CENTRE.x (the
	# data's x is ignored) and the south foot keeps its place in d: the centre moves with
	# GARDENS_CENTRE.y by the data's own distance north of SITE_TEST_D
	if _arg("gardens-site-test", "") == "1":
		const SITE_TEST_D := 795.0   # m: the site study's GARDENS_CENTRE.y; with it the foot keeps the data's d
		cx = g.x
		cd = g.y + (cd - SITE_TEST_D)
		if not _site_warned:
			print("[gardens] site test: the axis at world x %.1f, d %.1f" % [cx, cd])
	_site = Vector3(cx - g.x, 0.0, -(cd - g.y))
	if not _site_warned and k.has("GARDENS_RECT"):
		_site_warned = true
		var f: Array = table_d(_data, "footprint").get("plinth_foot", [])
		var rc: Rect2 = k["GARDENS_RECT"]
		if f.size() == 4:
			# world x = cx + local x, world d = cd - local z
			var foot := Rect2(cx + float(f[0]), cd - float(f[3]), float(f[1]) - float(f[0]), float(f[3]) - float(f[2]))
			if not rc.encloses(foot):
				print("[gardens] warning: the plinth foot x %.1f..%.1f, d %.1f..%.1f leaves the cleared GARDENS_RECT x %.1f..%.1f, d %.1f..%.1f (site offset %s)" % [
					foot.position.x, foot.end.x, foot.position.y, foot.end.y, rc.position.x, rc.end.x, rc.position.y, rc.end.y, _site])
	return _site

# -------------------------------------------------------------------------------------------
# the face frame (gardens/data/README.md "Conventions"); each also as *_d(data, ...)

## Face key "S", "W", "N", "E" from a String or an index 0..3 (that order).
static func face_key(f) -> String:
	if f is int or f is float:
		return FACES[posmod(int(f), 4)]
	return String(f)


## The local point at (a, r) on face f, height y.
static func P(f, a: float, r: float, y: float) -> Vector3:
	return P_d(_data, f, a, r, y)


static func P_d(d: Dictionary, f, a: float, r: float, y: float) -> Vector3:
	var fr := table_d(d, "face_frame")
	var k := face_key(f)
	var av := _v2(table_d(fr, "a_of_xz").get(k, null))
	var rv := _v2(table_d(fr, "r_of_xz").get(k, null))
	# a = av . (x, z) and r = rv . (x, z) with av, rv orthonormal, so (x, z) = a av + r rv
	return Vector3(a * av.x + r * rv.x, y, a * av.y + r * rv.y)


## (a, r) of a local point on face f; p is a Vector3 (x, y, z) or a plan Vector2 (x, z).
static func AR(f, p) -> Vector2:
	return AR_d(_data, f, p)


static func AR_d(d: Dictionary, f, p) -> Vector2:
	var fr := table_d(d, "face_frame")
	var k := face_key(f)
	var q := Vector2(p.x, p.z) if p is Vector3 else Vector2(p.x, p.y)
	return Vector2(_v2(table_d(fr, "a_of_xz").get(k, null)).dot(q), _v2(table_d(fr, "r_of_xz").get(k, null)).dot(q))


## The outward normal of face f (horizontal, local).
static func out_n(f) -> Vector3:
	return out_n_d(_data, f)


static func out_n_d(d: Dictionary, f) -> Vector3:
	var v := _v2(table_d(table_d(d, "face_frame"), "normal").get(face_key(f), null))
	return Vector3(v.x, 0.0, v.y)


## The walking direction along face f (horizontal, local; clockwise seen from above).
static func walk_n(f) -> Vector3:
	return walk_n_d(_data, f)


static func walk_n_d(d: Dictionary, f) -> Vector3:
	var v := _v2(table_d(table_d(d, "face_frame"), "walk").get(face_key(f), null))
	return Vector3(v.x, 0.0, v.y)


## The height of level m (0 the L2 ring .. the summit); m is clamped to the data's levels.
static func lv(m: int) -> float:
	return lv_d(_data, m)


static func lv_d(d: Dictionary, m: int) -> float:
	return _at(table_d(d, "levels").get("lv", []), m)


## The outer edge of tread m on face f (distance from the centre); NAN where the data has none.
static func edge(f, m: int) -> float:
	return edge_d(_data, f, m)


static func edge_d(d: Dictionary, f, m: int) -> float:
	return _at(table_d(table_d(d, "levels"), "edge").get(face_key(f), []), m)


## The riser foot of tier m on face f (distance from the centre); NAN where the data has none.
static func foot(f, m: int) -> float:
	return foot_d(_data, f, m)


static func foot_d(d: Dictionary, f, m: int) -> float:
	return _at(table_d(table_d(d, "levels"), "foot").get(face_key(f), []), m)


## True when level m on face f is a street (false outside the data).
static func is_street(f, m: int) -> bool:
	return is_street_d(_data, f, m)


static func is_street_d(d: Dictionary, f, m: int) -> bool:
	var s = table_d(table_d(d, "levels"), "street").get(face_key(f), [])
	return s is Array and m >= 0 and m < s.size() and bool(s[m])


## The four corners of a plan rect [x0, x1, z0, z1] at height y, round its edge:
## (x0, z0), (x1, z0), (x1, z1), (x0, z1). Pure; usable from workers.
static func rect_pts(rect, y: float) -> PackedVector3Array:
	var x0 := float(rect[0])
	var x1 := float(rect[1])
	var z0 := float(rect[2])
	var z1 := float(rect[3])
	return PackedVector3Array([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)])

# -------------------------------------------------------------------------------------------
# tables; each also as *_d(data, ...)

## The list table `key` (top level, else under "game"); [] when absent or not a list.
static func items(key: String) -> Array:
	return items_d(_data, key)


## On a plan read from the pack, a packed table (cells, the stair pieces, barriers, ...) comes back
## through _unpacked(): THE SLOW WAY (Dictionaries built from its rows); read those with rows().
static func items_d(d: Dictionary, key: String) -> Array:
	var v = d.get(key, null)
	if v == null:
		v = table_d(d, "game").get(key, null)
	if v == null and d.has(ROWS_KEY):
		return _unpacked(d, key)
	return v if v is Array else []


## The dict table `key` (top level, else under "game"); {} when absent or not a dict.
static func table(key: String) -> Dictionary:
	return table_d(_data, key)


static func table_d(d: Dictionary, key: String) -> Dictionary:
	var v = d.get(key, null)
	if v == null and key != "game":
		v = d.get("game", {}).get(key, null) if d.get("game", null) is Dictionary else null
	return v if v is Dictionary else {}


## The item of list table `key` whose "id" is id; {} if none. Main thread: indexed on first use.
static func by_id(key: String, id: String) -> Dictionary:
	if not _index.has(key):
		var ix := {}
		for it in items(key):
			if it is Dictionary and it.has("id"):
				ix[String(it["id"])] = it
		_index[key] = ix
	return _index[key].get(id, {})


## The same for workers: a plain scan, no cache.
static func by_id_d(d: Dictionary, key: String, id: String) -> Dictionary:
	for it in items_d(d, key):
		if it is Dictionary and String(it.get("id", "")) == id:
			return it
	return {}


## Glass hall "A", "B" or "C"; {} if none.
static func hall(id: String) -> Dictionary:
	return by_id("halls", id)


static func hall_d(d: Dictionary, id: String) -> Dictionary:
	return by_id_d(d, "halls", id)


## The rail halt inside hall A (build it only with railway()).
static func halt() -> Dictionary:
	return table_d(_data, "halt")


static func halt_d(d: Dictionary) -> Dictionary:
	return table_d(d, "halt")


## The crown: guild hall, bar, lookout, summit bay, sign.
static func crown() -> Dictionary:
	return table_d(_data, "crown")


static func crown_d(d: Dictionary) -> Dictionary:
	return table_d(d, "crown")

# -------------------------------------------------------------------------------------------
# derived tables under "game" (gardens/tools/plan_game.py, DESIGN.md section 1.4); an absent
# table is []. Each also as *_d(data).

static func pieces() -> Array:
	return pieces_d(_data)


static func pieces_d(d: Dictionary) -> Array:
	return _game(d, "pieces")


## The items of table `key` a piece owns (piece: its Dictionary or its id), from its
## owns[key] indexes; the indexes point into the top-level table, else the "game" table.
static func owned(piece, key: String) -> Array:
	return owned_d(_data, piece, key)


static func owned_d(d: Dictionary, piece, key: String) -> Array:
	var pc: Dictionary = piece if piece is Dictionary else by_id_d({"pieces": pieces_d(d)}, "pieces", String(piece))
	var ow = pc.get("owns", {})
	if not (ow is Dictionary):
		return []
	var ix = ow.get(key, [])
	var out: Array = []
	var pt := _packed(d, key)
	if not pt.is_empty() and ix is Array and not _main_cached(d):
		# a packed table in a worker: only the owned rows become Dictionaries (not the whole table)
		var n := int(pt["n"])
		for i in ix:
			var j := int(i)
			if j >= 0 and j < n:
				out.append(row(pt, j))
		return out
	var src := items_d(d, key)
	if ix is Array:
		for i in ix:
			var j := int(i)
			if j >= 0 and j < src.size():
				out.append(src[j])
	return out


static func light_units() -> Array:
	return _game(_data, "light_units")


static func walk_floors() -> Array:
	return _game(_data, "walk_floors")


static func walk_edges() -> Array:
	return _game(_data, "walk_edges")


static func soffits() -> Array:
	return _game(_data, "soffits")


static func barriers() -> Array:
	return _game(_data, "barriers")


static func private_ledges() -> Array:
	return _game(_data, "private_ledges")


static func camera_shells() -> Array:
	return _game(_data, "camera_shells")


## Table `key` under "game" by name, for workers and for tables added later.
static func game_d(d: Dictionary, key: String) -> Array:
	return _game(d, key)


## A packed game table (barriers) comes back through _unpacked(): the slow way, see items_d().
static func _game(d: Dictionary, key: String) -> Array:
	var g = d.get("game", null)
	if not (g is Dictionary):
		return []
	var v = g.get(key, null)
	if v == null and d.has(ROWS_KEY):
		return _unpacked(d, "game." + key)
	return v if v is Array else []

# -------------------------------------------------------------------------------------------
# variety

## A stable non-negative integer from preset, id and salt: all variety (patterns, lit windows,
## plant clumps) draws from it, so a preset always looks the same and the presets differ.
@warning_ignore("shadowed_global_identifier")
static func seed(id, salt = 0) -> int:
	return _seed_of(preset(), id, salt)


static func seed_d(d: Dictionary, id, salt = 0) -> int:
	return _seed_of(String(table_d(d, "about").get("preset", "mid")), id, salt)


static func _seed_of(p: String, id, salt) -> int:
	return ("%s|%s|%s" % [p, str(id), str(salt)]).hash() & 0x7fffffff

# -------------------------------------------------------------------------------------------
# helpers

static func _v2(v) -> Vector2:
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return Vector2.ZERO


## Element m (clamped) of a list of numbers; NAN when the list is empty or the element is null.
static func _at(arr, m: int) -> float:
	if not (arr is Array) or arr.is_empty():
		return NAN
	var v = arr[clampi(m, 0, arr.size() - 1)]
	return NAN if v == null else float(v)

# -------------------------------------------------------------------------------------------
# rows: the large tables as float32 rows (DESIGN.md 15.2; the format: gardens/tools/plan_pack.py)
#
# A ROW TABLE is a Dictionary, the same whether the plan came from the pack or the full JSON:
#   n       int: the number of rows (records);  w  int: float32 columns per row
#   f       PackedFloat32Array of n * w values: column c of row i is f[i * w + c]
#   off     {field: its first column}; a list field (a rect [x0, x1, z0, z1]) has its values from there
#   fields  {field: {col, n, shape, types, absent, dp, scale, derived?}} (types: one letter per column,
#           f float, i integer, b bool 0/1, s text code)
#   legend  {field: PackedStringArray}: an "s" column holds code k = legend[field][k]
#   key     the table's key ("cells", "game.barriers");  form  "pack" or "json"
# An empty column is NaN (f, i, b) or -1 (s): the field is missing in that record, or null
# (fields[field].absent says which). Floats are float32 (about 0.00003 m at 1000 m); integers, bools
# and texts are exact. The cells carry the derived column "skip_mask": bit 0 b(ottom), 1 n, 2 s, 3 e,
# 4 w, set when skip names that side.
# Every function below but rows() is pure and safe in a worker; a packed table is never written.

## The rows of table `key` (the top level first, then "game", as items() resolves a key; "game.KEY"
## names a game table). Main thread. A table the plan holds as JSON (no pack) is converted on first
## use and kept, with one log line (the slow way).
static func rows(key: String) -> Dictionary:
	return rows_d(_data, key)


## rows() for any thread, on the data Dictionary (ctx.data). A packed table is shared, never copied.
## A table held as JSON is converted on every call from a worker: hand a worker the main thread's
## rows() result, or read the pack.
static func rows_d(d: Dictionary, key: String) -> Dictionary:
	var pt := _packed(d, key)
	if not pt.is_empty():
		return pt
	var main := _main_cached(d)
	if main and _conv.has(key):
		return _conv[key]
	var t0 := Time.get_ticks_usec()
	var src: Array = _game(d, key.trim_prefix("game.")) if key.begins_with("game.") else items_d(d, key)
	var t := rows_from_items(key, src)
	if main:
		_conv[key] = t
		if not src.is_empty():
			print("[gardens] plan %s: table %s converted from the JSON to rows on first use in %.1f ms (%d rows x %d columns; the slow way, the pack is not in use)" % [
				preset(), key, float(Time.get_ticks_usec() - t0) / 1000.0, int(t["n"]), int(t["w"])])
	return t


## The keys of the tables the loaded plan holds as packed rows ([] when it came from the full JSON).
static func packed_keys() -> Array:
	var rk = _data.get(ROWS_KEY, null)
	return rk.keys() if rk is Dictionary else []


## "pack" or "json": what the cached plan was read from ("" before a load).
static func plan_form() -> String:
	return _form


## The first column of `field` in row table t; -1 when the table has no such field.
static func col(t: Dictionary, field: String) -> int:
	var off = t.get("off", null)
	if not (off is Dictionary):
		return -1
	return int(off.get(field, -1))


## Column k of `field` in row i of t; NaN when the table has no such field or i is out of range.
static func row_f(t: Dictionary, i: int, field: String, k: int = 0) -> float:
	var c := col(t, field)
	if c < 0 or i < 0 or i >= int(t.get("n", 0)):
		return NAN
	var f: PackedFloat32Array = t["f"]
	return f[i * int(t["w"]) + c + k]


## The text of column k of `field` in row i of t ("" when empty or not a text column).
static func row_text(t: Dictionary, i: int, field: String, k: int = 0) -> String:
	return _legend_text(t, field, row_f(t, i, field, k))


## The code of `text` in the legend of `field` (-1 when the table never holds that text there).
## Compare it with the column, which is a float: f[i * w + c] == code.
static func code(t: Dictionary, field: String, text: String) -> int:
	var leg = t.get("legend", null)
	if not (leg is Dictionary):
		return -1
	var lg = leg.get(field, null)
	if not (lg is PackedStringArray):
		return -1
	return lg.find(text)


## One row as the Dictionary the full JSON holds for that record: numbers as floats (as the JSON
## parser gives them, so cast with int() as before), floats rounded to their decimals, bools, texts,
## lists of their shape; a missing field left out. Built on every call (no cache): safe in a worker.
## For a whole table in a loop read t.f directly; this is the convenient way, not the fast one.
static func row(t: Dictionary, i: int) -> Dictionary:
	var out := {}
	if i < 0 or i >= int(t.get("n", 0)):
		return out
	var f: PackedFloat32Array = t["f"]
	var base := i * int(t["w"])
	var fields: Dictionary = t["fields"]
	for fname in fields:
		var fd: Dictionary = fields[fname]
		if fd.has("derived"):
			continue
		var c0: int = base + int(fd["col"])
		var cn: int = int(fd["n"])
		var types: PackedStringArray = fd["types"]
		var absent: String = fd["absent"]
		if cn > 0 and absent != "":
			var v0 := f[c0]
			var empty: bool = (v0 == -1.0) if types[0] == "s" else is_nan(v0)
			if empty:
				if absent == "null":
					out[fname] = null
				continue
		var sc: float = fd["scale"]
		var leaves: Array = []
		for j in cn:
			var v := f[c0 + j]
			var ty := types[j]
			if ty == "s":
				leaves.append(_legend_text(t, fname, v))
			elif ty == "b":
				leaves.append(v != 0.0)
			elif ty == "f" and not is_nan(v):
				leaves.append(roundf(v * sc) / sc)
			else:
				leaves.append(float(v))
		var shape: Array = fd["shape"]
		out[fname] = _unflat(leaves, shape, 0, leaves.size())
	return out


## A list of records (the full JSON's form) as a row table, by plan_pack.py's rule: one column per
## number, bool or text, a list of fixed shape flattened row-major, texts as codes, the DERIVED masks
## added. Every number is type "f" here (the JSON parser gives floats) with JSON_DP decimals. A field
## whose first value is an object is left out; a value of another shape than the field's first is
## empty in its row. Pure: safe in a worker (it is slow: about one pass of GDScript per value).
static func rows_from_items(key: String, src: Array) -> Dictionary:
	var order: Array = []
	var first := {}
	var present := {}
	var nulls := {}
	var nrec := 0
	for r in src:
		if not (r is Dictionary):
			continue
		nrec += 1
		for k in r:
			if not present.has(k):
				present[k] = 0
				nulls[k] = 0
				order.append(k)
			present[k] += 1
			var v = r[k]
			if v == null:
				nulls[k] += 1
			elif not first.has(k):
				first[k] = v
	var fields: Array = []
	var masks: Array = []      # the DERIVED columns, placed after every field as plan_pack.py does
	var ncol := 0
	for k in order:
		var shape: Array = []
		var types: Array = []
		if first.has(k):
			if not _shape_of(first[k], shape, types):
				continue
		else:
			types = ["f"]
		var absent: String = ""
		if int(present[k]) < nrec:
			absent = "missing"
		elif int(nulls[k]) > 0:
			absent = "null"
		var fd := {"name": k, "col": ncol, "n": types.size(), "shape": shape, "types": types,
			"absent": absent, "dp": JSON_DP if types.has("f") else 0}
		if types.has("s"):
			fd["legend"] = []
		fields.append(fd)
		ncol += types.size()
		var dv = DERIVED.get(k, null)
		if dv is Array and shape.is_empty() and types == ["s"]:
			masks.append({"name": dv[0], "n": 1, "shape": [], "types": ["i"], "absent": absent,
				"dp": 0, "derived": {"from": k, "bits": dv[1]}})
	for mk in masks:
		mk["col"] = ncol
		fields.append(mk)
		ncol += 1
	var f := PackedFloat32Array()
	f.resize(nrec * ncol)
	f.fill(NAN)
	var codes := {}
	for fd in fields:
		if fd.has("legend"):
			codes[fd["name"]] = {}
	var i := 0
	for r in src:
		if not (r is Dictionary):
			continue
		var base := i * ncol
		i += 1
		for fd in fields:
			var c0: int = base + int(fd["col"])
			var types: Array = fd["types"]
			var dv = fd.get("derived", null)
			if dv is Dictionary:
				var tx = r.get(dv["from"], null)
				if tx is String:
					f[c0] = float(_mask(tx, dv["bits"]))
				continue
			var v = r.get(fd["name"], null)
			var leaves: Array = []
			if v == null or not _leaves(v, leaves) or leaves.size() != types.size():
				for j in types.size():
					if types[j] == "s":
						f[c0 + j] = -1.0
				continue
			for j in types.size():
				var x = leaves[j]
				if types[j] == "s":
					if x is String:
						var cd: Dictionary = codes[fd["name"]]
						if not cd.has(x):
							cd[x] = cd.size()
							fd["legend"].append(x)
						f[c0 + j] = float(cd[x])
					else:
						f[c0 + j] = -1.0
				elif types[j] == "b":
					if x is bool:
						f[c0 + j] = 1.0 if x else 0.0
				elif x is float or x is int:
					f[c0 + j] = float(x)
	return _rows_table(key, "json", f, nrec, ncol, fields)


## A row table from its parts; `fields` in plan_pack.py's header form (numbers may be floats).
static func _rows_table(key: String, form_: String, f: PackedFloat32Array, n: int, w: int, fields: Array) -> Dictionary:
	var fm := {}
	var off := {}
	var leg := {}
	for fd in fields:
		if not (fd is Dictionary):
			continue
		var fname := String(fd.get("name", ""))
		var shape: Array = []
		for s in fd.get("shape", []):
			shape.append(int(s))
		var tys: Array = fd.get("types", [])
		var dp := int(fd.get("dp", 0))
		var e := {"col": int(fd.get("col", 0)), "n": int(fd.get("n", 1)), "shape": shape,
			"types": PackedStringArray(tys), "absent": String(fd.get("absent", "")), "dp": dp,
			"scale": pow(10.0, dp)}
		if fd.get("derived", null) is Dictionary:
			e["derived"] = fd["derived"]
		fm[fname] = e
		off[fname] = e["col"]
		if fd.get("legend", null) is Array:
			var lgv: Array = fd["legend"]
			leg[fname] = PackedStringArray(lgv)
	return {"key": key, "form": form_, "n": n, "w": w, "f": f, "off": off, "fields": fm, "legend": leg}


## The packed row table of `key` in d ({} when that table is not packed), resolved as items_d()
## resolves a key: a table the top level (or "game") still holds as JSON wins.
static func _packed(d: Dictionary, key: String) -> Dictionary:
	var rk = d.get(ROWS_KEY, null)
	if not (rk is Dictionary) or rk.is_empty():
		return {}
	if rk.has(key):
		return rk[key]
	if d.has(key):
		return {}
	var g = d.get("game", null)
	if g is Dictionary and g.has(key):
		return {}
	return rk.get("game." + key, {})


## True on the main thread for the cached plan: only then are the slow-way caches used.
static func _main_cached(d: Dictionary) -> bool:
	return OS.get_thread_caller_id() == OS.get_main_thread_id() and is_same(d, _data)


## THE SLOW WAY: a packed table as the Array of Dictionaries the full JSON held (row() per record).
## On the main thread, for the cached plan, it is built once and kept, with one log line saying how
## long it took; in a worker it is built on every call. Read large tables with rows() / rows_d().
static func _unpacked(d: Dictionary, key: String) -> Array:
	var rk = d.get(ROWS_KEY, null)
	if not (rk is Dictionary):
		return []
	var pk := key
	if not rk.has(pk):
		pk = "game." + key
		if not rk.has(pk):
			return []
	var main := _main_cached(d)
	if main and _mat.has(pk):
		return _mat[pk]
	var t0 := Time.get_ticks_usec()
	var t: Dictionary = rk[pk]
	var out: Array = []
	for i in int(t["n"]):
		out.append(row(t, i))
	if main:
		_mat[pk] = out
		print("[gardens] plan %s: packed table %s turned into %d Dictionaries on first use in %.1f ms (the slow way; read it with Plan.rows)" % [
			preset(), pk, out.size(), float(Time.get_ticks_usec() - t0) / 1000.0])
	return out


static func _legend_text(t: Dictionary, field: String, v: float) -> String:
	if is_nan(v):
		return ""
	var leg = t.get("legend", null)
	if not (leg is Dictionary):
		return ""
	var lg = leg.get(field, null)
	if not (lg is PackedStringArray):
		return ""
	var c := int(v)
	if c < 0 or c >= lg.size():
		return ""
	return lg[c]


## Leaves a..b of a flat list back in `shape` ([] a scalar, [4] a list, [4, 3] a list of lists).
static func _unflat(leaves: Array, shape: Array, a: int, b: int):
	if shape.is_empty():
		return leaves[a] if b > a else null
	if shape.size() == 1:
		return leaves.slice(a, b)
	var out: Array = []
	var k: int = shape[0]
	if k <= 0:
		return out
	var step := int(float(b - a) / float(k))
	var rest := shape.slice(1)
	for q in k:
		out.append(_unflat(leaves, rest, a + q * step, a + (q + 1) * step))
	return out


## The shape of a value into `shape` ([] a scalar, [4] a rect, [4, 3] four points) and one type letter
## per leaf into `types`; false for an object or a ragged list.
static func _shape_of(v, shape: Array, types: Array) -> bool:
	var x = v
	while x is Array:
		shape.append(x.size())
		if x.is_empty():
			break
		x = x[0]
	var leaves: Array = []
	if not _leaves(v, leaves):
		return false
	var want := 1
	for s in shape:
		want *= int(s)
	if leaves.size() != want:
		return false
	for l in leaves:
		if l is bool:
			types.append("b")
		elif l is String:
			types.append("s")
		else:
			types.append("f")
	return true


## The scalars of a value (row-major) appended to out; false when it holds an object.
static func _leaves(v, out: Array) -> bool:
	if v is Dictionary:
		return false
	if v is Array:
		for x in v:
			if not _leaves(x, out):
				return false
		return true
	out.append(v)
	return true


## Bit k set when text tx holds letter k of bits.
static func _mask(tx: String, bits: String) -> int:
	var m := 0
	for k in bits.length():
		if tx.contains(bits[k]):
			m |= 1 << k
	return m
