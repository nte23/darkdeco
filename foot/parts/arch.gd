extends RefCounted
## PART FILE "arch" of the foot kit (foot/foot.gd; the part interface is in its header).
## PLACEHOLDER (the core's step): one plain dark recess in a stone frame, so the dispatch works and
## this family's builder has a starting file. The family's brief: KIT_BRIEF.md rule 2 (THE GREAT ARCH: one giant deep mouth per canyon face, nested reveals, a low warm glow at its back that lights the reveals, smooth head, no letters; host mode: light the back of the host's own great opening).
## Types today: any; the numbers: {t (centre along the face), w (width), y0, y1, o? (the face plane
## the frame stands on; default the face's root below L1, wall above), depth? (how far the dark
## back sits behind the frame's front, default 3)}.

const FRAME := 0.12          ## the frame's jambs: this share of the width each


func sources(_k, _f: Dictionary, _p: Dictionary) -> Array:
	return []


func build(k, f: Dictionary, p: Dictionary):
	var tc: float = p["t"]
	var w: float = float(p.get("w", 20.0))
	var y0: float = p["y0"]
	var y1: float = p["y1"]
	var o: float = float(p.get("o", f["root"] if y1 <= k.L1 else f["wall"]))
	var dp: float = float(p.get("depth", 3.0))
	if k.in_keepout(f, tc - w * 0.5, tc + w * 0.5, y0, y1, "arch"):
		return null
	var jw := w * FRAME
	var hw := w * 0.5
	# the dark back plate, then the frame standing proud round it (jambs and a lintel)
	k.fbox(f, tc - hw + jw, tc + hw - jw, o - 0.5, o + 0.2, y0, y1 - jw, k.SH_SLOT)
	for s: float in [-1.0, 1.0]:
		k.fbox(f, minf(tc + s * hw, tc + s * (hw - jw)), maxf(tc + s * hw, tc + s * (hw - jw)), o - 0.5, o + 0.2 + dp, y0, y1, k.SH_PIER)
	k.fbox(f, tc - hw + jw, tc + hw - jw, o - 0.5, o + 0.2 + dp, y1 - jw, y1, k.SH_PIER)
	return {"note": "arch placeholder %s t%.0f" % [f["name"], tc]}
