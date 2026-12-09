extends RefCounted
## Steep stepped bank with integrated shopping passage and planted terraces.
const TITLE := "AUREL BANK — Stepped gardens"

const REGION_DIR := "res://templebank/regions/"
const REGIONS := ["env", "foundation", "facade", "base_life", "passage", "gardens", "boundaries", "temple"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://templebank/actors/"
const ACTORS := ["people"]   ## the game's existing coat-and-hat rig

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://templebank/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
