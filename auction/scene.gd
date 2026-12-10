extends RefCounted
## Scene "blank": ONE EMPTY BUILDING at the open world's scale, the starting point for a new
## building (copy this folder; docs/BUILDING_GUIDE.md). Plan (shared dimensions): blank/plan.gd.
## Under the tower scene's red sky with no fog on the geometry; flown with blank/fly_cam.gd.
## Regions: env (sky and backdrop only; the open world skips it) + the building's parts. The empty
## building is one region, "massing"; after the split list the part files here instead, e.g.
## ["env", "foot", "body", "front", "top"]. A listed file that does not exist yet is skipped
## silently by scripts/world.gd, so you may list the parts before they are written.

const TITLE := "AUCTION"

const REGION_DIR := "res://auction/regions/"
const REGIONS := ["env", "stem", "box", "body", "roof", "front", "door", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://auction/actors/"
const ACTORS := ["door_people"]               ## the figures at the door and on the landing (the game's own rig)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://auction/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
