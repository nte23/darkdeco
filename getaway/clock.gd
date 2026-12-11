extends RefCounted
## The getaway's two clocks (getaway/DESIGN.md section 4): t = screen seconds, s = story seconds.
## The story clock runs at rate(t), piecewise linear between the RATE keys of getaway/timeline.gd
## ([t, rate], sorted by t; before the first key the first rate holds, after the last the last).
## s(0) = 0 and s(t) = integral of rate from 0 to t, in closed form (trapezoids), so every value
## is a pure function of t: a still, a sheet tile and a live frame agree exactly.
##
##   var clock = Clock.new(Timeline.RATE)
##   clock.s_of(t)     story seconds at screen time t (t may be negative: rate of the first key)
##   clock.t_of(s)     the inverse (rates must be > 0)
##   clock.rate_at(t)  ds/dt
## Static one-shots (build the table each call; fine for tools, not per frame):
##   Clock.s_at(keys, t), Clock.t_at(keys, s), Clock.rate(keys, t)

var keys: Array = []     ## [[t, rate], ...] sorted
var _s: PackedFloat64Array = PackedFloat64Array()   ## s at each key


func _init(p_keys: Array = []) -> void:
	keys = []
	for k in p_keys:
		keys.append([float(k[0]), maxf(float(k[1]), 1e-4)])
	keys.sort_custom(func(a, b): return a[0] < b[0])
	if keys.is_empty():
		keys = [[0.0, 1.0]]
	_s.resize(keys.size())
	# s at the first key: the first rate holds from t = 0 back or forward to it
	_s[0] = float(keys[0][0]) * float(keys[0][1])
	for i in range(1, keys.size()):
		var t0: float = keys[i - 1][0]
		var t1: float = keys[i][0]
		_s[i] = _s[i - 1] + (t1 - t0) * 0.5 * (float(keys[i - 1][1]) + float(keys[i][1]))


func rate_at(t: float) -> float:
	var n := keys.size()
	if t <= float(keys[0][0]):
		return float(keys[0][1])
	if t >= float(keys[n - 1][0]):
		return float(keys[n - 1][1])
	var i := _seg(t)
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var u := (t - t0) / maxf(t1 - t0, 1e-9)
	return lerpf(float(keys[i][1]), float(keys[i + 1][1]), u)


func s_of(t: float) -> float:
	var n := keys.size()
	if t <= float(keys[0][0]):
		return _s[0] - (float(keys[0][0]) - t) * float(keys[0][1])
	if t >= float(keys[n - 1][0]):
		return _s[n - 1] + (t - float(keys[n - 1][0])) * float(keys[n - 1][1])
	var i := _seg(t)
	var t0: float = keys[i][0]
	return _s[i] + (t - t0) * 0.5 * (float(keys[i][1]) + rate_at(t))


func t_of(s: float) -> float:
	var n := keys.size()
	if s <= _s[0]:
		return float(keys[0][0]) - (_s[0] - s) / float(keys[0][1])
	if s >= _s[n - 1]:
		return float(keys[n - 1][0]) + (s - _s[n - 1]) / float(keys[n - 1][1])
	var i := 0
	while i < n - 2 and _s[i + 1] <= s:
		i += 1
	# inside segment i: s - s_i = r0 u + 0.5 k u^2, u = t - t0, k = (r1 - r0) / (t1 - t0)
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var r0: float = keys[i][1]
	var r1: float = keys[i + 1][1]
	var ds := s - _s[i]
	var k := (r1 - r0) / maxf(t1 - t0, 1e-9)
	var u: float
	if absf(k) < 1e-9:
		u = ds / r0
	else:
		u = (-r0 + sqrt(maxf(r0 * r0 + 2.0 * k * ds, 0.0))) / k
	return t0 + clampf(u, 0.0, t1 - t0)


## index i of the segment keys[i] .. keys[i + 1] holding t (keys[0] <= t < keys[n-1])
func _seg(t: float) -> int:
	var lo := 0
	var hi := keys.size() - 1
	while hi - lo > 1:
		var m := (lo + hi) >> 1
		if float(keys[m][0]) <= t:
			lo = m
		else:
			hi = m
	return lo


static func s_at(p_keys: Array, t: float) -> float:
	return load("res://getaway/clock.gd").new(p_keys).s_of(t)


static func t_at(p_keys: Array, s: float) -> float:
	return load("res://getaway/clock.gd").new(p_keys).t_of(s)


static func rate(p_keys: Array, t: float) -> float:
	return load("res://getaway/clock.gd").new(p_keys).rate_at(t)
