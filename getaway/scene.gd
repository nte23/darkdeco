extends RefCounted
## Scene "getaway": the casino getaway, one scripted and playable set piece (getaway/DESIGN.md).
## The poker table, the run to the car, the drive through the hall, the slow-motion glass, the
## dive down the casino tower and the hand-over into free flight, in ONE scene with no load.
##
## Nothing is built by scripts/world.gd or scripts/actors/actors.gd: REGIONS and ACTORS are
## empty, the camera rig (getaway/director.gd) builds the SETS itself through getaway/stage.gd
## (the casino hall at the world origin, the open world, the studio), because which sets are
## built depends on --gw-set and the shot time. Same constants as scripts/scenes/city.gd
## (docs/SCENES.md), plus CAMERA_RIG. --scene=getaway for the tools; no digit key (menu, M).

const TITLE := "The getaway"

const REGION_DIR := "res://getaway/regions/"
const REGIONS := []
const OPTIONAL_REGIONS := []

## the look main.gd sets up first; stage.gd switches fog, background and post per set
const LOOK := "res://openworld/look_params.gd"

const ACTOR_DIR := "res://getaway/actors/"
const ACTORS := []

const CONCEPT := "res://casino/reference/concept.png"

const CAMERA_RIG := "res://getaway/director.gd"

## read only by scripts/camera_rig.gd and the shared tools; the director owns the camera
const PLAYER_HOME := Vector3(0.0, 0.0, 0.0)
const FOLLOW_GAIN := Vector3(0.0, 0.0, 0.0)
const PARALLAX := Vector2(0.0, 0.0)
const DRIFT_MIN := Vector3(0.0, 0.0, 0.0)
const DRIFT_MAX := Vector3(0.0, 0.0, 0.0)

const PORTALS := []
const SPAWNS := {}
