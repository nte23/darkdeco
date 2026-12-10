extends RefCounted
## Scene "tower": ONE building, the casino tower, complete from its crown down to the ground, at
## the open world's scale. Plan (shared dimensions): tower/plan.gd. Reference picture:
## tower/reference/concept_exterior.png. No walkways, decks or bridges yet.
## Regions: env (the open world's sky, haze banks and ground, nothing else) + one region per band:
## shaft (ground .. portal_y0), dock (the service dock low on the east face), portal (casino
## tier), crown (above crown_y0). They are all in REGIONS (built by default) even while a file
## does not exist yet: scripts/world.gd skips a missing region file silently. (OPTIONAL_REGIONS
## would build them only with --only=..., so it stays empty.)

const TITLE := "Casino tower"

const REGION_DIR := "res://tower/regions/"
const REGIONS := ["env", "shaft", "dock", "portal", "crown", "entry_east", "foot_shared"]   ## entry_east: the grand entry on the east face at L4; foot_shared: the shared foot (foot/foot.gd)
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"

const ACTOR_DIR := "res://tower/actors/"
const ACTORS := ["terrace_people", "dock_people", "entry_people", "lift"]   ## lift: the foot's east lift (foot_shared)

const CONCEPT := "res://tower/reference/concept_exterior.png"

const CAMERA_RIG := "res://tower/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
