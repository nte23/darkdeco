extends RefCounted
## Lab test region "glass": one PALM HALL at true size, drawn three ways side by side so that one
## camera compares them (gardens/glasshall.gd):
##   west  x -85   MODE_OPEN   open ribs, no glass surface
##   middle x 0    MODE_SHEEN  open ribs plus a faint alpha sheen card per bay (a buffer per face)
##   east  x +85   MODE_PANES  opaque lit panes with palm silhouettes, night glass inside
## The south gables stand on d -40 (world z +40), the floors on L2 (Plan.base_y()).
## Game args: --glass-only=open|sheen|panes builds that one hall alone at x 0 (for the near and
## inside cameras and a clean cost line); --glass-flora=1 plants the hall with gardens/flora.gd.
## Prints one "[glass]" line per hall: build ms and the vertices it added per buffer.

const Plan = preload("res://gardens/plan.gd")
const GHall = preload("res://gardens/glasshall.gd")

const SPACING := 85.0
const D_FRONT := -40.0


func build(b) -> void:
	b.fog = 1.0
	b.light = 0.0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--glass-only="):
			only = a.get_slice("=", 1)
	var halls: Array = []
	if only != "":
		halls.append([0.0, only])
	else:
		halls = [[-SPACING, GHall.MODE_OPEN], [0.0, GHall.MODE_SHEEN], [SPACING, GHall.MODE_PANES]]
	for h in halls:
		var s := GHall.spec(float(h[0]), Plan.base_y(), D_FRONT)
		var st := GHall.build(b, s, String(h[1]))
		print("[glass] hall %-5s at x %4.0f: %.1f ms, +%d surf, +%d window, +%d glow, +%d overlay, +%d sheen (own buffers) verts, %d glass panels" % [
			h[1], h[0], st.ms, st.surf, st.win, st.glow, st.over, st.custom, st.panels])
