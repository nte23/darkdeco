extends RefCounted
## Metres, X east and Z south. The street is at y=0. Only architectural
## shells are refitted. These four thresholds dock to the unscaled street.
const FLOOR := -280.0
const STORE := 18.0
const PRESS := -31.0
const AXIS := -25.0
const CASINO := -39.0
const VALMONT := 39.0
const STORE_SCALE := 0.50
const PRESS_SCALE := 0.55
const DOOR_SCALE := 0.50
const GATE := 7.3 * DOOR_SCALE
const ATLAS := Vector3(0, 0, 6.5)
const SPEEDSTER := Vector3(7, 0, 6.5)
const CAFE := Vector3(-15, 0, 8)

# The outer skyline already leaves the three police lots vacant.
const City = preload("res://openworld/plan.gd")
const OUTER_SCALE := Vector3(0.39, 0.29, 0.39)
const CENTRAL := City.POLICE_AT * OUTER_SCALE
const FRONT := -PI / 2
const APRON := CENTRAL + Vector3.LEFT * 25
