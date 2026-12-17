extends RefCounted
## Scene "lineup" (key 2): THE BUILDINGS, every hand-built single building in one row on a common
## ground line, front toward the camera, for viewing one by one. Built from the same files the open
## world uses (lineup/plan.gd: the list and its order; lineup/regions/row.gd: building and spacing).
## The megastructures (power plant, Mail Yard, THE GARDENS) keep their own scenes.
## Free fly camera (lineup/fly_cam.gd: the tower scene's, no fog); N / P step to the next / previous
## building. The four studies load first. H adds the older buildings and B returns to the studies.

const TITLE := "The buildings"

const REGION_DIR := "res://lineup/regions/"
const REGIONS := ["env", "row"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://lineup/actors/"
const ACTORS := []

const CONCEPT := ""

const CAMERA_RIG := "res://lineup/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
