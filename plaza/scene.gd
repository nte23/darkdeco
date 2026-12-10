extends RefCounted
## Scene "plaza": THE PLAZA of open-world lot E3 (the square between the casino, VALMONT and THE
## COURIER), at the open world's scale. Plan and design: plaza/plan.gd. Under the tower scene's red
## sky with no fog on the geometry; flown with plaza/fly_cam.gd. Regions: env (sky and backdrop
## only; the open world skips it), the podium, the square on it, the two bridges (one file each:
## the installer could leave one out) and nav (the walk colliders: StaticBody3D under the region's
## node, so they move and turn with the building and are rebuilt with it when the layer gap changes).

const TITLE := "THE PLAZA (E3)"

const REGION_DIR := "res://plaza/regions/"
const REGIONS := ["env", "podium", "square", "garage", "neck_w", "neck_n", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://plaza/actors/"
const ACTORS := ["square_people", "lift"]   ## the game's own rig only; the lift (openworld/lift/)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://plaza/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
