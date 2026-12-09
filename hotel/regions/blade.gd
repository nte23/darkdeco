extends "res://hotel/solids.gd"
## Part "blade" of HOTEL VESPER: L6 .. room_y1() (seam block | blade at Plan.block_y1(), blade |
## cap at Plan.room_y1(); inside the hole's x range the blade stops at hole_y0() and top.gd owns
## the room). Plan: hotel/plan.gd.
##
## FORM: the sheer blade (x +-56, d -46 .. -16) with a hole of sky (x +-24, hole_y0() ..
##   hole_y1()) through its full depth. Three pieces: two side PYLONS (x +-24 .. +-56, L6 .. 652)
##   and the CENTRE PANEL under the hole (x +-24, L6 .. hole_y0()). Closed soffit over the neck.
##   FRONT (local south, world north, the canyon): ONE composition, the window of sky in a frame.
##   - two FRAME PIERS (x +-24 .. +-28.5, 1 m proud) rise the full height beside the hole and
##     the centre panel: the hole's reveals run out onto them;
##   - two CORNER PIERS (x +-50.5 .. +-56, 1 m proud) with lighter edge strips;
##   - between them on each pylon two deep CHANNELS (Plan.FRONT_CHANNELS, 5 m, 3 m deep) with the
##     window runs, and three broad FLUTES (0.6 m proud) that stop with the channels at
##     channel_y1(): above that the pylons are calm stone up to the cap (the HEAD round the hole);
##   - the centre panel: calm stone with the centre channel (x 0) from L6 to under the hole: the
##     axis door, glass column, channel, hole, room.
##   ENDS (x +-56, 30 m): local west (world east, toward the start): the lift slot (d -26 .. -18)
##     and one channel (d -38) whose runs carry the end's lit group near the top; local east (world
##     west): the channel at d -31 (one lit group). Corner piers wrap the front corners.
##   BACK (local north, world south) above the wedge roof: the three back channels (one lit group).
##   Lit stretches on the front (FRONT_LIT): five loose ones over four channels and the centre.
##   The HOLE: its reveals and floor lit warm from the room's glowing soffit (top.gd).
##   The SKY BALCONY at the room's floor on the local-west end (lift stop 3).
## LIGHT: window runs in the channels, two loose lit groups on the front, one on each end, one on
##   the back (painted falloff on channel floors and sides); the hole's reveals (Light.area).
## KEEP-OUTS: Plan.lift_face_clear() on the local west end (nothing in d -30 .. -14), the hole.

const PIER_OUT := 1.0
const FLUTE_OUT := 0.6
const FRAME_W := 4.5         ## the frame piers beside the hole
const CORNER_W := 5.5        ## the corner piers
const WEST_CH_D := -38.0     ## the local-west end's channel

## Lit groups [yc above L6, half height] per channel x (front), one group over two channels.
const FRONT_LIT := {-44.0: [[58.0, 20.0]], -35.0: [[52.0, 22.0], [122.0, 10.0]], 0.0: [[92.0, 16.0]],
	35.0: [[112.0, 18.0]], 44.0: [[120.0, 16.0]]}


func build(p_b) -> void:
	setup(p_b, 4104)
	var l6 := Plan.block_y1()
	var y1 := Plan.room_y1()
	var hb := Plan.HALF_BLADE
	var hh := Plan.HOLE_HALF
	var d0 := Plan.BLADE_D0
	var d1 := Plan.BLADE_D1
	var c0 := Plan.channel_y0()
	var c1 := Plan.channel_y1()
	var cw := Plan.CHANNEL_W * 0.5
	var ls := Plan.lift_span()
	var ec := Plan.EAST_CHANNEL_D
	var lt := Plan.lift_top()
	var cd := Plan.CHANNEL_DEEP
	var hy0 := Plan.hole_y0()
	var hy1 := Plan.hole_y1()
	# ---- the two pylons: front channels, the lift slot and the west channel, the east channel
	var fl: Array = []
	var fr_: Array = []
	for x in Plan.FRONT_CHANNELS:
		var xx: float = x
		if xx < -hh:
			fl.append([xx - cw, xx + cw, c0, c1, false])
		elif xx > hh:
			fr_.append([xx - cw, xx + cw, c0, c1, false])
	var west_top := hy1 - 4.0
	_mass(-hb, -hh, l6, y1, d0, d1, {
		"S": [[0.0, cd, fl]],
		"W": [[0.0, cd, [[WEST_CH_D - cw, WEST_CH_D + cw, c0, west_top, false], [ls.x, ls.y, l6, lt, false]]],
			[cd, hb - Plan.LIFT_BACK, [[ls.x, ls.y, l6, lt, false]]]],
	}, false, true)
	_mass(hh, hb, l6, y1, d0, d1, {
		"S": [[0.0, cd, fr_]],
		"E": [[0.0, cd, [[ec - cw, ec + cw, l6, lt, false]]]],
	}, false, true)
	# ---- the centre panel under the hole: the centre channel, the back's three channels
	var back: Array = []
	for x in Plan.BACK_CHANNELS:
		var xx: float = x
		back.append([xx - cw, xx + cw, Plan.back_roof_y1() + 10.0, Plan.centre_channel_y1(), false])
	_mass(-hh, hh, l6, hy0, d0, d1, {
		"S": [[0.0, cd, [[-cw, cw, l6, Plan.centre_channel_y1(), false]]]],
		"N": [[0.0, cd, back]],
	}, true, true)
	_edges(-hb, hb, d0, d1, l6, y1)
	# ---- the front's relief: frame piers, corner piers, flutes between the channels
	var fs := _frame("S", -hb, hb, d0, d1)
	var psh := Callable(self, "pier_col").bind(Kit.N_SOUTH)
	var fsh := Callable(self, "flute_col").bind(Kit.N_SOUTH)
	for s in [-1.0, 1.0]:
		_spiece(fs, s, hh, hh + FRAME_W, -PIER_OUT, l6, y1, psh)
		_spiece(fs, s, hb - CORNER_W, hb, -PIER_OUT, l6, y1, psh)
		var ts: Array = [hh + FRAME_W]
		for x in Plan.FRONT_CHANNELS:
			var xx: float = float(x)
			if xx > hh:
				ts.append(xx - cw)
				ts.append(xx + cw)
		ts.append(hb - CORNER_W)
		ts.sort()
		for i in range(0, ts.size(), 2):
			_spiece(fs, s, float(ts[i]), float(ts[i + 1]), -FLUTE_OUT, c0 - 6.0, c1, fsh)
		# edge strips on the frame piers' hole side and the corner piers' outer side
		_corner(s * hh, d0 - PIER_OUT, -s, -1.0, l6, y1)
		_corner(s * hb, d0 - PIER_OUT, s, -1.0, l6, y1)
	# ---- the window runs
	for x in Plan.FRONT_CHANNELS:
		var xx: float = x
		var lit: Array = []
		for g in FRONT_LIT.get(xx, []):
			lit.append([l6 + float(g[0]), float(g[1])])
		if absf(xx) < 0.1:
			channel_runs(fs, 0.0, cd, Plan.CHANNEL_W, l6 + 4.0, Plan.centre_channel_y1(), lit)
			continue
		channel_runs(fs, xx, cd, Plan.CHANNEL_W, c0, c1, lit)
	var fw := _frame("W", -hb, hb, d0, d1)
	channel_runs(fw, WEST_CH_D, cd, Plan.CHANNEL_W, c0, west_top, [[hy0 + 30.0, 22.0], [hy0 - 46.0, 12.0]])
	var fe := _frame("E", -hb, hb, d0, d1)
	channel_runs(fe, ec, cd, Plan.CHANNEL_W, l6 + 6.0, lt - 4.0, [[l6 + 84.0, 10.0]])
	var fn := _frame("N", -hh, hh, d0, d1)
	for i in Plan.BACK_CHANNELS.size():
		var lit: Array = [[Plan.back_roof_y1() + 40.0, 9.0]] if i < 2 else []
		channel_runs(fn, float(Plan.BACK_CHANNELS[i]), cd, Plan.CHANNEL_W, Plan.back_roof_y1() + 10.0, Plan.centre_channel_y1(), lit)
	# ---- the hole: reveals and floor lit by the room's soffit (opaque grids 3 cm in front)
	var lsh := Callable(self, "hole_col")
	for s in [-1.0, 1.0]:
		var x: float = s * (hh - 0.03)
		var n := Vector3(-s, 0, 0)
		quad_grid(Vector3(x, hy0, -(d0 - PIER_OUT)), Vector3(0, 0, -(d1 - d0 + PIER_OUT)), Vector3(0, hy1 - hy0, 0), 8, 10, lsh, n)
	quad_grid(Vector3(-hh, hy0 + 0.03, -d0), Vector3(2.0 * hh, 0, 0), Vector3(0, 0, -(d1 - d0)), 10, 8, lsh, Kit.N_UP)
	# ---- the SKY BALCONY at the Starlight Room's floor (lift stop 3), on the local-west end
	_landing(Plan.lift_stop_rect(3), Plan.hole_y1(), true)


## A proud piece on the front, mirrored: |x| t0..t1 on side s, o0 (negative: proud) .. 0.2 inside.
func _spiece(fs: Dictionary, s: float, t0: float, t1: float, o0: float, y0: float, y1: float, sh) -> void:
	_piece(fs, minf(s * t0, s * t1), maxf(s * t0, s * t1), o0, 0.2, y0, y1, sh)
