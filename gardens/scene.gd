extends RefCounted
## Scene "gardens": THE GARDENS, a walkable stepped garden mountain off the city grid (brutalist
## concrete, garden ledges, one shop street winding up in five laps, three glass palm halls on the
## city face, a hall with a lit sign on the summit). Plan (every shared number): gardens/plan.gd.
## Concept stage: gardens/concepts/ (Python). Under the tower scene's red sky with no fog on the
## geometry; flown with gardens/fly_cam.gd (F or --tw-fog=1 previews the city haze).
## STATUS: milestone M1 (gardens/DESIGN.md section 8): the real shell, plain closed solids in plain
## colours straight from the exported data (regions/shell.gd), and the walk colliders' stub
## (regions/nav.gd). No detail, plants or people yet (the actors "detail" and "figures" come in M2).
## A listed region file that does not exist yet is skipped silently by scripts/world.gd.

const TITLE := "The Gardens"

const REGION_DIR := "res://gardens/regions/"
const REGIONS := ["env", "shell", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://gardens/actors/"
## "detail" is OFF by default until milestone 5 (a missing --gardens-detail loads nothing);
## --gardens-detail=1 builds the finished pieces in the background (worker threads after the first
## frame), =sync builds them before the first frame (still frames), =0 prints only baseline lines.
## gardens/actors/detail.gd is the thin entry.
const ACTORS := ["detail", "figures", "shots"]   ## "figures" after "detail" (it reads detail's spots); on only with --gardens-detail=1 or =sync (off by default, with =0 or --no-figures); "shots": does nothing unless --gardens-shots=FILE (gardens/actors/shots.gd)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://gardens/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
