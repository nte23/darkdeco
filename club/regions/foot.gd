extends "res://club/stone.gd"
## THE QUORUM, part FOOT: ground_y() .. foot_y1() (= L1). Owner: this file.
## FORM: the trunk +-56 into the haze, made HEAVIER than the block it carries so it does not read
## as the same shaft continued: a broad two-step base (+-60 to ground + 60, +-58 to ground + 170),
## two broad stepped buttresses a face (to +-60, then half as proud, dying into the trunk), and a
## heavy cap course (+-58, 8 m) under the 4.5 m ledge round the block at L1. The coal dock's deck
## hangs off the back (north) at L1 on two stepped brackets.
## LIGHT: none of its own (the dock lamp is pass 4). Stone: Plan.stone_col (the ramp starts dark
## in the haze), faces looking up or down DEEP.
## KEEP-OUTS: Plan.keepouts()["dock"] (the deck's walk strip stays clear above L1).
## Closes its own bottom (ground) and top (the ledge at L1; the block part stands on it).

func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	_sources()
	var s := Solid.new()
	var g := Plan.ground_y()
	var y1 := Plan.foot_y1()
	var h := Plan.HALF_FOOT
	s.add(-h, h, g, y1, -h, h, STONE)
	_edges(s, h, g, y1 - Plan.FOOT_CAP_H)
	# the heavy two-step base
	var hp := Plan.HALF_PLINTH
	s.add(-hp, hp, g, g + Plan.PLINTH_H, -hp, hp, STONE)
	var hl := Plan.HALF_FOOT_BASE
	s.add(-hl, hl, g, g + Plan.FOOT_BASE_H, -hl, hl, PIER)
	# the buttresses: full depth low down, one step back, dying into the trunk under L1
	var ys := g + (y1 - g) * Plan.BUTTRESS_STEP_F
	var ye := g + (y1 - g) * Plan.BUTTRESS_END_F
	var bo := h + Plan.BUTTRESS_OUT
	var bw := Plan.BUTTRESS_W * 0.5
	for t in [-Plan.BUTTRESS_T, Plan.BUTTRESS_T]:
		for face in 4:
			_fbox(s, face, t - bw, t + bw, h - 0.5, bo, g + Plan.FOOT_BASE_H, ys, PIER)
			_fbox(s, face, t - bw + 1.5, t + bw - 1.5, h - 0.5, h + Plan.BUTTRESS_OUT * 0.5, ys, ye, PIER)
	# the cap course under the ledge
	var hc := Plan.HALF_FOOT_CAP
	s.add(-hc, hc, y1 - Plan.FOOT_CAP_H, y1, -hc, hc, PIER)
	# the coal dock's deck at L1 on the back (north), out from the cap, on stepped brackets
	var dw := Plan.DOCK_DECK_W * 0.5
	var dt := Plan.DOCK_DECK_T
	var d1 := h + Plan.DOCK_DECK_OUT
	s.add(-dw, dw, y1 - dt, y1, hc - 0.5, d1, STONE)
	for x in [-dw + 1.0, dw - 3.0]:
		s.add(x, x + 2.0, y1 - dt - Plan.BRACKET_A, y1 - dt, hc, d1 - 2.0, PIER)
		s.add(x, x + 2.0, y1 - dt - Plan.BRACKET_B, y1 - dt - Plan.BRACKET_A, hc, hc + 3.0, PIER)
	for st in Plan.stone_lift():
		s.cut_y(st[0])
	s.cut_y(lerpf(g, y1, 0.5))
	s.emit(b, Callable(self, "col"))
