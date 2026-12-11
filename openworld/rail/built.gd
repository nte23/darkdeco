extends RefCounted
## openworld/rail/built.gd: WHERE TRACK IS BUILT (rail build step 4). The world train
## (openworld/actors/world_train.gd) shows a car only while both its bogie points lie inside one of
## these windows; everywhere else the timetable's trains run unseen.
##
## THE TABLE (STRETCHES): one entry per built stretch. An entry gives its tracks' chainage windows
## in one of two forms:
##   - "lot" + "half_x": the stretch is centred on a lot's centre x (openworld/plan.gd lot_rect, the
##     same centre openworld/lots/buildings/building.gd origin() puts the building on) and reaches
##     half_x either way along the straight U tracks; the chainage comes from Plan.u_c_at_x. Today's
##     only entry: STATION WEST in lot F4, half_x = station/plan.gd STUB_X (the stub ends, mid side
##     canyon). Neither the lot centre (x 225) nor the stub ends (x 150 / 300) are typed here.
##   - "c": {track: [c_from, c_to], ...}: explicit chainage (later steps: tunnels, viaducts, halls).
## Later build steps APPEND entries (U east: the tunnel to CENTRAL; U west; the high line). Every
## entry also names the building that carries it ("building", its name in
## openworld/lots/handbuilt.gd BUILDINGS, or ""): the world train checks at run time that this
## building really stands where the window says (its node's transform, the station's local stub
## ends converted to world) and switches a window off if not (the store was moved with
## --store-lot or key P).
##
## Calls:
##   windows() -> Array of {id, track, c0, c1 (c0 < c1), x0, x1 (world x of the ends, U tracks),
##                building, local_ends ([Vector3, Vector3] in the building's own frame, or [])}
##   by_track() -> {track: [[c0, c1, index into windows()], ...]}
##
## THE HAND-OVER (rail steps 2-4; the one place the rule lives). Two things can draw the trains at
## STATION WEST: the world train (openworld/actors/world_train.gd, every timetable train on built
## track) and the station's own two adapter trains (station/actors/train.gd, train2.gd, which also
## follow the timetable, one per track, and are what the design scenes show). Never both:
##   - a train pinned with --train-x / --train2-x (walk checks, the walk-in's probes): the adapters
##     show (pinned and unpinned one alike, as before); the world train switches off every window
##     carried by the station's building (pinned_off()), so nothing else stands in the hall;
##   - otherwise, if the world train exists (the open world without --rail=0 / --no-train): it
##     shows the trains and the adapters stay hidden (adapters_show() false);
##   - otherwise (--rail=0, --scene station / station_hall): the adapters show, as before.
##   world_on(opts)        does the world train build at all
##   station_pinned(opts)  is an adapter train pinned
##   adapters_show(node, opts)  asked by each adapter on its first frame (the world train has set up)
##   pinned_off(w, opts)   is window w switched off because the station's trains are pinned

const GROUP := "rail_world_train"            ## the world train's group (openworld/actors/world_train.gd)
const STATION_BUILDING := "store"            ## the building whose adapters carry STATION WEST

const OpenPlan = preload("res://openworld/plan.gd")
const Plan = preload("res://openworld/rail/plan.gd")
const Station = preload("res://station/plan.gd")

const STRETCHES := [
	{"id": "WEST", "what": "STATION WEST: the hall and both stubs (station/, lot F4, front north)",
		"lot": "F4", "half_x": "station STUB_X", "tracks": ["U_N", "U_S"], "building": "store", "phase": "U_CORE"},
]

static var _windows: Array = []
static var _by_track: Dictionary = {}


## half_x of an entry: a number, or "station STUB_X" (station/plan.gd).
static func _half(v) -> float:
	if v is String and v == "station STUB_X":
		return Station.STUB_X
	return float(v)


static func lot_centre_x(lot: String) -> float:
	var c := OpenPlan.LETTERS.find(lot.substr(0, 1))
	var r := int(lot.substr(1)) - 1
	return OpenPlan.lot_rect(c, r).get_center().x


static func windows() -> Array:
	if not _windows.is_empty():
		return _windows
	var out: Array = []
	for e in STRETCHES:
		if e.has("c"):
			for tn in e["c"]:
				var cc: Array = e["c"][tn]
				out.append({"id": e["id"], "track": tn, "c0": minf(cc[0], cc[1]), "c1": maxf(cc[0], cc[1]),
					"x0": NAN, "x1": NAN, "building": String(e.get("building", "")), "local_ends": []})
			continue
		var xc := lot_centre_x(String(e["lot"]))
		var h := _half(e["half_x"])
		for tn in e["tracks"]:
			var ca := Plan.u_c_at_x(tn, xc - h)
			var cb := Plan.u_c_at_x(tn, xc + h)
			# the station's own frame: stub ends at local x +-STUB_X on its track TRACK_DS[i]; which
			# local track is which world track depends on the building's turn: the runtime check
			# tries both and takes the nearer (it only has to confirm the world ends)
			var ends: Array = []
			if String(e.get("half_x", "")) == "station STUB_X":
				var y := Station.deck_y() + Station.RAIL_TOP
				for td in Station.TRACK_DS:
					ends.append([Vector3(-Station.STUB_X, y, -float(td)), Vector3(Station.STUB_X, y, -float(td))])
			out.append({"id": e["id"], "track": tn, "c0": minf(ca, cb), "c1": maxf(ca, cb), "x0": xc - h, "x1": xc + h,
				"building": String(e.get("building", "")), "local_ends": ends})
	_windows = out
	return out


static func world_on(opts: Dictionary) -> bool:
	return String(opts.get("rail", "1")) != "0" and not opts.has("no-train")


static func station_pinned(opts: Dictionary) -> bool:
	return opts.has("train-x") or opts.has("train2-x")


static func adapters_show(node: Node, opts: Dictionary) -> bool:
	if station_pinned(opts) or not node.is_inside_tree():
		return true
	return node.get_tree().get_first_node_in_group(GROUP) == null


static func pinned_off(w: Dictionary, opts: Dictionary) -> bool:
	return station_pinned(opts) and String(w["building"]) == STATION_BUILDING


static func by_track() -> Dictionary:
	if not _by_track.is_empty():
		return _by_track
	var m := {}
	var w := windows()
	for i in w.size():
		var tn := String(w[i]["track"])
		if not m.has(tn):
			m[tn] = []
		(m[tn] as Array).append([float(w[i]["c0"]), float(w[i]["c1"]), i])
	_by_track = m
	return m
