extends Node3D
## THE BOARD of BOURSE (pass 5): three moving dot lines of quotes on the dark field in the front
## recess, each scrolling left at its own speed inside a fixed WINDOW of dot columns that sits 3 m
## inside the frame on both sides (the lines are never cut by the frame: the window ends before it).
## front.gd draws the frame, the dark field and every dot of the window in its unlit tone; this actor
## draws only the lit dots (one MultiMesh per line; the dot quad and its material come from a
## DecoBuilder, as press/actors/ticker.gd, so the colour is the painted LIT / LIT_HOT).
## The board carries QUOTES only, never the building's name (the owner's letters rule).
## The offset follows the simulation clock (Sim.t), so a --time render shows that moment exactly.
## --no-board-scroll draws the lines at offset 0 and does not move them.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://exchange/plan.gd")
const Letters = preload("res://press/letters.gd")
const Sim = preload("res://scripts/sim.gd")

## the window: WINDOW_CHARS character cells (6 dot columns each, the last gap dropped), centred
const WINDOW_CHARS := 14
## the three lines (top to bottom): the quotes loop; gaps keep the lit share low
const LINES := [
	"GOLD 112.40 +0.85    VALMONT 88 -1.5    MERIDIAN 64 +2    ",
	"AUREL 41 -0.6    HALCYON 77 +3.1    AIR MAIL 63 +0.4    ",
	"STEEL 9.15 -0.2    TUBE 22 +1    COURIER 30 -0.5    ",
]
const STEPS := [0.24, 0.31, 0.27]     ## seconds per dot column, one speed per line
const DOT := 0.72                     ## dot size as a fraction of the pitch (as Letters.dots)

var lines: Array = []    ## [MultiMesh, line index, offset]
var pitch := 0.0
var cols := 0
var scroll := true


static func window_cols() -> int:
	return Letters.dots_cols(" ".repeat(WINDOW_CHARS))


func setup(world, opts: Dictionary) -> void:
	scroll = not opts.has("no-board-scroll")
	pitch = Plan.BOARD_LINE_H / 7.0
	cols = window_cols()
	for i in LINES.size():
		var col: Color = Plan.LIT_HOT   # all three lines hot: the board reads from the canyon, the field stays dark
		var holder := Node3D.new()
		add_child(holder)
		var b = world.new_builder(holder, "board_dot_%d" % i)
		b.light = 0.0
		b.fog = 1.0
		var hd := pitch * DOT * 0.5
		b.quad(Vector3(-hd, -hd, 0), Vector3(hd, -hd, 0), Vector3(hd, hd, 0), Vector3(-hd, hd, 0), col, Vector3(0, 0, 1))
		b.commit()
		var mi: MeshInstance3D = null
		for c in holder.get_children():
			if c is MeshInstance3D:
				mi = c
		if mi == null:
			push_warning("[board] no dot mesh")
			return
		var mesh: Mesh = mi.mesh
		var mat: Material = mi.material_override
		holder.queue_free()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cols * 7
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "board_line_%d" % i
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		lines.append([mm, i, -1])
	_process(0.0)
	print("[board] %d lines of quotes, %d dot columns each (%.1f m inside a %.1f m field)" % [
		lines.size(), cols, float(cols) * pitch, 2.0 * (Plan.BOARD_HW - Plan.BOARD_FRAME)])


func _process(_delta: float) -> void:
	for ln in lines:
		var i: int = ln[1]
		var total := String(LINES[i]).length() * 6
		var o := 0
		if scroll:
			o = posmod(int(floor(Sim.t / float(STEPS[i]))), total)
		if o != int(ln[2]):
			ln[2] = o
			_update(ln[0], i, o)


func _update(mm: MultiMesh, i: int, o: int) -> void:
	var text: String = LINES[i]
	var total := text.length() * 6
	var z := Plan.RECESS_BACK + 0.58          # 8 cm in front of the field's face (d -44.5)
	var x0 := -float(cols) * pitch * 0.5
	var y0 := Plan.board_line_y(i) + pitch * 0.5
	var k := 0
	for c in cols:
		var g := posmod(c + o, total)
		for r in 7:
			if Letters.dot_on(text, g, r):
				var p := Vector3(x0 + (float(c) + 0.5) * pitch, y0 + float(6 - r) * pitch, z)
				mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, p))
				k += 1
	mm.visible_instance_count = k
