extends Node3D
## The departure board's CHANGING TEXT (station/regions/hall.gd draws the casing, the faces, the
## header STATION WEST, the unlit dot field of the departure lines and the north face's still
## bottom line). Since rail build step 3 everything here comes from the timetable through
## station/rail_view.gd:
##   departures  the three lines under the header, on BOTH faces (south toward the gate, north
##               toward the track; the same data): the next three entries of
##               Timetable.departures("WEST", t, 3) as "HH:MM  DEST        P" in the board's dot
##               letters (press/letters.gd, the pitch and layout of hall.gd). Only the LIT dots are
##               drawn here, over the region's unlit field; rebuilt only when a line's text changes
##               (a departure leaves the list, or a pass alternates its words once a game minute).
##   notice      the south face's MOVING bottom line (ported from station_hall/actors/board.gd):
##               scrolls one dot column every STEP seconds (as press/actors/ticker.gd); its unlit
##               dots are drawn here too, so the line is complete with or without motion. Its text
##               is rail_view.notice(t): the next train and its platform, NOW BOARDING while that
##               train stands in the hall, STAND BACK: TRAIN NOT STOPPING while a non-stopping train
##               is due within a game minute or passing. A new text starts from its first column
##               (a clean cut); the scroll offset counts from the start of the text's segment, so
##               it is a pure function of t too. Rebuilt when the column offset or the text changes.
## --no-board-scroll keeps the notice still (from its first column). The departures are first
## drawn on the first frame (the build draws only the notice, as before); if the timetable cannot
## be loaded, the board shows the fallback lines (station/plan.gd HALL_LINES) and the old notice TEXT.

const Sim = preload("res://scripts/sim.gd")
const S = preload("res://station/plan.gd")
const Hall = preload("res://station/regions/hall.gd")
const Letters = preload("res://press/letters.gd")

const TEXT := "PLEASE STAND BACK FROM THE PLATFORM EDGE  *  "   ## the fallback notice
const STEP := 0.14
const LIT_O := 0.003      ## the departures' lit dots stand this far in front of the region's unlit ones

var world
var holder: Node3D
var deps_holder: Node3D
var offset := -1
var still := false
var cols_total := 1
var text := ""
var lines: Array = []
var RV = null
var _live := false
var log_changes := false   ## --station-rail-log: print every change of the board's text


func setup(p_world, opts: Dictionary) -> void:
	name = "board"
	world = p_world
	still = opts.has("no-board-scroll")
	log_changes = opts.has("station-rail-log")
	_update()


func _process(_delta: float) -> void:
	if not _live:
		_live = true
		RV = load("res://station/rail_view.gd")
	_update()


func _update() -> void:
	var t := Sim.t
	# the departures (not during the build: the first frame draws them, from the timetable)
	var ls: Array = []
	if RV != null:
		ls = RV.board_lines(t)
	elif _live:
		ls = S.HALL_LINES.slice(1, 4)
	if ls != lines:
		lines = ls
		_build_departures()
		if log_changes:
			print("[station board] t %.2f: %s" % [t, " | ".join(lines)])
	# the notice
	var txt := TEXT
	var t0 := 0.0
	if RV != null:
		var nt: Array = RV.notice(t)
		txt = nt[0]
		t0 = nt[1]
	var ct := txt.length() * 6
	var o: int = 0 if still else int(floor((t - t0) / STEP)) % ct
	if o == offset and txt == text:
		return
	if txt != text and log_changes:
		print("[station board] t %.2f notice from %.2f: %s" % [t, t0, txt])
	text = txt
	cols_total = ct
	offset = o
	_build_notice()


func _build_departures() -> void:
	if deps_holder != null:
		deps_holder.queue_free()
	deps_holder = Node3D.new()
	deps_holder.name = "Departures"
	add_child(deps_holder)
	# the south face is built; the north face is the same mesh turned 180 deg about the board's
	# vertical axis (its reading runs toward -x, its face plane mirrors: the same lines, half the cost)
	var south := Node3D.new()
	south.name = "south"
	deps_holder.add_child(south)
	var b = world.new_builder(south, "board_departures")
	b.fog = Hall.LIGHT_FOG
	b.light = 0.0
	var x: float = S.HALL_BOARD[0]
	var d: float = S.HALL_BOARD[2]
	var col := {"all": Hall.DOT_ON, "fog": Hall.LIGHT_FOG, "light": 0.0}
	var zf: float = -d + 0.31
	var n := Vector3(0, 0, 1)
	b.view_origin = Vector3(x, S.plat_y() + 2.0, zf + 1000.0)
	for i in lines.size():
		var txt := String(lines[i])
		if txt.strip_edges() == "":
			continue
		Letters.dots(b, txt, Vector3(Hall.board_left_x(), Hall.board_line_y(i + 1), zf + 0.01 + LIT_O), n, Hall.PITCH, col, {"align": "left"})
	b.commit()
	var north: Node3D = south.duplicate()
	north.name = "north"
	deps_holder.add_child(north)
	north.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(2.0 * x, 0.0, -2.0 * d))


func _build_notice() -> void:
	if holder != null:
		holder.queue_free()
	holder = Node3D.new()
	holder.name = "Line"
	add_child(holder)
	var b = world.new_builder(holder, "board_line")
	b.fog = Hall.LIGHT_FOG
	b.light = 0.0
	var zf: float = Hall.board_face_z() + 0.01
	var y0: float = Hall.board_line_y(S.HALL_LINES.size())
	var x0: float = Hall.board_left_x()
	var p: float = Hall.PITCH
	var hd: float = 0.72 * p * 0.5
	var on := {"all": Hall.DOT_ON, "fog": Hall.LIGHT_FOG, "light": 0.0}
	var off := {"all": Hall.DOT_OFF, "fog": Hall.LIGHT_FOG, "light": 0.0}
	var n := Vector3(0, 0, 1)
	for c in Hall.board_cols():
		var tc: int = (c + offset) % cols_total
		for r in 7:
			var lit: bool = Letters.dot_on(text, tc, r)
			var xx: float = x0 + (float(c) + 0.5) * p
			var yy: float = y0 + (6.0 - float(r)) * p
			var q := Vector3(xx, yy, zf)
			b.quad(q + Vector3(-hd, -hd, 0), q + Vector3(hd, -hd, 0), q + Vector3(hd, hd, 0), q + Vector3(-hd, hd, 0), on if lit else off, n)
	b.commit()
