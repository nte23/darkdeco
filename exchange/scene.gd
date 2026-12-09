extends RefCounted
## Scene "exchange": BOURSE, the stock exchange (lot G3 in the open world, front south).
## Plan (shared dimensions, DESIGN, parts and seams): exchange/plan.gd; pass notes: exchange/NOTES.md.
## Under the tower scene's red sky with no fog on the geometry; flown with blank/fly_cam.gd.
## Regions: env (sky and backdrop only; the open world skips it) + the parts: block (ground .. L6,
## all but the front's carved pieces), front (the south face's recess, board, jambs, dock), lid
## (L6 .. the ridge vent). Shared helpers: exchange/solid.gd (not a region).

const TITLE := "EXCHANGE"

const REGION_DIR := "res://exchange/regions/"
const REGIONS := ["env", "block", "front", "lid"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://exchange/actors/"
const ACTORS := []                           ## e.g. ["entry_people"] (the game's own rig only)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://exchange/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
