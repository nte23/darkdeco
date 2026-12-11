extends RefCounted
## Scene "apartments": THE MONTFORT, the apartment house of the murder flat 14B (apartments/plan.gd,
## apartments/NOTES.md), copied from the template blank/: one building at the open world's scale.
## Plan (shared dimensions): apartments/plan.gd.
## Under the tower scene's red sky with no fog on the geometry; flown with apartments/fly_cam.gd.
## Regions: env (sky and backdrop only; the open world skips it) + the building's parts (pass 2:
## building is one region, "massing"; after the split list the part files here instead, e.g.
## ["env", "foot", "body", "front", "top"]. A listed file that does not exist yet is skipped
## silently by scripts/world.gd, so you may list the parts before they are written.

const TITLE := "THE MONTFORT"

const REGION_DIR := "res://apartments/regions/"
const REGIONS := ["env", "base", "block", "tower", "spine", "crown", "front", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://apartments/actors/"
const ACTORS := ["door_people"]             ## figures at the rich door and on the landing (the game's own rig only)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://apartments/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
