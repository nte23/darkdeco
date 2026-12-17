extends RefCounted
## Scene "charsheet": the NPC and character-design test stand for the shared figure rig.
## Scene 3 shows the detective in front of two tiers of guests in coats, suits and evening gowns.

const TITLE := "NPC / Character Design"

const REGION_DIR := "res://charsheet/regions/"
const REGIONS := ["backdrop"]
const OPTIONAL_REGIONS := []

const LOOK := "res://charsheet/look_params.gd"

const ACTOR_DIR := "res://charsheet/actors/"
const ACTORS := ["sheet"]

const CONCEPT := ""
const CAMERA_RIG := "res://charsheet/studio.gd"

const PLAYER_HOME := Vector3(0.0, 0.0, 0.0)
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
