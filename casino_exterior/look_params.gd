extends RefCounted
const SharedLook = preload("res://scripts/look_params.gd")
## Inspection haze: the deep city cloud bank would hide the foundation being designed.
const FOG := {
	"color_low": "#3c5764", "color_high": "#3c5764",
	"color_y0": -450.0, "color_y1": 750.0,
	"density": 0.000035, "start": 80.0,
	"hdensity": 0.0, "href": -450.0, "hfalloff": 600.0, "max": 0.8,
}
const POST := SharedLook.POST
const BACKGROUND := "#3c5764"
