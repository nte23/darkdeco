extends RefCounted
## openworld/rail/clock.gd: GAME TIME as a pure function of one settable value (PLAN.md section 5,
## "The clock").
##
## The value is the simulation clock t in real seconds (default: scripts/sim.gd Sim.t). Every call
## takes t as an argument (pass Sim.t, or any value the story or a set piece drives: slow motion,
## holds, a step back): nothing here integrates frame deltas and nothing is stored.
##
## The rule: the night starts at START_MIN (21:30) at t = 0; one game minute lasts SEC_PER_MIN real
## seconds; after NIGHT_MIN game minutes (05:30) the night WRAPS to 21:30. Every regular pattern
## repeats every 12 (low line) or 16 (high line) game minutes, and 480 = 40 x 12 = 30 x 16, so the
## wrap is seamless. t may be negative or
## jump: the night is periodic in t with period night_len() real seconds.
##
## OWNER QUESTION 2 IS OPEN: the pace (SEC_PER_MIN) is the plan's proposed default, ONE constant.

const Sim = preload("res://scripts/sim.gd")

const SEC_PER_MIN := 5.0       ## real seconds per game minute (proposed: owner question 2)
const START_MIN := 21 * 60 + 30   ## 21:30, the start of the night (t = 0)
const NIGHT_MIN := 480.0       ## game minutes until the wrap (05:30)


## Real seconds of one night (2400 s at the default pace).
static func night_len() -> float:
	return NIGHT_MIN * SEC_PER_MIN


## The clock value to use when none is given.
static func now() -> float:
	return Sim.t


## Game minutes since the night's start (21:30), in [0, NIGHT_MIN).
static func night_minutes(t: float) -> float:
	return fposmod(t / SEC_PER_MIN, NIGHT_MIN)


## The number of the night t falls in (0 for the first, -1 before t = 0, ...).
static func night_index(t: float) -> int:
	return int(floor(t / night_len()))


## Game minutes of the day (0 .. 1440) at t: 21:30 = 1290.
static func game_minutes(t: float) -> float:
	return fposmod(float(START_MIN) + night_minutes(t), 1440.0)


## "HH:MM" at t (the minute is floored: 21:30:59 shows 21:30).
static func hhmm(t: float) -> String:
	return format_minutes(game_minutes(t))


## "HH:MM" of game minutes of the day.
static func format_minutes(m: float) -> String:
	var mm := int(floor(fposmod(m, 1440.0) + 1e-6))
	return "%02d:%02d" % [mm / 60, mm % 60]


## Night minutes (since 21:30) of a clock time "HH:MM" or of hours and minutes: 21:40 -> 10,
## 00:03 -> 153. Times before 21:30 belong to the morning of the same night (05:00 -> 450).
static func night_minutes_of(h: int, m: float) -> float:
	return fposmod(float(h * 60) + m - float(START_MIN), 1440.0)


## The t of a game time in night `night` (0 = the first): t_of(21, 40) = 50.0, t_of(0, 3) = 765.0.
static func t_of(h: int, m: float, night: int = 0) -> float:
	return (night_minutes_of(h, m) + float(night) * NIGHT_MIN) * SEC_PER_MIN


## The t of night minutes nm in night `night`.
static func t_of_night_minutes(nm: float, night: int = 0) -> float:
	return (nm + float(night) * NIGHT_MIN) * SEC_PER_MIN


## The first t >= t_from at which the clock shows the game time h:m.
static func next_t_of(h: int, m: float, t_from: float) -> float:
	var tt := t_of(h, m, night_index(t_from))
	if tt < t_from:
		tt += night_len()
	return tt
