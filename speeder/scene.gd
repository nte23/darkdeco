extends RefCounted
## Original speeder and one practice berth (M). --inspect keeps the empty workshop.

const TITLE := "Speeder · Flugtest"
const REGION_DIR := "res://speeder/regions/"
const REGIONS := ["floor"]
const OPTIONAL_REGIONS := []
const LOOK := "res://tower/look_params.gd"   ## flat colours, no fog, grain or texture
const ACTOR_DIR := "res://speeder/actors/"
const ACTORS := ["dock", "roadster"]
const CONCEPT := ""

const CAMERA_RIG := "res://speeder/camera.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO
const PORTALS := []
const SPAWNS := {}
