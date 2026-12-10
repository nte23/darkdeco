extends RefCounted
## Scene "press": ONE building, the newspaper house THE COURIER, complete from its radio mast down
## to the ground, at the open world's scale. Plan (shared dimensions): press/plan.gd. There is no
## reference picture; the family look is the casino tower's (scene "tower"). No walkways, decks or
## bridges. Regions: env (the tower scene's sky and backdrop, nothing else) + one region per part:
## hall (ground .. body_y0), body (the office slab), front (entrance, marquee, ticker, blade signs),
## top (above top_y0). All are in REGIONS even while a file does not exist yet: scripts/world.gd
## skips a missing region file silently.

const TITLE := "The Courier"

const REGION_DIR := "res://press/regions/"
const REGIONS := ["env", "hall", "body", "front", "top", "foot_shared"]   ## foot_shared: the shared foot (foot/foot.gd)
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://press/actors/"
const ACTORS := ["hall_people", "entry_people", "ticker", "lift"]   ## lift: the foot's lift (foot_shared)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://press/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
