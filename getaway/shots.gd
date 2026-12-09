extends RefCounted
## PLACEHOLDER by spine: the shots owner replaces this file (getaway/DESIGN.md section 8).
## pose(c) -> the camera pose of this frame (getaway/cam.gd format; any space), from the frame
## context c (getaway/ctx.gd). This stand-in returns one static pose per shot of
## getaway/timeline.gd SHOTS, taken from the scouts' arguments.

const Cam = preload("res://getaway/cam.gd")
const Rail = preload("res://casino/camera_rail.gd")


static func pose(c) -> Dictionary:
	match String(c.shot):
		"table":
			return Cam.hall_arr(Rail.table_pose())
		"entry":
			return Cam.hall(0.0, 3.1, 0.0, 0.0, 0.0, 2600.0, 1068.0, 450.0)
		"chase":
			# scout 4.0,1.5,-22 stands inside the parked car: pulled back 9 m
			return Cam.hall(3.2, 2.2, -12.0, -4.0, 0.0, 1250.0, 836.0, 520.0)
		"arch":
			return Cam.hall(2.0, 0.6, -58.0, 0.0, 0.0, 900.0, 836.0, 470.0)
		"b4":
			return Cam.style(-125.0, 486.0, 35.0, 5.0, -4.0)
		"f10":
			return Cam.style(-20.0, 455.0, 40.0, 330.0, -35.0)
		"c1":
			return Cam.free_cam(-75.0, 530.0, -35.0, 0.0, -80.0, 70.0)
		"d3":
			# scout d3 (--cam=-75,325,-30,0,-70,70) is below the car for most of the dive: from above instead
			return Cam.free_cam(-75.0, 470.0, -24.0, 0.0, -82.0, 55.0)
		"e3":
			return Cam.style(-230.0, 280.0, 0.0, 90.0, -5.0)
	return Cam.hall(0.0, 3.1, 0.0, 0.0, 0.0, 2600.0, 1068.0, 450.0)
