extends RefCounted
## Scene "footbench": THE BENCH of the foot kit (foot/foot.gd): three plain hosts side by side at the
## open world's scale, each from the ground (y -450) to above L4, under the OPEN WORLD's sky and fog
## (foot/bench/regions/env.gd reuses tower/haze.gd's city-haze path: openworld/look_params.gd FOG and
## openworld/gen/haze.gd banks, haze below the viewer, sky; the open world's TONE on the hosts):
##   a  x -170: a square shaft 100 x 100 m
##   b  x 0:    a rectangular shaft 60 (x) x 100 (d) m: unequal sides
##   c  x 170:  a plain fogged box 100 x 100 m in the generated towers' near-black, foot in cheap mode
## Fronts face south (d -50). Game arg --bench=<recipe> picks foot/bench/recipes/<recipe>.gd (default
## "street"); its specs(h) returns the three foot specs. Views: python foot/tools/views.py.
## Made like blank/ (docs/BUILDING_GUIDE.md); the fly camera is blank's.

const TITLE := "Foot kit bench"

const REGION_DIR := "res://foot/bench/regions/"
const REGIONS := ["env", "hosts"]
const OPTIONAL_REGIONS := []

const LOOK := "res://openworld/look_params.gd"   ## the open world's fog (builder pre-compensation too)

const ACTOR_DIR := "res://foot/bench/actors/"
const ACTORS := []

const CONCEPT := ""

const CAMERA_RIG := "res://foot/bench/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
