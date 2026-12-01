extends RefCounted
## One complete casino in the requested blank scene: full city scale, all four sides,
## no exterior walkways. Fog-free red sky and the existing style-lens fly camera.

const TITLE := "Casino — building study"

const REGION_DIR := "res://blank/regions/"
const REGIONS := ["env", "foot", "body", "front", "crown"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://blank/actors/"
const ACTORS := []                           ## e.g. ["entry_people"] (the game's own rig only)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://blank/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
