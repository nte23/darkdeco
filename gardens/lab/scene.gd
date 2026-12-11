extends RefCounted
## Scene "gardens_lab": TEMPORARY technique tests for THE GARDENS (plants, glass, terraces,
## deferred building), one small test piece per region near the origin. Not part of the game;
## delete the folder and its two lines in scripts/main.gd when the techniques are settled.
## Numbers of the real place: gardens/plan.gd (preload it; do not copy numbers).
## A listed region file that does not exist yet is skipped silently by scripts/world.gd, so the
## test regions can be written one by one. Build one alone with --only=env,<region>.

const TITLE := "Gardens lab"

const REGION_DIR := "res://gardens/lab/regions/"
const REGIONS := ["env", "plants", "glass", "terrace", "defer", "flora2", "flora3"]   ## flora2 builds only with --flora2=1, flora3 only with --flora3=1
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://gardens/lab/actors/"
const ACTORS := ["defer_test"]

const CONCEPT := ""

const CAMERA_RIG := "res://gardens/lab/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
