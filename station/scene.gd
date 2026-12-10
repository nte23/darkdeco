extends RefCounted
## Scene "station": ONE BUILDING at the open world's scale, a big department store ("KAUFHAUS")
## with a small railway station at its foot (L2) and a tunnel through it that two of the game's
## own trains drive through.
## Plan (shared dimensions, the design): station/plan.gd. Under the tower scene's red sky with no
## fog on the geometry; flown with station/fly_cam.gd.
## Regions: env (sky and backdrop only; the open world skips it) + the building's parts + nav (the
## invisible colliders of everything walkable at L4; --nav-show draws them).
## Actors: two trains (station/actors/train.gd and train2.gd, adapters round
## scripts/actors/train.gd) and the people on the plaza and the bridge (station/actors/
## plaza_people.gd; --no-figures skips them). Game args: --train-x=<m> / --train2-x=<m> stand the south / north
## train with its nose at x (deterministic shots); --no-train hides both; without them they run.

const TITLE := "Meridian department store and station"

const REGION_DIR := "res://station/regions/"
const REGIONS := ["env", "foot", "body", "portals", "station", "store", "plaza", "top", "liftway", "terrace", "hall", "nav", "nav_l2"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://station/actors/"
const ACTORS := ["train", "train2", "plaza_people", "lift", "board", "clock"]

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://station/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
