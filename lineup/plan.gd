extends RefCounted
## THE PLAN of scene "lineup": which buildings stand in the row, in which order, and how far apart.
## Nothing here is copied from a building: each one is built from its own scene config, the same
## region and actor files the open world installs (openworld/lots/buildings/building.gd).
##
## THE LIST (entries()) is derived, so a building added later shows up by itself:
##   1. openworld/lots/handbuilt.gd BUILDINGS in its order, without the megastructures (LEFT_OUT)
##      and with the civic houses (CIVIC) moved back: the main canyon's landmarks (the casino tower,
##      THE COURIER, MERIDIAN with STATION WEST, VALMONT, THE PLAZA), then the high-society street;
##   2. the civic houses: CIVIC from that table, then EXTRA (buildings with their own scene but no
##      place in the open world yet: the bank AUREL RESERVE);
##   3. the five background buildings of backdrop/ (backdrop/plan.gd SLOTS, each through its
##      single-building config backdrop/scene_<name>.gd).
## The four current studies lead the row, before landmarks, street, civic and background.
##
## AXES as in the open world: x east, world z = -d (north = -z), y up; every building is modelled
## round x 0, d 0 with its front on the SOUTH face (toward +z, toward the camera's home) and its
## heights on the open world's layer stack, so all stand on one ground line, OpenPlan.ground_y().

const OpenPlan = preload("res://openworld/plan.gd")
const Handbuilt = preload("res://openworld/lots/handbuilt.gd")
const BackPlan = preload("res://backdrop/plan.gd")

## too large for the row: they keep their own scenes (menu, MORE)
const LEFT_OUT := ["mailyard", "gardens", "powerplant"]
## moved behind the street, in this order
const CIVIC := ["police"]
const EXTRA := [
	{"name": "bank", "scene": "res://bank/scene.gd"},
]
## clear space between two neighbours' outermost parts (m)
const GAP := 90.0
const STUDIES := ["bellavista", "riviera", "palmcourt", "mercury"]

## The caption: the name the building goes by, and what it is. A building without an entry here
## is named by its scene config's TITLE.
const CAPTIONS := {
	"bellavista": ["DOPPELTURM", "Maisonettes und gläserner Dachsalon"],
	"riviera": ["RIVIERA", "Suiten mit Panoramabalkonen"],
	"palmcourt": ["TERRASSENHAUS", "Palmengärten und Wintergarten"],
	"mercury": ["FUNKHAUS", "Lichtkrone und Sendemast"],
	"casino": ["THE CASINO TOWER", "the casino, crown to ground"],
	"press": ["THE COURIER", "the newspaper house"],
	"store": ["MERIDIAN", "the department store, STATION WEST at its foot"],
	"valmont": ["VALMONT", "a billionaire's party tower"],
	"plaza": ["THE PLAZA", "the square and the flight garage"],
	"police": ["CENTRAL", "the police headquarters"],
	"bank": ["AUREL RESERVE", "the bank"],
	"hotel": ["HOTEL VESPER", "the grand hotel"],
	"opera": ["THE ORPHEON", "the opera house"],
	"exchange": ["THE EXCHANGE", "the stock exchange"],
	"auction": ["THE AUCTION HOUSE", "auction house and jeweller"],
	"club": ["THE CLUB", "the members' club"],
	"apartments": ["THE MONTFORT", "the apartment house"],
	"seraphine": ["SERAPHINE", "private residences and sky salon"],
	"lysandre": ["LYSANDRE", "private residences and sky salon"],
	"bd_works": ["THE STEAM WORKS", "district heating, a background building"],
	"bd_slab": ["THE CENTRAL EXCHANGE", "telephone and telegraph, a background building"],
	"bd_octagon": ["THE BEACON TOWER", "air traffic and weather, a background building"],
	"bd_twin": ["THE TRANSIT AUTHORITY", "astride an air lane, a background building"],
	"bd_ziggurat": ["THE HALL OF RECORDS", "the city archive, a background building"],
}


## [{"name", "scene"}, ...] west to east.
static func entries() -> Array:
	var out: Array = []
	for n in STUDIES:
		out.append({"name": n, "scene": "res://lineup/atelier/scene_%s.gd" % n})
	var civic: Array = []
	for cfg in Handbuilt.BUILDINGS:
		var n := String(cfg["name"])
		if LEFT_OUT.has(n):
			continue
		var e := {"name": n, "scene": String(cfg["scene"])}
		if CIVIC.has(n):
			civic.append(e)
		else:
			out.append(e)
	civic.sort_custom(func(a, b): return CIVIC.find(a["name"]) < CIVIC.find(b["name"]))
	out.append_array(civic)
	for e in EXTRA:
		out.append(e.duplicate())
	for s in BackPlan.SLOTS:
		out.append({"name": "bd_" + String(s), "scene": "res://backdrop/scene_%s.gd" % s})
	return out


## [name, what] for the caption line.
static func caption(e: Dictionary) -> Array:
	var n := String(e["name"])
	if CAPTIONS.has(n):
		return CAPTIONS[n]
	return [_title_of(String(e["scene"]), n), ""]


## The config's TITLE, read from the file text (as scripts/scene_menu.gd does).
static func _title_of(path: String, fallback: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return fallback
	var re := RegEx.create_from_string("(?m)^const\\s+TITLE\\s*:?=\\s*\"([^\"]*)\"")
	var m := re.search(f.get_as_text())
	return m.get_string(1) if m != null else fallback
