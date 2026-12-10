extends RefCounted
## Workshop selection survives scene reloads; no global game settings are changed.
const IDS := ["tourer", "streamliner", "original"]
const TITLES := ["ATLAS · TOURER", "VELOUR · ROADSTER", "SPEEDSTER · ORIGINAL"]
const NOTES := [
	"Lange Haube · offene Fondbank · aufrechte Scheibe",
	"Flacher Zweisitzer · geschwungene Seitenkörper · Bootsheck",
	"Unser bisheriger Speeder · freiliegende Doppelturbinen",
]
static var selected := 0
static var flight := false
static var initialized := false


static func options(source: Dictionary) -> Dictionary:
	if not initialized:
		initialized = true
		var requested := IDS.find(String(source.get("variant", "tourer")))
		selected = requested if requested >= 0 else 0
		flight = source.has("flight") or source.has("start-flight") or source.has("start-walking")
	var result := source.duplicate()
	if flight:
		for key in ["inspect", "pose", "free"]:
			result.erase(key)
	else:
		result["inspect"] = "1"
		result.erase("start-flight")
		result.erase("start-walking")
	return result
