extends "res://scripts/main.gd"
## F6 opens the house directly. Subsequent switches still use the common registry.
func _parse_args() -> Dictionary:
	var args := super._parse_args()
	if not args.has("scene"):
		args["scene"] = "vale"
	return args
