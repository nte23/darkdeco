extends RefCounted
## SHOTS PROBE (owner: shots): a test aid, not part of the scene. Loaded as a module
## (--gw-mods=res://getaway/shots_probe.gd), it prints in setup() for every shot of the timeline
## and a few times inside it where the car's hull lands in the frame (px box, share inside the
## frame, distance from the camera), with no render needed:
##   [shots-probe] S10 t 18.70 s 18.586 car u 120..640 v 300..520 in 0.78 dist 6.2 m
## Pure: it calls getaway/path.gd and getaway/shots.gd with a context of its own, exactly as the
## director does (hall poses through stage.hall_xf, the window frame of the shot's set).
## Optional --gw-probe=T0,T1,STEP prints a plain time list instead of the per-shot samples.

const Cam = preload("res://getaway/cam.gd")
const Ctx = preload("res://getaway/ctx.gd")
const HX := 1.30
const HY0 := -0.93
const HY1 := 0.67
const HZ := 3.35


func setup(d) -> void:
	var path_scr = load("res://getaway/path.gd")
	var shots_scr = load("res://getaway/shots.gd")
	var times: Array = []
	if d.opts.has("gw-probe"):
		var a: Array = Array(String(d.opts["gw-probe"]).split(",")).map(func(x): return float(x))
		var tt: float = a[0]
		while tt <= a[1] + 1e-6:
			times.append(tt)
			tt += a[2]
	else:
		var shots: Array = d.timeline.get("SHOTS", [])
		for i in shots.size():
			var t0: float = shots[i][1]
			var t1: float = float(shots[i + 1][1]) if i + 1 < shots.size() else d.t_handover()
			for k in 5:
				times.append(lerpf(t0, t1, [0.02, 0.25, 0.5, 0.75, 0.98][k]))
	for tt in times:
		var c = Ctx.new()
		var sh: Array = d.shot_at(tt)
		c.t = tt
		c.s = d.clock.s_of(tt)
		c.rate = d.clock.rate_at(tt)
		c.shot = String(sh[0])
		c.st = tt - float(sh[1])
		c.su = clampf(c.st / maxf(float(sh[4]) - float(sh[1]), 1e-6), 0.0, 1.0)
		c.set_id = String(sh[2])
		c.hall_xf = d.stage.hall_xf
		c.win_xf = d.stage.win_city if c.set_id == "city" else d.stage.win_hall
		c.q = {}
		var cr: Dictionary = path_scr.car(c.s, {})
		var xf: Transform3D = cr["xf"]
		if String(cr["space"]) == "hall":
			xf = c.hall_xf * xf
		c.car = xf
		var p: Dictionary = Cam.to_world(shots_scr.pose(c), c.hall_xf, c.win_xf, c.car)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var inside := 0
		var n := 0
		for ix in [-1, 1]:
			for iy in [HY0, HY1]:
				for iz in [-1, 1]:
					var q := Cam.project(p, xf * Vector3(ix * HX, iy, iz * HZ))
					n += 1
					if not q.is_finite():
						continue
					lo = lo.min(q)
					hi = hi.max(q)
					if q.x >= 0 and q.x <= Cam.W and q.y >= 0 and q.y <= Cam.H:
						inside += 1
		var ctr := Cam.project(p, xf.origin)
		print("[shots-probe] %s t %6.2f s %7.3f car u %5.0f..%5.0f v %5.0f..%5.0f centre (%5.0f, %5.0f) in %.2f dist %.1f m | car %s | cam %s" % [
			c.shot, tt, c.s, lo.x, hi.x, lo.y, hi.y, ctr.x if ctr.is_finite() else -1.0, ctr.y if ctr.is_finite() else -1.0,
			float(inside) / n, (p["origin"] as Vector3).distance_to(xf.origin), str(xf.origin.snapped(Vector3(0.01, 0.01, 0.01))), Cam.fmt(p)])


func update(_c) -> void:
	pass
