extends Node3D
## The departure board's MOVING LINE (ported from station_hall/actors/board.gd): the bottom line
## of the board (station/regions/hall.gd, which faces SOUTH toward the gate) scrolls a notice slowly, one dot column
## every STEP seconds (as press/actors/ticker.gd). The unlit dots of the line are drawn here too,
## so the line is complete with or without motion. Rebuilt when the column offset changes.
## --no-board-scroll keeps it still.

const Sim = preload("res://scripts/sim.gd")
const S = preload("res://station/plan.gd")
const Hall = preload("res://station/regions/hall.gd")
const Letters = preload("res://press/letters.gd")

const TEXT := "PLEASE STAND BACK FROM THE PLATFORM EDGE  *  21:40 CENTRAL NOW BOARDING ON PLATFORM 2  *  "
const STEP := 0.14

var world
var holder: Node3D
var offset := -1
var still := false
var cols_total := 1


func setup(p_world, opts: Dictionary) -> void:
	name = "board"
	world = p_world
	still = opts.has("no-board-scroll")
	cols_total = TEXT.length() * 6
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var o: int = 0 if still else int(floor(Sim.t / STEP)) % cols_total
	if o == offset:
		return
	offset = o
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
			var lit: bool = Letters.dot_on(TEXT, tc, r)
			var xx: float = x0 + (float(c) + 0.5) * p
			var yy: float = y0 + (6.0 - float(r)) * p
			var q := Vector3(xx, yy, zf)
			b.quad(q + Vector3(-hd, -hd, 0), q + Vector3(hd, -hd, 0), q + Vector3(hd, hd, 0), q + Vector3(-hd, hd, 0), on if lit else off, n)
	b.commit()
